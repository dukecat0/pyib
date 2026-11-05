/* Regular expressions: a Thompson NFA simulation, not a backtracker.
 *
 * Why the algorithm rather than the obvious one. A backtracking engine -- what
 * CPython's `re` is -- explores alternatives one at a time and can take
 * exponential time on a pattern that is perfectly ordinary to write:
 * `(a|a)*b` against forty `a`s does not finish. The Thompson construction runs
 * *every* alternative at once, one input byte at a time, so the cost is
 * O(len(pattern) x len(subject)) with no input that makes it worse. That is the
 * whole reason `re` is here as C rather than as a port of CPython's `sre`.
 *
 * The simulation is a Pike VM: the NFA is a small bytecode program, and a
 * "thread" is a program counter plus the capture slots recorded so far. All
 * live threads advance together over each byte, and a thread list never holds
 * the same pc twice -- which is what bounds the work.
 *
 * **The order threads are added is the language semantics.** Python is
 * leftmost-*first*: `a|ab` matches `a`, not the longer `ab`. A Thompson
 * simulation that took the longest match would be a different language. So
 * `addthread` walks a SPLIT's preferred branch before its alternate, threads
 * keep that priority in the list, and the first thread to reach MATCH wins and
 * kills every lower-priority thread behind it. That is the same rule a
 * backtracker gets from its search order, reached without the backtracking.
 *
 * What that costs is the two features backtracking has and this cannot:
 * backreferences (`\1`) and lookaround (`(?=...)`). Both need to re-run part of
 * the match against a captured span, which a single left-to-right pass has no
 * way to do. They are refused by name at `re.compile` rather than approximated
 * -- DESIGN.md#standard-library's rule, and the alternative would be a second engine.
 *
 * ASCII only, like the rest of pyib's strings.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---------------------------------------------------------------- flags */

#define RE_IGNORECASE 2
#define RE_MULTILINE 8
#define RE_DOTALL 16

/* ------------------------------------------------------------ the program */

enum {
    OP_CHAR,   /* one byte equal to `x` */
    OP_CLASS,  /* one byte whose bit is set in class `x` */
    OP_ANY,    /* one byte; `.` excludes \n unless DOTALL */
    OP_SPLIT,  /* try `x` first, then `y` -- priority is the semantics */
    OP_JMP,    /* to `x` */
    OP_SAVE,   /* record the position in capture slot `x` */
    OP_MATCH,
    OP_BOL,    /* ^ */
    OP_EOL,    /* $ */
    OP_BOS,    /* \A */
    OP_EOS,    /* \Z */
    OP_WORDB,  /* \b */
    OP_NWORDB  /* \B */
};

typedef struct {
    int32_t op;
    int32_t x;
    int32_t y;
} ReInst;

/* A compiled pattern. `PYIB_TAG_PATTERN`'s payload indexes the table of these,
 * which is why one has to outlive the call that built it. */
typedef struct {
    ReInst *prog;
    int32_t len;
    int32_t cap;
    /* One 256-bit bitmap per `[...]`, packed 32 bytes each. */
    uint8_t *classes;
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
    int32_t *slots; /* 2 * (ngroups + 1) offsets, -1 for a group that did not take part */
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
    N_NWORDB
} NodeKind;

typedef struct Node {
    NodeKind kind;
    int32_t ch;    /* N_CHAR */
    int32_t cls;   /* N_CLASS: index into the program's class table */
    int32_t group; /* N_GROUP: capture index, or -1 for `(?:...)` */
    int32_t min;   /* N_REP */
    int32_t max;   /* N_REP, -1 for unbounded */
    int32_t greedy;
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

typedef struct {
    const char *src;
    int32_t len;
    int32_t at;
    ReProg *prog;
    Arena arena;
    int32_t ngroups;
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

static int32_t class_new(ReProg *prog) {
    if (prog->nclasses == prog->class_cap) {
        prog->class_cap = prog->class_cap ? prog->class_cap * 2 : 8;
        prog->classes = re_grow(prog->classes, (size_t)prog->class_cap * 32);
    }
    uint8_t *bits = prog->classes + (size_t)prog->nclasses * 32;
    memset(bits, 0, 32);
    return prog->nclasses++;
}

static void class_add(uint8_t *bits, int32_t byte) {
    bits[(byte & 0xff) >> 3] |= (uint8_t)(1 << (byte & 7));
}

static void class_add_range(uint8_t *bits, int32_t low, int32_t high) {
    for (int32_t c = low; c <= high; c++) {
        class_add(bits, c);
    }
}

static int re_is_word(int32_t c) {
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') ||
           c == '_';
}

static int re_is_space(int32_t c) {
    return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' || c == '\v';
}

/* `\d`, `\w`, `\s` and their negations, as bits. Returns 0 when `esc` is not
 * one of them. */
static int class_add_escape(uint8_t *bits, char esc) {
    int32_t c;
    switch (esc) {
    case 'd':
        class_add_range(bits, '0', '9');
        return 1;
    case 'D':
        for (c = 0; c < 256; c++) {
            if (c < '0' || c > '9') {
                class_add(bits, c);
            }
        }
        return 1;
    case 'w':
        for (c = 0; c < 256; c++) {
            if (re_is_word(c)) {
                class_add(bits, c);
            }
        }
        return 1;
    case 'W':
        for (c = 0; c < 256; c++) {
            if (!re_is_word(c)) {
                class_add(bits, c);
            }
        }
        return 1;
    case 's':
        for (c = 0; c < 256; c++) {
            if (re_is_space(c)) {
                class_add(bits, c);
            }
        }
        return 1;
    case 'S':
        for (c = 0; c < 256; c++) {
            if (!re_is_space(c)) {
                class_add(bits, c);
            }
        }
        return 1;
    default:
        return 0;
    }
}

/* The byte an escape stands for, or -1 when it is not a single byte. */
static int32_t escape_byte(char esc) {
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
        return (unsigned char)esc;
    default:
        return -1;
    }
}

/* ------------------------------------------------------------- the parser */

static Node *parse_alt(Parser *p);

static int at_end(Parser *p) { return p->at >= p->len; }
static char peek(Parser *p) { return p->at < p->len ? p->src[p->at] : '\0'; }
static char take(Parser *p) { return p->src[p->at++]; }

/* `[...]`, into a fresh class. Ranges, negation, escapes, and the two places a
 * `]` or a `-` is an ordinary character rather than syntax. */
static Node *parse_class(Parser *p) {
    int32_t index = class_new(p->prog);
    uint8_t *bits = p->prog->classes + (size_t)index * 32;
    int negate = 0;
    if (peek(p) == '^') {
        p->at++;
        negate = 1;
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
            char esc = take(p);
            if (class_add_escape(bits, esc)) {
                continue;
            }
            low = escape_byte(esc);
            if (low < 0) {
                if (esc >= '1' && esc <= '9') {
                    re_fail("a backreference is not supported", "the NFA runs one pass");
                }
                re_fail("unsupported escape in a character class", NULL);
            }
        } else {
            low = (unsigned char)take(p);
        }
        /* `a-z`, but a `-` at the end of the set is a literal. */
        if (peek(p) == '-' && p->at + 1 < p->len && p->src[p->at + 1] != ']') {
            p->at++;
            int32_t high;
            if (peek(p) == '\\') {
                p->at++;
                char esc = take(p);
                high = escape_byte(esc);
                if (high < 0) {
                    re_fail("unsupported escape in a character range", NULL);
                }
            } else {
                high = (unsigned char)take(p);
            }
            if (high < low) {
                re_fail("bad character range", NULL);
            }
            class_add_range(bits, low, high);
        } else {
            class_add(bits, low);
        }
    }
    if (at_end(p)) {
        re_fail("unterminated character set", NULL);
    }
    p->at++; /* the ] */

    if (p->prog->flags & RE_IGNORECASE) {
        for (int32_t c = 'a'; c <= 'z'; c++) {
            int lower = (bits[c >> 3] >> (c & 7)) & 1;
            int32_t upper = c - 'a' + 'A';
            int up = (bits[upper >> 3] >> (upper & 7)) & 1;
            if (lower || up) {
                class_add(bits, c);
                class_add(bits, upper);
            }
        }
    }
    if (negate) {
        for (int32_t i = 0; i < 32; i++) {
            bits[i] = (uint8_t)~bits[i];
        }
    }
    Node *n = node_new(p, N_CLASS);
    n->cls = index;
    return n;
}

/* A single-byte class holding `ch` and its other case, for IGNORECASE. */
static Node *char_node(Parser *p, int32_t ch) {
    if ((p->prog->flags & RE_IGNORECASE) &&
        ((ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z'))) {
        int32_t index = class_new(p->prog);
        uint8_t *bits = p->prog->classes + (size_t)index * 32;
        int32_t lower = (ch >= 'A' && ch <= 'Z') ? ch - 'A' + 'a' : ch;
        class_add(bits, lower);
        class_add(bits, lower - 'a' + 'A');
        Node *n = node_new(p, N_CLASS);
        n->cls = index;
        return n;
    }
    Node *n = node_new(p, N_CHAR);
    n->ch = ch;
    return n;
}

static Node *parse_atom(Parser *p) {
    char c = peek(p);
    if (c == '(') {
        p->at++;
        int32_t group = -1;
        if (peek(p) == '?') {
            p->at++;
            char kind = peek(p);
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
                int32_t name_len = p->at - start;
                p->at++; /* the > */
                group = ++p->ngroups;
                char *name = re_alloc((size_t)name_len + 1);
                memcpy(name, p->src + start, (size_t)name_len);
                name[name_len] = '\0';
                p->prog->names =
                    re_grow(p->prog->names, (size_t)(p->prog->nnames + 1) * sizeof(char *));
                p->prog->name_group =
                    re_grow(p->prog->name_group, (size_t)(p->prog->nnames + 1) * sizeof(int32_t));
                p->prog->names[p->prog->nnames] = name;
                p->prog->name_group[p->prog->nnames] = group;
                p->prog->nnames++;
            } else if (kind == '=' || kind == '!') {
                re_fail("lookahead is not supported",
                        "it needs to re-run the match, which one pass cannot");
            } else if (kind == '<') {
                re_fail("lookbehind is not supported",
                        "it needs to re-run the match, which one pass cannot");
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
            group = ++p->ngroups;
        }
        Node *body = parse_alt(p);
        if (peek(p) != ')') {
            re_fail("unbalanced parenthesis", NULL);
        }
        p->at++;
        Node *n = node_new(p, N_GROUP);
        n->group = group;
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
        char esc = take(p);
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
        if (esc == 'Z') {
            return node_new(p, N_EOS);
        }
        int32_t index = class_new(p->prog);
        uint8_t *bits = p->prog->classes + (size_t)index * 32;
        if (class_add_escape(bits, esc)) {
            Node *n = node_new(p, N_CLASS);
            n->cls = index;
            return n;
        }
        p->prog->nclasses--; /* the class was not needed */
        int32_t byte = escape_byte(esc);
        if (byte < 0) {
            re_fail("unsupported escape", NULL);
        }
        return char_node(p, byte);
    }
    p->at++;
    return char_node(p, (unsigned char)c);
}

/* `*`, `+`, `?` and `{m,n}`, greedy or, with a trailing `?`, lazy. */
static Node *parse_repeat(Parser *p) {
    Node *atom = parse_atom(p);
    for (;;) {
        char c = peek(p);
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
                low = low * 10 + (take(p) - '0');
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
                        high = high * 10 + (take(p) - '0');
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
    }
}

/* ------------------------------------------------------------- the Pike VM */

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

/* Whether the byte before and the byte at `at` straddle a word boundary. */
static int at_word_boundary(const char *s, int32_t len, int32_t at) {
    int before = at > 0 && re_is_word((unsigned char)s[at - 1]);
    int after = at < len && re_is_word((unsigned char)s[at]);
    return before != after;
}

/* Add `pc` and everything reachable from it without consuming a byte.
 *
 * Recursive through SPLIT/JMP/SAVE and the assertions, in *priority* order: the
 * preferred branch of a SPLIT goes in first, so the list stays ordered by the
 * same preference a backtracker would explore, and the first MATCH found is
 * Python's answer. `seen` keeps a pc from being added twice in one step, which
 * is what makes the whole simulation linear. */
static void addthread(ThreadList *list, ReProg *prog, int32_t pc, Caps *caps,
                      const char *s, int32_t len, int32_t at, int32_t gen) {
    if (list->seen[pc] == gen) {
        return;
    }
    list->seen[pc] = gen;
    ReInst *inst = &prog->prog[pc];
    switch (inst->op) {
    case OP_JMP:
        addthread(list, prog, inst->x, caps, s, len, at, gen);
        return;
    case OP_SPLIT:
        addthread(list, prog, inst->x, caps, s, len, at, gen);
        addthread(list, prog, inst->y, caps, s, len, at, gen);
        return;
    case OP_SAVE: {
        Caps *next = caps_write(caps_hold(caps), inst->x, at);
        addthread(list, prog, pc + 1, next, s, len, at, gen);
        caps_drop(next);
        return;
    }
    case OP_BOL:
        if (at == 0 || ((prog->flags & RE_MULTILINE) && s[at - 1] == '\n')) {
            addthread(list, prog, pc + 1, caps, s, len, at, gen);
        }
        return;
    case OP_EOL:
        if (at == len || ((prog->flags & RE_MULTILINE) && s[at] == '\n') ||
            (at == len - 1 && s[at] == '\n')) {
            addthread(list, prog, pc + 1, caps, s, len, at, gen);
        }
        return;
    case OP_BOS:
        if (at == 0) {
            addthread(list, prog, pc + 1, caps, s, len, at, gen);
        }
        return;
    case OP_EOS:
        if (at == len || (at == len - 1 && s[at] == '\n')) {
            addthread(list, prog, pc + 1, caps, s, len, at, gen);
        }
        return;
    case OP_WORDB:
        if (at_word_boundary(s, len, at)) {
            addthread(list, prog, pc + 1, caps, s, len, at, gen);
        }
        return;
    case OP_NWORDB:
        if (!at_word_boundary(s, len, at)) {
            addthread(list, prog, pc + 1, caps, s, len, at, gen);
        }
        return;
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

/* Run the program over `s` starting at `from`.
 *
 * `anchored` pins the match to `from` (`re.match`); otherwise the start is
 * searched for, which the VM does by seeding a fresh thread at every position
 * until one matches. `out` receives the capture slots on success.
 *
 * The seeding is what a real `.*?` prefix would do and is written out instead,
 * so that the *first* position that can match wins -- leftmost, then, among
 * matches at that position, first by priority. Once any thread has matched, no
 * new start is seeded, which is what keeps a later start from winning. */
static int re_run(ReProg *prog, const char *s, int32_t len, int32_t from, int anchored,
                  int fullmatch, int32_t *out, int32_t nslots) {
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
            addthread(&current, prog, 0, seed, s, len, at, gen);
            caps_drop(seed);
        }
        if (current.n == 0 && matched) {
            break;
        }
        gen++;
        int32_t byte = at < len ? (unsigned char)s[at] : -1;
        for (int32_t i = 0; i < current.n; i++) {
            Thread *t = &current.threads[i];
            ReInst *inst = &prog->prog[t->pc];
            int advance = 0;
            switch (inst->op) {
            case OP_CHAR:
                advance = byte >= 0 && byte == inst->x;
                break;
            case OP_ANY:
                advance = byte >= 0 && ((prog->flags & RE_DOTALL) || byte != '\n');
                break;
            case OP_CLASS: {
                const uint8_t *bits = prog->classes + (size_t)inst->x * 32;
                advance = byte >= 0 && ((bits[byte >> 3] >> (byte & 7)) & 1);
                break;
            }
            case OP_MATCH:
                if (!fullmatch || at == len) {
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
                addthread(&next, prog, t->pc + 1, t->caps, s, len, at + 1, gen);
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

    Parser p;
    memset(&p, 0, sizeof(Parser));
    p.src = pyib_str_buffer(pattern_id);
    p.len = pyib_str_length(pattern_id);
    p.prog = prog;

    Node *root = parse_alt(&p);
    if (p.at != p.len) {
        re_fail("unbalanced parenthesis", NULL);
    }
    prog->ngroups = p.ngroups;
    compile_node(prog, root);
    emit(prog, OP_MATCH, 0, 0);
    arena_free(&p.arena);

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
    const char *s = pyib_str_buffer(subject);
    int32_t len = pyib_str_length(subject);
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));
    int found = re_run(prog, s, len, from, anchored, fullmatch, slots, nslots);
    double out = -1.0;
    if (found) {
        out = match_new(prog, pattern, subject, slots);
    }
    free(slots);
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
    return pyib_str_new(pyib_str_buffer(m->subject) + start, end - start);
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
            double text = pyib_str_new(pyib_str_buffer(m->subject) + start, end - start);
            pyib_list_append(out, text, PYIB_TAG_STRING);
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

/* Where the next scan starts after a match ending at `end` and starting at
 * `start`.
 *
 * An empty match has to advance by one or the loop never moves. Advancing only
 * for an empty one is what gives `re.findall("a*", "abc")` its four answers --
 * `["a", "", "", ""]` -- rather than one or infinitely many. */
static int32_t scan_next(int32_t start, int32_t end) {
    return end == start ? end + 1 : end;
}

/* `re.findall`. With no groups the whole match, with one that group, with more
 * a tuple of them -- CPython's rule, and the reason this cannot just return
 * spans. */
double pyib_re_findall(double pattern, double subject) {
    ReProg *prog = prog_at(pattern, "pattern");
    const char *s = pyib_str_buffer(subject);
    int32_t len = pyib_str_length(subject);
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));
    double out = pyib_list_new();
    int32_t pos = 0;
    while (pos <= len) {
        if (!re_run(prog, s, len, pos, 0, 0, slots, nslots)) {
            break;
        }
        if (prog->ngroups == 0) {
            double text = pyib_str_new(s + slots[0], slots[1] - slots[0]);
            pyib_list_append(out, text, PYIB_TAG_STRING);
        } else if (prog->ngroups == 1) {
            if (slots[2] < 0) {
                pyib_list_append(out, pyib_str_new("", 0), PYIB_TAG_STRING);
            } else {
                double text = pyib_str_new(s + slots[2], slots[3] - slots[2]);
                pyib_list_append(out, text, PYIB_TAG_STRING);
            }
        } else {
            double row = pyib_list_new_reserved(prog->ngroups);
            for (int32_t g = 1; g <= prog->ngroups; g++) {
                if (slots[g * 2] < 0) {
                    pyib_list_append(row, pyib_str_new("", 0), PYIB_TAG_STRING);
                } else {
                    double text =
                        pyib_str_new(s + slots[g * 2], slots[g * 2 + 1] - slots[g * 2]);
                    pyib_list_append(row, text, PYIB_TAG_STRING);
                }
            }
            pyib_list_append(out, row, PYIB_TAG_TUPLE);
        }
        pos = scan_next(slots[0], slots[1]);
    }
    free(slots);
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
                            const char *s, const int32_t *slots) {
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
            int32_t byte = escape_byte(c);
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
            buf_add(out, s + start, end - start);
        }
    }
}

/* `re.sub` and `re.subn` share this; `count` of 0 means every occurrence, and
 * `*replaced` receives how many were made. */
static double re_sub_inner(double pattern, double repl_id, double subject, int32_t count,
                           int32_t *replaced) {
    ReProg *prog = prog_at(pattern, "pattern");
    const char *s = pyib_str_buffer(subject);
    int32_t len = pyib_str_length(subject);
    const char *repl = pyib_str_buffer(repl_id);
    int32_t repl_len = pyib_str_length(repl_id);
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));

    Buf out;
    memset(&out, 0, sizeof(Buf));
    int32_t pos = 0;
    int32_t copied = 0;
    int32_t made = 0;
    while (pos <= len && (count <= 0 || made < count)) {
        if (!re_run(prog, s, len, pos, 0, 0, slots, nslots)) {
            break;
        }
        buf_add(&out, s + copied, slots[0] - copied);
        expand_template(&out, prog, repl, repl_len, s, slots);
        copied = slots[1];
        made++;
        int32_t next = scan_next(slots[0], slots[1]);
        /* The byte an empty match stepped over still belongs in the output. */
        if (next > slots[1] && slots[1] < len) {
            buf_add(&out, s + slots[1], next - slots[1]);
            copied = next;
        }
        pos = next;
    }
    if (copied < len) {
        buf_add(&out, s + copied, len - copied);
    }
    double result = pyib_str_new(out.data ? out.data : "", out.len);
    free(out.data);
    free(slots);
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
    const char *s = pyib_str_buffer(subject);
    int32_t len = pyib_str_length(subject);
    int32_t nslots = 2 * (prog->ngroups + 1);
    int32_t *slots = re_alloc((size_t)nslots * sizeof(int32_t));
    double out = pyib_list_new();
    int32_t pos = 0;
    int32_t copied = 0;
    int32_t made = 0;
    while (pos <= len && (maxsplit <= 0 || made < maxsplit)) {
        if (!re_run(prog, s, len, pos, 0, 0, slots, nslots)) {
            break;
        }
        pyib_list_append(out, pyib_str_new(s + copied, slots[0] - copied), PYIB_TAG_STRING);
        for (int32_t g = 1; g <= prog->ngroups; g++) {
            if (slots[g * 2] < 0) {
                pyib_list_append(out, 0.0, PYIB_TAG_NONE);
            } else {
                pyib_list_append(
                    out, pyib_str_new(s + slots[g * 2], slots[g * 2 + 1] - slots[g * 2]),
                    PYIB_TAG_STRING);
            }
        }
        copied = slots[1];
        made++;
        pos = scan_next(slots[0], slots[1]);
    }
    pyib_list_append(out, pyib_str_new(s + copied, len - copied), PYIB_TAG_STRING);
    free(slots);
    return out;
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
