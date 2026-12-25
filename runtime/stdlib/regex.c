/* Regular expressions: a Thompson NFA simulation, not a backtracker.
 *
 * Why the algorithm rather than the obvious one. A backtracking engine -- what
 * CPython's `re` is -- explores alternatives one at a time and can take
 * exponential time on a pattern that is perfectly ordinary to write:
 * `(a|a)*b` against forty `a`s does not finish. The Thompson construction runs
 * *every* alternative at once, one input character at a time, so the cost is
 * O(len(pattern) x len(subject)) with no input that makes it worse. That is the
 * whole reason `re` is here as C rather than as a port of CPython's `sre`.
 *
 * The simulation is a Pike VM: the NFA is a small bytecode program, and a
 * "thread" is a program counter plus the capture slots recorded so far. All
 * live threads advance together over each character, and a thread list never
 * holds the same pc twice -- which is what bounds the work.
 *
 * **The order threads are added is the language semantics.** Python is
 * leftmost-*first*: `a|ab` matches `a`, not the longer `ab`. A Thompson
 * simulation that took the longest match would be a different language. So
 * `addthread` walks a SPLIT's preferred branch before its alternate, threads
 * keep that priority in the list, and the first thread to reach MATCH wins and
 * kills every lower-priority thread behind it. That is the same rule a
 * backtracker gets from its search order, reached without the backtracking.
 *
 * **Characters, not bytes.** The subject is decoded to code points once per
 * call, the VM steps over those, and every position it reports -- `m.start()`,
 * `m.span()` -- is a character index, as in CPython. `\w`, `\d`, `\s` and `\b`
 * are Unicode's, from the same CPython-generated tables `str.isalnum()` and
 * `str.isspace()` use (`pyib_cp_is`), unless `re.ASCII` narrows them.
 * IGNORECASE compares simple case mappings.
 *
 * Lookahead -- `(?=...)` and `(?!...)` -- is an assertion like `^`: when a
 * thread reaches it, a separate anchored run of its body answers yes or no at
 * that position. That run costs up to the rest of the subject, so a pattern
 * with lookahead is no longer strictly linear, but it cannot go exponential:
 * each position asks each lookahead at most once per step. A capturing group
 * inside a lookahead is refused (its captures would be discarded here, while
 * CPython keeps them), as are lookbehind and backreferences, which need the
 * match re-run against a captured span. Each is refused by name at
 * `re.compile` rather than approximated -- DESIGN.md#standard-library's rule.
 *
 * One known difference is not refused: a repeat over a group that can match
 * the empty string, such as `(?:a*?)*`. sre stops such a loop after an empty
 * iteration where the NFA can still take a longer path, so the two may choose
 * different matches. Nothing that splits text on ordinary patterns -- GPT-2's
 * included -- is shaped like that.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---------------------------------------------------------------- flags */

#define RE_IGNORECASE 2
#define RE_MULTILINE 8
#define RE_DOTALL 16
#define RE_VERBOSE 64
#define RE_ASCII 256

/* ------------------------------------------------------------ the program */

enum {
    OP_CHAR,   /* one code point equal to `x` */
    OP_CLASS,  /* one code point in class `x` */
    OP_ANY,    /* one code point; `.` excludes \n unless DOTALL */
    OP_SPLIT,  /* try `x` first, then `y` -- priority is the semantics */
    OP_JMP,    /* to `x` */
    OP_SAVE,   /* record the position in capture slot `x` */
    OP_MATCH,
    OP_BOL,    /* ^ */
    OP_EOL,    /* $ */
    OP_BOS,    /* \A */
    OP_EOS,    /* \Z */
    OP_WORDB,  /* \b */
    OP_NWORDB, /* \B */
    OP_LOOK,   /* lookahead: body at `x`, negated when `y` */
    OP_LOOKB   /* fixed-width lookbehind: body at `x`, `y = (width << 1) | negate` */
};

typedef struct {
    int32_t op;
    int32_t x;
    int32_t y;
} ReInst;

/* `[...]` or an escape class. `ascii` answers every code point below 128 --
 * the whole question for most subjects -- and the rest goes through the
 * ranges and categories. */
#define CAT_WORD 1
#define CAT_NWORD 2
#define CAT_DIGIT 4
#define CAT_NDIGIT 8
#define CAT_SPACE 16
#define CAT_NSPACE 32

typedef struct {
    uint8_t ascii[16];
    int32_t *ranges; /* low, high pairs */
    int32_t nranges;
    int32_t cap;
    int32_t cats;
    int32_t negate;
    int32_t fold;    /* IGNORECASE: also try the code point's other cases */
    int32_t ascii_only;
} ReClass;

/* A compiled pattern. `PYIB_TAG_PATTERN`'s payload indexes the table of these,
 * which is why one has to outlive the call that built it. */
typedef struct {
    ReInst *prog;
    int32_t len;
    int32_t cap;
    ReClass *classes;
    int32_t nclasses;
    int32_t class_cap;
    int32_t ngroups; /* capturing groups, not counting group 0 */
    char **names;    /* `(?P<name>...)`, parallel to `name_group` */
    int32_t *name_group;
    int32_t nnames;
    int32_t flags;
    double source; /* the pattern string, for `p.pattern` */
} ReProg;

/* One match. `PYIB_TAG_MATCH`'s payload indexes the table of these. */
typedef struct {
    double subject;
    double pattern; /* the pattern row, so `m.group("name")` can resolve one */
    int32_t ngroups;
    int32_t *slots; /* 2 * (ngroups + 1) character offsets, -1 for a group that did not take part */
} ReMatch;

typedef struct { void *value; uint32_t generation; int32_t next; uint8_t marked; } ReRow;
static ReRow *re_progs;
static int32_t re_prog_count;
static int32_t re_prog_cap;

static ReRow *re_matches;
static int32_t re_match_count;
static int32_t re_match_cap;
static int32_t re_prog_free = -1, re_match_free = -1;

static void re_fail(const char *what, const char *detail) {
    if (detail) {
        fprintf(stderr, "pyib: re: %s: %s\n", what, detail);
    } else {
        fprintf(stderr, "pyib: re: %s\n", what);
    }
    exit(1);
}

static void *re_alloc(size_t bytes) {
    void *p = malloc(bytes);
    if (!p) {
        re_fail("out of memory", NULL);
    }
    return p;
}

static void *re_grow(void *p, size_t bytes) {
    void *q = realloc(p, bytes);
    if (!q) {
        re_fail("out of memory", NULL);
    }
    return q;
}

/* --------------------------------------------------------------- the AST */

typedef enum {
    N_EMPTY,
    N_CHAR,
    N_ANY,
    N_CLASS,
    N_CAT,
    N_ALT,
    N_REP,
    N_GROUP,
    N_BOL,
    N_EOL,
    N_BOS,
    N_EOS,
    N_WORDB,
    N_NWORDB,
    N_LOOK
} NodeKind;

typedef struct Node {
    NodeKind kind;
    int32_t ch;    /* N_CHAR */
    int32_t cls;   /* N_CLASS: index into the program's class table */
    int32_t group; /* N_GROUP: capture index, or -1 for `(?:...)` */
    int32_t min;   /* N_REP */
    int32_t max;   /* N_REP, -1 for unbounded */
    int32_t greedy;
    int32_t negate; /* N_LOOK */
    int32_t width;  /* N_LOOK: -1 for lookahead, >= 0 for fixed-width lookbehind */
    struct Node *a;
    struct Node *b;
} Node;

/* Nodes are freed as one block: a parse builds at most a few thousand and the
 * arena outlives none of them. */
typedef struct {
    Node **blocks;
    int32_t count;
    int32_t cap;
} Arena;

/* The pattern as code points, so a non-ASCII literal or range is one atom. */
typedef struct {
    const uint32_t *src;
    int32_t len;
    int32_t at;
    ReProg *prog;
    Arena arena;
    int32_t ngroups;
    int32_t look_depth; /* inside a lookahead, where a capture is refused */
} Parser;

static Node *node_new(Parser *p, NodeKind kind) {
    if (p->arena.count == p->arena.cap) {
        p->arena.cap = p->arena.cap ? p->arena.cap * 2 : 64;
        p->arena.blocks = re_grow(p->arena.blocks, (size_t)p->arena.cap * sizeof(Node *));
    }
    Node *n = re_alloc(sizeof(Node));
    memset(n, 0, sizeof(Node));
    n->kind = kind;
    n->group = -1;
    n->greedy = 1;
    p->arena.blocks[p->arena.count++] = n;
    return n;
}

static void arena_free(Arena *a) {
    for (int32_t i = 0; i < a->count; i++) {
        free(a->blocks[i]);
    }
    free(a->blocks);
}

/* ------------------------------------------------------- character classes */

static int re_is_word(const ReProg *prog, uint32_t c) {
    if (c < 128 || (prog->flags & RE_ASCII)) {
        return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') ||
               c == '_';
    }
    return pyib_cp_is(c, 0);
}

static int re_is_digit(const ReProg *prog, uint32_t c) {
    if (c < 128 || (prog->flags & RE_ASCII)) return c >= '0' && c <= '9';
    return pyib_cp_is(c, 1);
}

static int re_is_space(const ReProg *prog, uint32_t c) {
    if (c < 128) {
        return c == ' ' || (c >= '\t' && c <= '\r') || (c >= 0x1c && c <= 0x1f && !(prog->flags & RE_ASCII));
    }
    if (prog->flags & RE_ASCII) return 0;
    return pyib_cp_is(c, 2);
}

static int32_t class_new(ReProg *prog) {
    if (prog->nclasses == prog->class_cap) {
        prog->class_cap = prog->class_cap ? prog->class_cap * 2 : 8;
        prog->classes = re_grow(prog->classes, (size_t)prog->class_cap * sizeof(ReClass));
    }
    ReClass *cls = &prog->classes[prog->nclasses];
    memset(cls, 0, sizeof *cls);
    cls->fold = (prog->flags & RE_IGNORECASE) != 0;
    cls->ascii_only = (prog->flags & RE_ASCII) != 0;
    return prog->nclasses++;
}

static void class_add_range(ReClass *cls, int32_t low, int32_t high) {
    if (cls->nranges == cls->cap) {
        cls->cap = cls->cap ? cls->cap * 2 : 4;
        cls->ranges = re_grow(cls->ranges, (size_t)cls->cap * 2 * sizeof(int32_t));
    }
    cls->ranges[cls->nranges * 2] = low;
    cls->ranges[cls->nranges * 2 + 1] = high;
    cls->nranges++;
}

/* Membership before case folding and negation. */
static int class_raw(const ReProg *prog, const ReClass *cls, uint32_t c) {
    for (int32_t i = 0; i < cls->nranges; i++) {
        if ((int32_t)c >= cls->ranges[i * 2] && (int32_t)c <= cls->ranges[i * 2 + 1]) return 1;
    }
    if (!cls->cats) return 0;
    if ((cls->cats & CAT_WORD) && re_is_word(prog, c)) return 1;
    if ((cls->cats & CAT_NWORD) && !re_is_word(prog, c)) return 1;
    if ((cls->cats & CAT_DIGIT) && re_is_digit(prog, c)) return 1;
    if ((cls->cats & CAT_NDIGIT) && !re_is_digit(prog, c)) return 1;
    if ((cls->cats & CAT_SPACE) && re_is_space(prog, c)) return 1;
    if ((cls->cats & CAT_NSPACE) && !re_is_space(prog, c)) return 1;
    return 0;
}

static uint32_t re_case(const ReProg *prog, uint32_t c, int upper) {
    if (c < 128 || (prog->flags & RE_ASCII)) {
        if (upper && c >= 'a' && c <= 'z') return c - 'a' + 'A';
        if (!upper && c >= 'A' && c <= 'Z') return c - 'A' + 'a';
        return c;
    }
    return pyib_cp_simple_case(c, upper != 0);
}

static int class_slow(const ReProg *prog, const ReClass *cls, uint32_t c) {
    int in = class_raw(prog, cls, c);
    if (!in && cls->fold) {
        uint32_t lower = re_case(prog, c, 0), upper = re_case(prog, c, 1);
        in = (lower != c && class_raw(prog, cls, lower)) || (upper != c && class_raw(prog, cls, upper));
        /* `[k]` with IGNORECASE also takes U+212A KELVIN SIGN, whose lower
         * case is `k`: a member's other cases count too. */
        if (!in) {
            for (int32_t i = 0; i < cls->nranges && !in; i++) {
                int32_t low = cls->ranges[i * 2], high = cls->ranges[i * 2 + 1];
                if (high - low > 4096) continue;
                for (int32_t m = low; m <= high && !in; m++) {
                    in = re_case(prog, (uint32_t)m, 0) == lower || re_case(prog, (uint32_t)m, 1) == upper;
                }
            }
        }
    }
    return in != cls->negate;
}

/* Fill the ASCII bitmap once the class is complete. */
static void class_finish(const ReProg *prog, ReClass *cls) {
    for (uint32_t c = 0; c < 128; c++) {
        if (class_slow(prog, cls, c)) cls->ascii[c >> 3] |= (uint8_t)(1 << (c & 7));
    }
}

static int class_has(const ReProg *prog, const ReClass *cls, uint32_t c) {
    if (c < 128) return (cls->ascii[c >> 3] >> (c & 7)) & 1;
    return class_slow(prog, cls, c);
}

/* `\d`, `\w`, `\s` and their negations. Returns 0 when `esc` is not one. */
static int class_add_escape(ReClass *cls, uint32_t esc) {
    switch (esc) {
    case 'd': cls->cats |= CAT_DIGIT; return 1;
    case 'D': cls->cats |= CAT_NDIGIT; return 1;
    case 'w': cls->cats |= CAT_WORD; return 1;
    case 'W': cls->cats |= CAT_NWORD; return 1;
    case 's': cls->cats |= CAT_SPACE; return 1;
    case 'S': cls->cats |= CAT_NSPACE; return 1;
    default: return 0;
    }
}

/* The byte an escape stands for, or -1 when it is not a single byte. */
static int32_t escape_byte(uint32_t esc) {
    switch (esc) {
    case 'n':
        return '\n';
    case 't':
        return '\t';
    case 'r':
        return '\r';
    case 'f':
        return '\f';
    case 'v':
        return '\v';
    case '0':
        return '\0';
    case 'a':
        return '\a';
    case '\\':
    case '.':
    case '^':
    case '$':
    case '*':
    case '+':
    case '?':
    case '(':
    case ')':
    case '[':
    case ']':
    case '{':
    case '}':
    case '|':
    case '/':
    case '-':
    case '"':
    case '\'':
    case '#':
    case ' ':
    case '\t':
    case '\n':
    case '\r':
    case '\f':
    case '\v':
    case '=':
    case '!':
    case '<':
    case '>':
    case ':':
    case ',':
    case '&':
    case '~':
    case '%':
    case '@':
    case ';':
        return (int32_t)esc;
    default:
        return -1;
    }
}

/* ------------------------------------------------------------- the parser */

static Node *parse_alt(Parser *p);

static int at_end(Parser *p) { return p->at >= p->len; }
static uint32_t peek(Parser *p) { return p->at < p->len ? p->src[p->at] : 0; }
static uint32_t take(Parser *p) { return p->src[p->at++]; }

static int hex_value(uint32_t c) {
    if (c >= '0' && c <= '9') return (int)(c - '0');
    if (c >= 'a' && c <= 'f') return (int)(c - 'a' + 10);
    if (c >= 'A' && c <= 'F') return (int)(c - 'A' + 10);
    return -1;
}

/* The code point a literal escape stands for: `\n` and the punctuation
 * escapes, `\xhh`, `\uXXXX`, `\UXXXXXXXX`. -1 when `esc` is none of them. */
static int32_t escape_code_point(Parser *p, uint32_t esc) {
    int digits = esc == 'x' ? 2 : esc == 'u' ? 4 : esc == 'U' ? 8 : 0;
    if (!digits) return escape_byte(esc);
    int32_t value = 0;
    for (int i = 0; i < digits; i++) {
        int d = at_end(p) ? -1 : hex_value(peek(p));
        if (d < 0) re_fail("incomplete escape", esc == 'x' ? "\\x needs two hex digits" : "\\u needs four hex digits, \\U eight");
        p->at++;
        value = value * 16 + d;
    }
    if (value > 0x10FFFF) re_fail("bad escape", "code point out of range");
    return value;
}

/* `[...]`, into a fresh class. Ranges, negation, escapes, and the two places a
 * `]` or a `-` is an ordinary character rather than syntax. */
static Node *parse_class(Parser *p) {
    int32_t index = class_new(p->prog);
    if (peek(p) == '^') {
        p->at++;
        p->prog->classes[index].negate = 1;
    }
    /* A `]` first is a literal, which is what CPython does too. */
    int first = 1;
    while (!at_end(p) && (peek(p) != ']' || first)) {
        first = 0;
        int32_t low;
        if (peek(p) == '\\') {
            p->at++;
            if (at_end(p)) {
                re_fail("pattern ends with a backslash", NULL);
            }
            uint32_t esc = take(p);
            if (class_add_escape(&p->prog->classes[index], esc)) {
                continue;
            }
            low = escape_code_point(p, esc);
            if (low < 0) {
                if (esc >= '1' && esc <= '9') {
                    re_fail("a backreference is not supported", "the NFA runs one pass");
                }
                re_fail("unsupported escape in a character class", NULL);
            }
        } else {
            low = (int32_t)take(p);
        }
        /* `a-z`, but a `-` at the end of the set is a literal. */
        if (peek(p) == '-' && p->at + 1 < p->len && p->src[p->at + 1] != ']') {
            p->at++;
            int32_t high;
            if (peek(p) == '\\') {
                p->at++;
                if (at_end(p)) {
                    re_fail("pattern ends with a backslash", NULL);
                }
                high = escape_code_point(p, take(p));
                if (high < 0) {
                    re_fail("unsupported escape in a character range", NULL);
                }
            } else {
                high = (int32_t)take(p);
            }
            if (high < low) {
                re_fail("bad character range", NULL);
            }
            class_add_range(&p->prog->classes[index], low, high);
        } else {
            class_add_range(&p->prog->classes[index], low, low);
        }
    }
    if (at_end(p)) {
        re_fail("unterminated character set", NULL);
    }
    p->at++; /* the ] */
    class_finish(p->prog, &p->prog->classes[index]);
    Node *n = node_new(p, N_CLASS);
    n->cls = index;
    return n;
}

/* One literal; under IGNORECASE a one-member class that folds, when the
 * character has another case. */
static Node *char_node(Parser *p, int32_t ch) {
    if ((p->prog->flags & RE_IGNORECASE) &&
        (re_case(p->prog, (uint32_t)ch, 0) != (uint32_t)ch || re_case(p->prog, (uint32_t)ch, 1) != (uint32_t)ch)) {
        int32_t index = class_new(p->prog);
        class_add_range(&p->prog->classes[index], ch, ch);
        class_finish(p->prog, &p->prog->classes[index]);
        Node *n = node_new(p, N_CLASS);
        n->cls = index;
        return n;
    }
    Node *n = node_new(p, N_CHAR);
    n->ch = ch;
    return n;
}

static int32_t node_fixed_width(const Node *n) {
    if (!n) return 0;
    switch (n->kind) {
    case N_EMPTY:
    case N_BOL:
    case N_EOL:
    case N_BOS:
    case N_EOS:
    case N_WORDB:
    case N_NWORDB:
    case N_LOOK:
        return 0;
    case N_CHAR:
    case N_ANY:
    case N_CLASS:
        return 1;
    case N_GROUP:
        return node_fixed_width(n->a);
    case N_CAT: {
        int32_t wa = node_fixed_width(n->a);
        int32_t wb = node_fixed_width(n->b);
        if (wa < 0 || wb < 0 || (int64_t)wa + (int64_t)wb > 0x3FFFFFFF) return -1;
        return wa + wb;
    }
    case N_ALT: {
        int32_t wa = node_fixed_width(n->a);
        int32_t wb = node_fixed_width(n->b);
        if (wa < 0 || wa != wb) return -1;
        return wa;
    }
    case N_REP: {
        int32_t wa = node_fixed_width(n->a);
        if (wa < 0 || n->max != n->min) return -1;
        if ((int64_t)n->min * (int64_t)wa > 0x3FFFFFFF) return -1;
        return n->min * wa;
    }
    }
    return -1;
}

static Node *parse_atom(Parser *p) {
    uint32_t c = peek(p);
    if (c == '(') {
        p->at++;
        int32_t group = -1;
        int look = 0, lookbehind = 0, negate = 0;
        if (peek(p) == '?') {
            p->at++;
            uint32_t kind = peek(p);
            if (kind == ':') {
                p->at++;
            } else if (kind == 'P') {
                p->at++;
                if (peek(p) == '=') {
                    re_fail("a named backreference is not supported",
                            "the NFA runs one pass");
                }
                if (peek(p) != '<') {
                    re_fail("unsupported group syntax after (?P", NULL);
                }
                p->at++;
                int32_t start = p->at;
                while (!at_end(p) && peek(p) != '>') {
                    p->at++;
                }
                if (at_end(p)) {
                    re_fail("unterminated group name", NULL);
                }
                if (p->look_depth) {
                    re_fail("a capturing group inside a lookahead is not supported",
                            "use (?:...) there");
                }
                int32_t name_cps = p->at - start;
                p->at++; /* the > */
                group = ++p->ngroups;
                char *name = re_alloc((size_t)name_cps * 4 + 1);
                int32_t name_len = 0;
                for (int32_t k = 0; k < name_cps; k++) {
                    uint32_t cp = p->src[start + k];
                    if (cp < 0x80) {
                        name[name_len++] = (char)cp;
                    } else if (cp < 0x800) {
                        name[name_len++] = (char)(0xC0 | (cp >> 6));
                        name[name_len++] = (char)(0x80 | (cp & 0x3F));
                    } else if (cp < 0x10000) {
                        name[name_len++] = (char)(0xE0 | (cp >> 12));
                        name[name_len++] = (char)(0x80 | ((cp >> 6) & 0x3F));
                        name[name_len++] = (char)(0x80 | (cp & 0x3F));
                    } else {
                        name[name_len++] = (char)(0xF0 | (cp >> 18));
                        name[name_len++] = (char)(0x80 | ((cp >> 12) & 0x3F));
                        name[name_len++] = (char)(0x80 | ((cp >> 6) & 0x3F));
                        name[name_len++] = (char)(0x80 | (cp & 0x3F));
                    }
                }
                name[name_len] = '\0';
                p->prog->names =
                    re_grow(p->prog->names, (size_t)(p->prog->nnames + 1) * sizeof(char *));
                p->prog->name_group =
                    re_grow(p->prog->name_group, (size_t)(p->prog->nnames + 1) * sizeof(int32_t));
                p->prog->names[p->prog->nnames] = name;
                p->prog->name_group[p->prog->nnames] = group;
                p->prog->nnames++;
            } else if (kind == '=' || kind == '!') {
                p->at++;
                look = 1;
                negate = kind == '!';
            } else if (kind == '<') {
                p->at++;
                uint32_t after = peek(p);
                if (after == '=' || after == '!') {
                    p->at++;
                    look = 1;
                    lookbehind = 1;
                    negate = after == '!';
                } else {
                    re_fail("unsupported group syntax after (?<", NULL);
                }
            } else if (kind == '#') {
                while (!at_end(p) && peek(p) != ')') {
                    p->at++;
                }
                if (at_end(p)) {
                    re_fail("unterminated comment group", NULL);
                }
                p->at++;
                return node_new(p, N_EMPTY);
            } else {
                re_fail("unsupported group syntax", NULL);
            }
        } else {
            if (p->look_depth) {
                re_fail("a capturing group inside a lookahead is not supported",
                        "use (?:...) there");
            }
            group = ++p->ngroups;
        }
        p->look_depth += look;
        Node *body = parse_alt(p);
        p->look_depth -= look;
        if (peek(p) != ')') {
            re_fail("unbalanced parenthesis", NULL);
        }
        p->at++;
        Node *n = node_new(p, look ? N_LOOK : N_GROUP);
        n->group = group;
        n->negate = negate;
        n->width = -1;
        if (lookbehind) {
            int32_t width = node_fixed_width(body);
            if (width < 0) {
                re_fail("lookbehind requires a fixed-width pattern", NULL);
            }
            n->width = width;
        }
        n->a = body;
        return n;
    }
    if (c == '[') {
        p->at++;
        return parse_class(p);
    }
    if (c == '.') {
        p->at++;
        return node_new(p, N_ANY);
    }
    if (c == '^') {
        p->at++;
        return node_new(p, N_BOL);
    }
    if (c == '$') {
        p->at++;
        return node_new(p, N_EOL);
    }
    if (c == '\\') {
        p->at++;
        if (at_end(p)) {
            re_fail("pattern ends with a backslash", NULL);
        }
        uint32_t esc = take(p);
        if (esc >= '1' && esc <= '9') {
            re_fail("a backreference is not supported", "the NFA runs one pass");
        }
        if (esc == 'b') {
            return node_new(p, N_WORDB);
        }
        if (esc == 'B') {
            return node_new(p, N_NWORDB);
        }
        if (esc == 'A') {
            return node_new(p, N_BOS);
        }
        if (esc == 'Z' || esc == 'z') {
            return node_new(p, N_EOS);
        }
        int32_t index = class_new(p->prog);
        if (class_add_escape(&p->prog->classes[index], esc)) {
            class_finish(p->prog, &p->prog->classes[index]);
            Node *n = node_new(p, N_CLASS);
            n->cls = index;
            return n;
        }
        p->prog->nclasses--; /* the class was not needed */
        int32_t cp = escape_code_point(p, esc);
        if (cp < 0) {
            re_fail("unsupported escape", NULL);
        }
        return char_node(p, cp);
    }
    p->at++;
    return char_node(p, (int32_t)c);
}

/* `*`, `+`, `?` and `{m,n}`, greedy or, with a trailing `?`, lazy. */
static Node *parse_repeat(Parser *p) {
    Node *atom = parse_atom(p);
    for (;;) {
        uint32_t c = peek(p);
        int32_t min, max;
        if (c == '*') {
            p->at++;
            min = 0;
            max = -1;
        } else if (c == '+') {
            p->at++;
            min = 1;
            max = -1;
        } else if (c == '?') {
            p->at++;
            min = 0;
            max = 1;
        } else if (c == '{') {
            /* Only a well-formed count is a repeat; `a{` and `a{x}` are the
             * literal bytes, which is what CPython does. */
            int32_t save = p->at;
            p->at++;
            int32_t low = 0;
            int digits = 0;
            while (!at_end(p) && peek(p) >= '0' && peek(p) <= '9') {
                low = low * 10 + (int32_t)(take(p) - '0');
                digits++;
            }
            if (!digits) {
                p->at = save;
                break;
            }
            int32_t high = low;
            if (peek(p) == ',') {
                p->at++;
                if (peek(p) == '}') {
                    high = -1;
                } else {
                    high = 0;
                    int more = 0;
                    while (!at_end(p) && peek(p) >= '0' && peek(p) <= '9') {
                        high = high * 10 + (int32_t)(take(p) - '0');
                        more++;
                    }
                    if (!more) {
                        p->at = save;
                        break;
                    }
                }
            }
            if (peek(p) != '}') {
                p->at = save;
                break;
            }
            p->at++;
            if (high >= 0 && high < low) {
                re_fail("bad repeat interval", NULL);
            }
            min = low;
            max = high;
        } else {
            break;
        }
        int32_t greedy = 1;
        if (peek(p) == '?') {
            p->at++;
            greedy = 0;
        } else if (peek(p) == '+') {
            re_fail("a possessive quantifier is not supported", NULL);
        }
        Node *n = node_new(p, N_REP);
        n->a = atom;
        n->min = min;
        n->max = max;
        n->greedy = greedy;
        atom = n;
    }
    return atom;
}

static Node *parse_cat(Parser *p) {
    Node *left = NULL;
    while (!at_end(p) && peek(p) != '|' && peek(p) != ')') {
        Node *right = parse_repeat(p);
        if (!left) {
            left = right;
        } else {
            Node *n = node_new(p, N_CAT);
            n->a = left;
            n->b = right;
            left = n;
        }
    }
    return left ? left : node_new(p, N_EMPTY);
}

static Node *parse_alt(Parser *p) {
    Node *left = parse_cat(p);
    while (peek(p) == '|') {
        p->at++;
        Node *right = parse_cat(p);
        Node *n = node_new(p, N_ALT);
        n->a = left;
        n->b = right;
        left = n;
    }
    return left;
}

/* ----------------------------------------------------------- the compiler */

/* A program grows by emitting instructions and patching branch targets
 * afterwards, which is why `emit` returns the index it wrote at. */
static int32_t emit(ReProg *prog, int32_t op, int32_t x, int32_t y) {
    if (prog->len == prog->cap) {
        prog->cap = prog->cap ? prog->cap * 2 : 64;
        prog->prog = re_grow(prog->prog, (size_t)prog->cap * sizeof(ReInst));
    }
    prog->prog[prog->len].op = op;
    prog->prog[prog->len].x = x;
    prog->prog[prog->len].y = y;
    return prog->len++;
}

/* An unbounded `{m,}` or a `*` inside a `{m,n}` would let the expansion below
 * run away, so the total is capped and the refusal names the number. */
#define RE_MAX_PROG 100000

static void compile_node(ReProg *prog, Node *n);

/* One copy of `n`, for the counted repeats. The AST is a DAG after this --
 * `compile_node` only reads -- so a repeat emits its body several times from
 * the same nodes rather than cloning them. */
static void compile_repeat(ReProg *prog, Node *n) {
    Node *body = n->a;
    int32_t min = n->min;
    int32_t max = n->max;

    /* `x{m,}` is m copies then a star; `x{m,n}` is m copies then n-m optionals.
     * `x*` and `x+` are the m = 0 and m = 1 cases of the first. */
    for (int32_t i = 0; i < min; i++) {
        compile_node(prog, body);
        if (prog->len > RE_MAX_PROG) {
            re_fail("repeat count is too large", "the expansion would not fit");
        }
    }
    if (max < 0) {
        /* L1: SPLIT body, out   body   JMP L1   out: */
        int32_t split = emit(prog, OP_SPLIT, 0, 0);
        int32_t body_at = prog->len;
        compile_node(prog, body);
        emit(prog, OP_JMP, split, 0);
        int32_t out = prog->len;
        if (n->greedy) {
            prog->prog[split].x = body_at;
            prog->prog[split].y = out;
        } else {
            prog->prog[split].x = out;
            prog->prog[split].y = body_at;
        }
        return;
    }
    /* The optional tail. Each is its own SPLIT so that `x{1,3}` can stop after
     * one, two or three, and every SPLIT jumps to the same exit. */
    int32_t optional = max - min;
    if (optional <= 0) {
        return;
    }
    int32_t *splits = re_alloc((size_t)optional * sizeof(int32_t));
    for (int32_t i = 0; i < optional; i++) {
        splits[i] = emit(prog, OP_SPLIT, 0, 0);
        int32_t body_at = prog->len;
        compile_node(prog, body);
        if (n->greedy) {
            prog->prog[splits[i]].x = body_at;
        } else {
            prog->prog[splits[i]].y = body_at;
        }
        if (prog->len > RE_MAX_PROG) {
            re_fail("repeat count is too large", "the expansion would not fit");
        }
    }
    int32_t out = prog->len;
    for (int32_t i = 0; i < optional; i++) {
        if (n->greedy) {
            prog->prog[splits[i]].y = out;
        } else {
            prog->prog[splits[i]].x = out;
        }
    }
    free(splits);
}

static void compile_node(ReProg *prog, Node *n) {
    switch (n->kind) {
    case N_EMPTY:
        return;
    case N_CHAR:
        emit(prog, OP_CHAR, n->ch, 0);
        return;
    case N_ANY:
        emit(prog, OP_ANY, 0, 0);
        return;
    case N_CLASS:
        emit(prog, OP_CLASS, n->cls, 0);
        return;
    case N_BOL:
        emit(prog, OP_BOL, 0, 0);
        return;
    case N_EOL:
        emit(prog, OP_EOL, 0, 0);
        return;
    case N_BOS:
        emit(prog, OP_BOS, 0, 0);
        return;
    case N_EOS:
        emit(prog, OP_EOS, 0, 0);
        return;
    case N_WORDB:
        emit(prog, OP_WORDB, 0, 0);
        return;
    case N_NWORDB:
        emit(prog, OP_NWORDB, 0, 0);
        return;
    case N_CAT:
        compile_node(prog, n->a);
        compile_node(prog, n->b);
        return;
    case N_ALT: {
        /* SPLIT left, right -- and `x` before `y` is what makes `a|ab` match
         * `a`, because `addthread` walks the preferred branch first. */
        int32_t split = emit(prog, OP_SPLIT, 0, 0);
        prog->prog[split].x = prog->len;
        compile_node(prog, n->a);
        int32_t jump = emit(prog, OP_JMP, 0, 0);
        prog->prog[split].y = prog->len;
        compile_node(prog, n->b);
        prog->prog[jump].x = prog->len;
        return;
    }
    case N_GROUP:
        if (n->group >= 0) {
            emit(prog, OP_SAVE, n->group * 2, 0);
            compile_node(prog, n->a);
            emit(prog, OP_SAVE, n->group * 2 + 1, 0);
        } else {
            compile_node(prog, n->a);
        }
        return;
    case N_REP:
        compile_repeat(prog, n);
        return;
    case N_LOOK: {
        /* LOOK/LOOKB body, arg   JMP out   body: ... MATCH   out:
         * The body is only ever run by the sub-run `addthread` starts at LOOK;
         * the JMP keeps the main run's threads out of it. */
        int32_t op = n->width >= 0 ? OP_LOOKB : OP_LOOK;
        int32_t arg = n->width >= 0 ? ((n->width << 1) | n->negate) : n->negate;
        int32_t look = emit(prog, op, 0, arg);
        int32_t jump = emit(prog, OP_JMP, 0, 0);
        prog->prog[look].x = prog->len;
        compile_node(prog, n->a);
        emit(prog, OP_MATCH, 0, 0);
        prog->prog[jump].x = prog->len;
        return;
    }
    }
}

/* ------------------------------------------------------------- the Pike VM */

/* The subject as code points, with the byte offset of each so a span can be
 * cut from the UTF-8 again. `byte[n]` is the total length. */
typedef struct {
    uint32_t *cp;
    int32_t *byte;
    int32_t n;
    const char *s;
} Subject;

static void subject_open(Subject *subject, double text) {
    const char *s = pyib_str_buffer(text);
    int32_t len = pyib_str_length(text);
    subject->s = s;
    subject->cp = re_alloc(((size_t)len + 1) * sizeof(uint32_t));
    subject->byte = re_alloc(((size_t)len + 1) * sizeof(int32_t));
    int32_t n = 0;
    for (int32_t at = 0; at < len;) {
        uint32_t cp;
        int32_t step = pyib_next_code_point(s, len, at, &cp);
        if (step <= 0) { cp = (unsigned char)s[at]; step = 1; }
        subject->cp[n] = cp;
        subject->byte[n] = at;
        n++;
        at += step;
    }
    subject->byte[n] = len;
    subject->n = n;
}

static void subject_close(Subject *subject) {
    free(subject->cp);
    free(subject->byte);
}

/* The str for characters [start, end). */
static double subject_slice(const Subject *subject, int32_t start, int32_t end) {
    return pyib_str_new(subject->s + subject->byte[start], subject->byte[end] - subject->byte[start]);
}

/* Capture slots are shared between threads and copied on write, because a
 * SPLIT would otherwise duplicate the whole array at every branch. */
typedef struct {
    int32_t refs;
    int32_t n;
    int32_t slots[1];
} Caps;

static Caps *caps_new(int32_t n) {
    Caps *c = re_alloc(sizeof(Caps) + (size_t)(n > 0 ? n - 1 : 0) * sizeof(int32_t));
    c->refs = 1;
    c->n = n;
    for (int32_t i = 0; i < n; i++) {
        c->slots[i] = -1;
    }
    return c;
}

static Caps *caps_hold(Caps *c) {
    c->refs++;
    return c;
}

static void caps_drop(Caps *c) {
    if (c && --c->refs == 0) {
        free(c);
    }
}

static Caps *caps_write(Caps *c, int32_t slot, int32_t value) {
    if (c->refs > 1) {
        Caps *copy = re_alloc(sizeof(Caps) + (size_t)(c->n > 0 ? c->n - 1 : 0) * sizeof(int32_t));
        copy->refs = 1;
        copy->n = c->n;
        memcpy(copy->slots, c->slots, (size_t)c->n * sizeof(int32_t));
        c->refs--;
        c = copy;
    }
    c->slots[slot] = value;
    return c;
}

typedef struct {
    int32_t pc;
    Caps *caps;
} Thread;

typedef struct {
    Thread *threads;
    int32_t n;
    int32_t *seen; /* the generation each pc was last added in */
} ThreadList;

/* Whether the characters before and at `at` straddle a word boundary. */
static int at_word_boundary(const ReProg *prog, const Subject *subject, int32_t at) {
    int before = at > 0 && re_is_word(prog, subject->cp[at - 1]);
    int after = at < subject->n && re_is_word(prog, subject->cp[at]);
    return before != after;
}

static int re_run_from(ReProg *prog, const Subject *subject, int32_t start_pc, int32_t from,
                       int anchored, int fullmatch, int32_t no_empty_at, int32_t *out,
                       int32_t nslots);

/* Add `pc` and everything reachable from it without consuming a character.
 *
 * Recursive through SPLIT/JMP/SAVE and the assertions, in *priority* order: the
 * preferred branch of a SPLIT goes in first, so the list stays ordered by the
 * same preference a backtracker would explore, and the first MATCH found is
 * Python's answer. `seen` keeps a pc from being added twice in one step, which
 * is what makes the whole simulation linear. */
static void addthread(ThreadList *list, ReProg *prog, int32_t pc, Caps *caps,
                      const Subject *subject, int32_t at, int32_t gen) {
    if (list->seen[pc] == gen) {
        return;
    }
    list->seen[pc] = gen;
    ReInst *inst = &prog->prog[pc];
    const uint32_t *s = subject->cp;
    int32_t len = subject->n;
    switch (inst->op) {
    case OP_JMP:
        addthread(list, prog, inst->x, caps, subject, at, gen);
        return;
    case OP_SPLIT:
        addthread(list, prog, inst->x, caps, subject, at, gen);
        addthread(list, prog, inst->y, caps, subject, at, gen);
        return;
    case OP_SAVE: {
        Caps *next = caps_write(caps_hold(caps), inst->x, at);
        addthread(list, prog, pc + 1, next, subject, at, gen);
        caps_drop(next);
        return;
    }
    case OP_BOL:
        if (at == 0 || ((prog->flags & RE_MULTILINE) && s[at - 1] == '\n')) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    case OP_EOL:
        if (at == len || ((prog->flags & RE_MULTILINE) && s[at] == '\n') ||
            (at == len - 1 && s[at] == '\n')) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    case OP_BOS:
        if (at == 0) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    case OP_EOS:
        if (at == len) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    case OP_WORDB:
        if (at_word_boundary(prog, subject, at)) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    case OP_NWORDB:
        if (!at_word_boundary(prog, subject, at)) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    case OP_LOOK: {
        int32_t nslots = 2 * (prog->ngroups + 1);
        int32_t *scratch = re_alloc((size_t)nslots * sizeof(int32_t));
        int found = re_run_from(prog, subject, inst->x, at, 1, 0, -1, scratch, nslots);
        free(scratch);
        if (found != inst->y) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    }
    case OP_LOOKB: {
        int32_t negate = inst->y & 1;
        int32_t width = inst->y >> 1;
        int found = 0;
        if (at >= width) {
            int32_t nslots = 2 * (prog->ngroups + 1);
            int32_t *scratch = re_alloc((size_t)nslots * sizeof(int32_t));
            found = re_run_from(prog, subject, inst->x, at - width, 1, 0, -1, scratch, nslots);
            free(scratch);
        }
        if (found != negate) {
            addthread(list, prog, pc + 1, caps, subject, at, gen);
        }
        return;
    }
    default:
        list->threads[list->n].pc = pc;
        list->threads[list->n].caps = caps_hold(caps);
        list->n++;
        return;
    }
}

static void list_clear(ThreadList *list) {
    for (int32_t i = 0; i < list->n; i++) {
        caps_drop(list->threads[i].caps);
    }
    list->n = 0;
}

/* Run the program from `start_pc` over the subject starting at `from`.
 *
 * `anchored` pins the match to `from` (`re.match`, and a lookahead's body);
 * otherwise the start is searched for, which the VM does by seeding a fresh
 * thread at every position until one matches. `out` receives the capture
 * slots on success.
 *
 * The seeding is what a real `.*?` prefix would do and is written out instead,
 * so that the *first* position that can match wins -- leftmost, then, among
 * matches at that position, first by priority. Once any thread has matched, no
 * new start is seeded, which is what keeps a later start from winning. */
static int re_run_from(ReProg *prog, const Subject *subject, int32_t start_pc, int32_t from,
                       int anchored, int fullmatch, int32_t no_empty_at, int32_t *out,
                       int32_t nslots) {
    int32_t len = subject->n;
    ThreadList current, next;
    current.threads = re_alloc((size_t)prog->len * sizeof(Thread));
    next.threads = re_alloc((size_t)prog->len * sizeof(Thread));
    current.seen = re_alloc((size_t)prog->len * sizeof(int32_t));
    next.seen = re_alloc((size_t)prog->len * sizeof(int32_t));
    for (int32_t i = 0; i < prog->len; i++) {
        current.seen[i] = -1;
        next.seen[i] = -1;
    }
    current.n = 0;
    next.n = 0;

    Caps *matched = NULL;
    int32_t gen = 0;
    Caps *empty = caps_new(nslots);

    for (int32_t at = from;; at++) {
        if (!matched && (at == from || !anchored)) {
            Caps *seed = caps_write(caps_hold(empty), 0, at);
            addthread(&current, prog, start_pc, seed, subject, at, gen);
            caps_drop(seed);
        }
        if (current.n == 0 && (matched || anchored)) {
            break;
        }
        gen++;
        int64_t ch = at < len ? (int64_t)subject->cp[at] : -1;
        for (int32_t i = 0; i < current.n; i++) {
            Thread *t = &current.threads[i];
            ReInst *inst = &prog->prog[t->pc];
            int advance = 0;
            switch (inst->op) {
            case OP_CHAR:
                advance = ch >= 0 && ch == inst->x;
                break;
            case OP_ANY:
                advance = ch >= 0 && ((prog->flags & RE_DOTALL) || ch != '\n');
                break;
            case OP_CLASS:
                advance = ch >= 0 && class_has(prog, &prog->classes[inst->x], (uint32_t)ch);
                break;
            case OP_MATCH:
                /* `no_empty_at` is sre's must_advance: the scan just found an
                 * empty match there, so another one at the same place is not
                 * an answer -- but a longer match from it is. */
                if ((!fullmatch || at == len) && !(at == no_empty_at && t->caps->slots[0] == at)) {
                    /* Every thread behind this one is lower priority, so its
                     * answer can no longer win. Cutting them here is what makes
                     * `a|ab` answer `a`. */
                    caps_drop(matched);
                    matched = caps_write(caps_hold(t->caps), 1, at);
                    for (int32_t j = i + 1; j < current.n; j++) {
                        caps_drop(current.threads[j].caps);
                    }
                    current.n = i + 1;
                }
                break;
            default:
                break;
            }
            if (advance) {
                addthread(&next, prog, t->pc + 1, t->caps, subject, at + 1, gen);
            }
        }
        list_clear(&current);
        ThreadList swap = current;
        current = next;
        next = swap;
        if (at >= len) {
            break;
        }
    }

    int found = matched != NULL;
    if (found) {
        memcpy(out, matched->slots, (size_t)nslots * sizeof(int32_t));
    }
    caps_drop(matched);
    caps_drop(empty);
    list_clear(&current);
    list_clear(&next);
    free(current.threads);
    free(next.threads);
    free(current.seen);
    free(next.seen);
    return found;
}

static int re_run(ReProg *prog, const Subject *subject, int32_t from, int anchored,
                  int fullmatch, int32_t *out, int32_t nslots) {
    return re_run_from(prog, subject, 0, from, anchored, fullmatch, -1, out, nslots);
}

/* The next match of a scan (`findall`, `sub`, `split`) from `pos`, where the
 * previous match was empty when `*must_advance` is set. Python 3.7's rule: a
 * scan resumes where the last match ended, and only an empty match exactly
 * there is excluded -- so `re.findall(".*?", "ab")` is `['', 'a', '', 'b', '']`. */
static int re_scan(ReProg *prog, const Subject *subject, int32_t pos, int *must_advance,
                   int32_t *out, int32_t nslots) {
    if (!re_run_from(prog, subject, 0, pos, 0, 0, *must_advance ? pos : -1, out, nslots)) {
        return 0;
    }
    *must_advance = out[0] == out[1];
    return 1;
}

/* --------------------------------------------------------------- the API */

static ReProg *prog_at(double id, const char *what) {
    if (!(id >= 0 && id <= 9007199254740991.0) || (double)(uint64_t)id != id)
        re_fail(what, "not a compiled pattern");
    int32_t index = pyib_id_index_of(id);
    if (id < 0 || id > 9007199254740991.0 || index < 0 || index >= re_prog_count
        || re_progs[index].value == NULL || re_progs[index].generation != pyib_id_gen_of(id)) {
        re_fail(what, "not a compiled pattern");
    }
    return re_progs[index].value;
}

static ReMatch *match_at(double id) {
    if (!(id >= 0 && id <= 9007199254740991.0) || (double)(uint64_t)id != id)
        re_fail("match object", "not a match");
    int32_t index = pyib_id_index_of(id);
    if (id < 0 || id > 9007199254740991.0 || index < 0 || index >= re_match_count
        || re_matches[index].value == NULL || re_matches[index].generation != pyib_id_gen_of(id)) {
        re_fail("match object", "not a match");
    }
    return re_matches[index].value;
}

static double re_row_new(ReRow **rows, int32_t *count, int32_t *cap, int32_t *head, void *value) {
    int32_t index;
    if (*head >= 0) {
        index = *head;
        *head = (*rows)[index].next;
    } else {
        if (*count == INT32_MAX) re_fail("table exhausted", NULL);
        if (*count == *cap) {
            int32_t old = *cap;
            *cap = old ? (old > INT32_MAX / 2 ? INT32_MAX : old * 2) : 8;
            *rows = re_grow(*rows, (size_t)*cap * sizeof(ReRow));
            memset(*rows + old, 0, (size_t)(*cap - old) * sizeof(ReRow));
        }
        index = (*count)++;
    }
    (*rows)[index].value = value;
    pyib_gc_add_allocation_debt(1);
    return pyib_id_pack(index, (*rows)[index].generation);
}

/* `re.compile(pattern, flags)`. Returns the row index a `PYIB_TAG_PATTERN`
 * payload carries. */
double pyib_re_compile(double pattern_id, int32_t flags) {
    ReProg *prog = re_alloc(sizeof(ReProg));
    memset(prog, 0, sizeof(ReProg));
    prog->flags = flags;
    prog->source = pattern_id;

    Subject pattern;
    subject_open(&pattern, pattern_id);
    int32_t start = 0;
    while (start + 2 < pattern.n && pattern.cp[start] == '(' && pattern.cp[start + 1] == '?') {
        int32_t k = start + 2;
        int32_t extra = 0;
        int valid = 0;
        while (k < pattern.n && pattern.cp[k] != ')') {
            uint32_t fc = pattern.cp[k++];
            if (fc == 'i') { extra |= RE_IGNORECASE; valid = 1; }
            else if (fc == 'm') { extra |= RE_MULTILINE; valid = 1; }
            else if (fc == 's') { extra |= RE_DOTALL; valid = 1; }
            else if (fc == 'x') { extra |= RE_VERBOSE; valid = 1; }
            else if (fc == 'a') { extra |= RE_ASCII; valid = 1; }
            else if (fc == 'u' || fc == 'L') { valid = 1; }
            else { valid = 0; break; }
        }
        if (!valid || k >= pattern.n || pattern.cp[k] != ')') {
            break;
        }
        flags |= extra;
        prog->flags = flags;
        start = k + 1;
    }
    const uint32_t *pat_src = pattern.cp + start;
    int32_t pat_len = pattern.n - start;
    uint32_t *stripped = NULL;
    Parser p;
    memset(&p, 0, sizeof(Parser));
    if (flags & RE_VERBOSE) {
        stripped = re_alloc((size_t)(pat_len ? pat_len : 1) * sizeof(uint32_t));
        int32_t out = 0;
        int in_class = 0;
        int class_first = 0;
        for (int32_t i = 0; i < pat_len; i++) {
            uint32_t c = pat_src[i];
            if (c == '\\') {
                stripped[out++] = c;
                if (i + 1 < pat_len) {
                    stripped[out++] = pat_src[++i];
                }
                class_first = 0;
            } else if (in_class) {
                stripped[out++] = c;
                if (class_first && c == '^') {
                    continue;
                }
                if (!class_first && c == ']') {
                    in_class = 0;
                }
                class_first = 0;
            } else if (c == '[') {
                stripped[out++] = c;
                in_class = 1;
                class_first = 1;
            } else if (c == '#') {
                while (i < pat_len && pat_src[i] != '\n') {
                    i++;
                }
            } else if (c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' || c == '\v') {
                continue;
            } else {
                stripped[out++] = c;
            }
        }
        p.src = stripped;
        p.len = out;
    } else {
        p.src = pat_src;
        p.len = pat_len;
    }
    p.prog = prog;

    Node *root = parse_alt(&p);
    if (p.at != p.len) {
        re_fail("unbalanced parenthesis", NULL);
    }
    prog->ngroups = p.ngroups;
    /* The pattern proper first, so a run starts at pc 0; lookahead bodies are
     * placed inline behind a jump (`compile_node`). */
    compile_node(prog, root);
    emit(prog, OP_MATCH, 0, 0);
    arena_free(&p.arena);
    free(stripped);
    subject_close(&pattern);

    return re_row_new(&re_progs, &re_prog_count, &re_prog_cap, &re_prog_free, prog);
}

double pyib_re_pattern_source(double pattern) { return prog_at(pattern, "pattern")->source; }

double pyib_re_group_count(double pattern) {
    return (double)prog_at(pattern, "pattern")->ngroups;
}

/* Mint a match row from the slots a run filled. */
static double match_new(ReProg *prog, double pattern, double subject, const int32_t *slots) {
    ReMatch *m = re_alloc(sizeof(ReMatch));
    m->subject = subject;
    m->pattern = pattern;
    m->ngroups = prog->ngroups;
    int32_t nslots = 2 * (prog->ngroups + 1);
    m->slots = re_alloc((size_t)nslots * sizeof(int32_t));
    memcpy(m->slots, slots, (size_t)nslots * sizeof(int32_t));
    return re_row_new(&re_matches, &re_match_count, &re_match_cap, &re_match_free, m);
}

/* Lifecycle stays with the private tables; the collector supplies its visitor. */
void pyib_re_gc_begin(void) {
    for (int32_t i = 0; i < re_prog_count; i++) re_progs[i].marked = 0;
    for (int32_t i = 0; i < re_match_count; i++) re_matches[i].marked = 0;
}

void pyib_re_gc_trace(double value, int32_t tag,
                       void (*visit)(void *, double, int32_t), void *context) {
    int32_t index = pyib_id_index_of(value);
    if (tag == PYIB_TAG_MATCH) {
        ReMatch *match = match_at(value);
        if (re_matches[index].marked) return;
        re_matches[index].marked = 1;
        visit(context, match->subject, PYIB_TAG_STRING);
        visit(context, match->pattern, PYIB_TAG_PATTERN);
    } else {
        ReProg *prog = prog_at(value, "pattern");
        if (re_progs[index].marked) return;
        re_progs[index].marked = 1;
        visit(context, prog->source, PYIB_TAG_STRING);
    }
}

static void re_row_release(ReRow *row, int32_t index, int32_t *head) {
    row->value = NULL;
    /* Retire the row on generation exhaustion, so a stale handle never revives. */
    if (row->generation == PYIB_ID_GEN_MASK) return;
    row->generation++;
    row->next = *head;
    *head = index;
}

int32_t pyib_re_gc_sweep(void) {
    int32_t live = 0;
    for (int32_t i = 0; i < re_match_count; i++) {
        ReMatch *match = re_matches[i].value;
        if (!match) continue;
        if (re_matches[i].marked) { live++; continue; }
        free(match->slots);
        free(match);
        re_row_release(&re_matches[i], i, &re_match_free);
    }
    for (int32_t i = 0; i < re_prog_count; i++) {
        ReProg *prog = re_progs[i].value;
        if (!prog) continue;
        if (re_progs[i].marked) { live++; continue; }
        free(prog->prog);
        for (int32_t c = 0; c < prog->nclasses; c++) free(prog->classes[c].ranges);
        free(prog->classes);
        for (int32_t n = 0; n < prog->nnames; n++) free(prog->names[n]);
        free(prog->names);
        free(prog->name_group);
        free(prog);
        re_row_release(&re_progs[i], i, &re_prog_free);
    }
    return live;
}

/* The three entry points differ only in where the match may start and whether
 * it has to reach the end: `search` anywhere, `match` at the start, `fullmatch`
 * at the start and through to the end. -1 means no match, which the emitter
 * turns into `None`. */
static double re_apply(double pattern, double subject, int32_t from, int anchored,
                       int fullmatch) {
    ReProg *prog = prog_at(pattern, "pattern");
    Subject subj;
    subject_open(&subj, subject);
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));
    int found = re_run(prog, &subj, from, anchored, fullmatch, slots, nslots);
    double out = -1.0;
    if (found) {
        out = match_new(prog, pattern, subject, slots);
    }
    free(slots);
    subject_close(&subj);
    return out;
}

double pyib_re_search(double pattern, double subject) {
    return re_apply(pattern, subject, 0, 0, 0);
}

double pyib_re_match(double pattern, double subject) {
    return re_apply(pattern, subject, 0, 1, 0);
}

double pyib_re_fullmatch(double pattern, double subject) {
    return re_apply(pattern, subject, 0, 1, 1);
}

/* --------------------------------------------------------- match accessors */

/* The group a name or a number refers to, checked against the pattern. */
static int32_t group_index(ReMatch *m, double which, int32_t is_name) {
    if (is_name) {
        ReProg *prog = prog_at(m->pattern, "pattern");
        const char *name = pyib_str_buffer(which);
        int32_t len = pyib_str_length(which);
        for (int32_t i = 0; i < prog->nnames; i++) {
            if ((int32_t)strlen(prog->names[i]) == len &&
                memcmp(prog->names[i], name, (size_t)len) == 0) {
                return prog->name_group[i];
            }
        }
        re_fail("no such group", name);
    }
    int32_t index = (int32_t)which;
    if (index < 0 || index > m->ngroups) {
        re_fail("no such group", NULL);
    }
    return index;
}

/* The byte offset of character `index` in a match's subject. */
static int32_t match_byte(ReMatch *m, int32_t index) {
    const char *s = pyib_str_buffer(m->subject);
    int32_t len = pyib_str_length(m->subject);
    int32_t at = 0;
    for (int32_t k = 0; k < index && at < len; k++) {
        uint32_t cp;
        int32_t step = pyib_next_code_point(s, len, at, &cp);
        at += step > 0 ? step : 1;
    }
    return at;
}

static double match_text(ReMatch *m, int32_t start, int32_t end) {
    int32_t from = match_byte(m, start);
    int32_t to = from;
    const char *s = pyib_str_buffer(m->subject);
    int32_t len = pyib_str_length(m->subject);
    for (int32_t k = start; k < end && to < len; k++) {
        uint32_t cp;
        int32_t step = pyib_next_code_point(s, len, to, &cp);
        to += step > 0 ? step : 1;
    }
    return pyib_str_new(s + from, to - from);
}

/* `m.group(n)` -- the string, or -1 for a group that did not take part, which
 * the emitter turns into `None`. */
double pyib_re_group(double match, double which, int32_t is_name) {
    ReMatch *m = match_at(match);
    int32_t g = group_index(m, which, is_name);
    int32_t start = m->slots[g * 2];
    int32_t end = m->slots[g * 2 + 1];
    if (start < 0 || end < 0) {
        return -1.0;
    }
    return match_text(m, start, end);
}

double pyib_re_start(double match, double which, int32_t is_name) {
    ReMatch *m = match_at(match);
    return (double)m->slots[group_index(m, which, is_name) * 2];
}

double pyib_re_end(double match, double which, int32_t is_name) {
    ReMatch *m = match_at(match);
    return (double)m->slots[group_index(m, which, is_name) * 2 + 1];
}

/* `m.groups()` -- every group but 0, with `None` for the ones that did not take
 * part. */
double pyib_re_groups(double match) {
    ReMatch *m = match_at(match);
    double out = pyib_list_new_reserved(m->ngroups);
    for (int32_t g = 1; g <= m->ngroups; g++) {
        int32_t start = m->slots[g * 2];
        int32_t end = m->slots[g * 2 + 1];
        if (start < 0 || end < 0) {
            pyib_list_append(out, 0.0, PYIB_TAG_NONE);
        } else {
            pyib_list_append(out, match_text(m, start, end), PYIB_TAG_STRING);
        }
    }
    return out;
}

double pyib_re_span(double match, double which, int32_t is_name) {
    ReMatch *m = match_at(match);
    int32_t g = group_index(m, which, is_name);
    double out = pyib_list_new_reserved(2);
    pyib_list_append(out, (double)m->slots[g * 2], PYIB_TAG_INT);
    pyib_list_append(out, (double)m->slots[g * 2 + 1], PYIB_TAG_INT);
    return out;
}

/* ------------------------------------------------------------- scanning */

/* `re.findall`. With no groups the whole match, with one that group, with more
 * a tuple of them -- CPython's rule, and the reason this cannot just return
 * spans. */
double pyib_re_findall(double pattern, double subject) {
    ReProg *prog = prog_at(pattern, "pattern");
    Subject subj;
    subject_open(&subj, subject);
    int32_t len = subj.n;
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));
    double out = pyib_list_new();
    int32_t pos = 0;
    int must_advance = 0;
    while (pos <= len) {
        if (!re_scan(prog, &subj, pos, &must_advance, slots, nslots)) {
            break;
        }
        if (prog->ngroups == 0) {
            pyib_list_append(out, subject_slice(&subj, slots[0], slots[1]), PYIB_TAG_STRING);
        } else if (prog->ngroups == 1) {
            if (slots[2] < 0) {
                pyib_list_append(out, pyib_str_new("", 0), PYIB_TAG_STRING);
            } else {
                pyib_list_append(out, subject_slice(&subj, slots[2], slots[3]), PYIB_TAG_STRING);
            }
        } else {
            double row = pyib_list_new_reserved(prog->ngroups);
            for (int32_t g = 1; g <= prog->ngroups; g++) {
                if (slots[g * 2] < 0) {
                    pyib_list_append(row, pyib_str_new("", 0), PYIB_TAG_STRING);
                } else {
                    pyib_list_append(row, subject_slice(&subj, slots[g * 2], slots[g * 2 + 1]),
                                     PYIB_TAG_STRING);
                }
            }
            pyib_list_append(out, row, PYIB_TAG_TUPLE);
        }
        pos = slots[1];
    }
    free(slots);
    subject_close(&subj);
    return out;
}

/* A growing byte buffer, for the two functions that build a string. */
typedef struct {
    char *data;
    int32_t len;
    int32_t cap;
} Buf;

static void buf_add(Buf *b, const char *data, int32_t len) {
    /* Empty prefixes and replacements are normal. Before the first nonempty
     * append, b->data is still NULL: neither pointer arithmetic on it nor passing
     * it to memcpy is valid, even when the copy length is zero. */
    if (len == 0) {
        return;
    }
    if (b->len + len > b->cap) {
        while (b->cap < b->len + len) {
            b->cap = b->cap ? b->cap * 2 : 64;
        }
        b->data = re_grow(b->data, (size_t)b->cap);
    }
    memcpy(b->data + b->len, data, (size_t)len);
    b->len += len;
}

/* One replacement, with `\1`, `\g<1>`, `\g<name>` and the character escapes
 * expanded against the slots this match filled. */
static void expand_template(Buf *out, ReProg *prog, const char *repl, int32_t repl_len,
                            const Subject *subj, const int32_t *slots) {
    for (int32_t i = 0; i < repl_len;) {
        if (repl[i] != '\\') {
            buf_add(out, repl + i, 1);
            i++;
            continue;
        }
        i++;
        if (i >= repl_len) {
            re_fail("replacement ends with a backslash", NULL);
        }
        char c = repl[i++];
        int32_t group = -1;
        if (c >= '0' && c <= '9') {
            group = c - '0';
            /* CPython reads up to two digits here. */
            if (i < repl_len && repl[i] >= '0' && repl[i] <= '9') {
                group = group * 10 + (repl[i++] - '0');
            }
        } else if (c == 'g') {
            if (i >= repl_len || repl[i] != '<') {
                re_fail("bad group reference in a replacement", NULL);
            }
            i++;
            int32_t start = i;
            while (i < repl_len && repl[i] != '>') {
                i++;
            }
            if (i >= repl_len) {
                re_fail("unterminated group reference in a replacement", NULL);
            }
            int32_t name_len = i - start;
            i++; /* the > */
            int digits = name_len > 0;
            for (int32_t k = 0; k < name_len; k++) {
                if (repl[start + k] < '0' || repl[start + k] > '9') {
                    digits = 0;
                }
            }
            if (digits) {
                group = 0;
                for (int32_t k = 0; k < name_len; k++) {
                    group = group * 10 + (repl[start + k] - '0');
                }
            } else {
                for (int32_t k = 0; k < prog->nnames; k++) {
                    if ((int32_t)strlen(prog->names[k]) == name_len &&
                        memcmp(prog->names[k], repl + start, (size_t)name_len) == 0) {
                        group = prog->name_group[k];
                    }
                }
                if (group < 0) {
                    re_fail("no such group in a replacement", NULL);
                }
            }
        } else {
            int32_t byte = escape_byte((unsigned char)c);
            if (byte < 0) {
                re_fail("unsupported escape in a replacement", NULL);
            }
            char one = (char)byte;
            buf_add(out, &one, 1);
            continue;
        }
        if (group > prog->ngroups) {
            re_fail("no such group in a replacement", NULL);
        }
        int32_t start = slots[group * 2];
        int32_t end = slots[group * 2 + 1];
        /* A group that did not take part contributes nothing, which is what
         * CPython does for `\1` on an unmatched optional group. */
        if (start >= 0 && end >= 0) {
            buf_add(out, subj->s + subj->byte[start], subj->byte[end] - subj->byte[start]);
        }
    }
}

/* `re.sub` and `re.subn` share this; `count` of 0 means every occurrence, and
 * `*replaced` receives how many were made. */
static double re_sub_inner(double pattern, double repl_id, double subject, int32_t count,
                           int32_t *replaced) {
    ReProg *prog = prog_at(pattern, "pattern");
    Subject subj;
    subject_open(&subj, subject);
    const char *s = subj.s;
    int32_t len = subj.n;
    const int32_t *byte = subj.byte;
    const char *repl = pyib_str_buffer(repl_id);
    int32_t repl_len = pyib_str_length(repl_id);
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));

    Buf out;
    memset(&out, 0, sizeof(Buf));
    int32_t pos = 0;
    int32_t copied = 0;
    int32_t made = 0;
    int must_advance = 0;
    while (pos <= len && (count <= 0 || made < count)) {
        if (!re_scan(prog, &subj, pos, &must_advance, slots, nslots)) {
            break;
        }
        buf_add(&out, s + byte[copied], byte[slots[0]] - byte[copied]);
        expand_template(&out, prog, repl, repl_len, &subj, slots);
        copied = slots[1];
        made++;
        pos = slots[1];
    }
    if (copied < len) {
        buf_add(&out, s + byte[copied], byte[len] - byte[copied]);
    }
    double result = pyib_str_new(out.data ? out.data : "", out.len);
    free(out.data);
    free(slots);
    subject_close(&subj);
    *replaced = made;
    return result;
}

double pyib_re_sub(double pattern, double repl, double subject, int32_t count) {
    int32_t made = 0;
    return re_sub_inner(pattern, repl, subject, count, &made);
}

/* `re.subn` -- the same, and the count beside it. Returned as a two-element
 * tuple, which is what the emitter tags. */
double pyib_re_subn(double pattern, double repl, double subject, int32_t count) {
    int32_t made = 0;
    double text = re_sub_inner(pattern, repl, subject, count, &made);
    double out = pyib_list_new_reserved(2);
    pyib_list_append(out, text, PYIB_TAG_STRING);
    pyib_list_append(out, (double)made, PYIB_TAG_INT);
    return out;
}

/* `re.split`. Groups in the pattern are kept in the result, as CPython does,
 * and since 3.7 a pattern that can match empty splits on those too. */
double pyib_re_split(double pattern, double subject, int32_t maxsplit) {
    ReProg *prog = prog_at(pattern, "pattern");
    Subject subj;
    subject_open(&subj, subject);
    int32_t len = subj.n;
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));
    double out = pyib_list_new();
    int32_t pos = 0;
    int32_t copied = 0;
    int32_t made = 0;
    int must_advance = 0;
    while (pos <= len && (maxsplit <= 0 || made < maxsplit)) {
        if (!re_scan(prog, &subj, pos, &must_advance, slots, nslots)) {
            break;
        }
        pyib_list_append(out, subject_slice(&subj, copied, slots[0]), PYIB_TAG_STRING);
        for (int32_t g = 1; g <= prog->ngroups; g++) {
            if (slots[g * 2] < 0) {
                pyib_list_append(out, 0.0, PYIB_TAG_NONE);
            } else {
                pyib_list_append(out, subject_slice(&subj, slots[g * 2], slots[g * 2 + 1]),
                                 PYIB_TAG_STRING);
            }
        }
        copied = slots[1];
        made++;
        pos = slots[1];
    }
    pyib_list_append(out, subject_slice(&subj, copied, len), PYIB_TAG_STRING);
    free(slots);
    subject_close(&subj);
    return out;
}

double pyib_re_or_str_split(double receiver, int32_t receiver_tag,
                            double sep, int32_t sep_tag, bool has_sep,
                            int32_t limit, bool has_limit) {
    if (receiver_tag == PYIB_TAG_PATTERN) {
        if (!has_sep || sep_tag != PYIB_TAG_STRING) {
            re_fail("split", "expected a string");
        }
        return pyib_re_split(receiver, sep, has_limit ? limit : 0);
    }
    if (receiver_tag != PYIB_TAG_STRING) {
        fprintf(stderr, "pyib: AttributeError: string method requires a string receiver\n");
        exit(1);
    }
    if (!has_sep || sep_tag == PYIB_TAG_NONE) {
        return pyib_str_split_full(receiver, 0.0, false, has_limit ? limit : -1, false);
    }
    if (sep_tag != PYIB_TAG_STRING) {
        fprintf(stderr, "pyib: TypeError: separator must be str or None\n");
        exit(1);
    }
    if (pyib_str_length(sep) == 0) {
        fprintf(stderr, "pyib: ValueError: empty separator\n");
        exit(1);
    }
    return pyib_str_split_full(receiver, sep, true, has_limit ? limit : -1, false);
}

/* `re.escape`.
 *
 * CPython 3.7 narrowed this to the characters that are actually special --
 * before that it escaped everything non-alphanumeric, so `re.escape("1+1=2")`
 * used to have a backslash before the `=` and now does not. The set below is
 * `_special_chars_map` in `re/__init__.py`, copied rather than reasoned about,
 * because "which punctuation is special" is exactly the kind of rule that is
 * only in the source. */
double pyib_re_escape(double subject) {
    static const char special[] = "()[]{}?*+-|^$\\.&~# \t\n\r\v\f";
    const char *s = pyib_str_buffer(subject);
    int32_t len = pyib_str_length(subject);
    Buf out;
    memset(&out, 0, sizeof(Buf));
    for (int32_t i = 0; i < len; i++) {
        char c = s[i];
        if (c == '\0') {
            buf_add(&out, "\\x00", 4);
            continue;
        }
        if (strchr(special, c) != NULL) {
            buf_add(&out, "\\", 1);
        }
        buf_add(&out, &c, 1);
    }
    double result = pyib_str_new(out.data ? out.data : "", out.len);
    free(out.data);
    return result;
}
