# Who owns the pieces `str.split()` hands back.
#
# A region frees a container's row and buffers and never its elements, because
# an element is ordinarily owned by the site that made it: `xs.append(p)` puts
# an instance in a list and `p` is the site that will be freed. `split()` has no
# such site — the runtime allocates every piece inside the call — so the region
# has to free them with the list or nothing ever will. DESIGN.md#memory's second open
# leak, and `escape::deep_owned` is what decides when it may.
#
# Deciding it wrong is a use-after-free, not a leak, so every shape below is
# here to be *refused*: a piece that leaves the frame, a piece kept past the
# iteration that freed its list, a list something else may have put a foreign
# value into. The two at the end are the shapes that must still be accepted,
# because a rule that refuses everything also passes this file.
#
# The counts are large enough that released rows are handed out again many
# times over. That matters: an id released too early does not fault, it names a
# row someone else now owns — so a mistake here shows up as a *wrong answer* at
# these sizes and as nothing at all at three iterations.

ROUNDS = 20000

kept = []


def counts(xs):
    return len(xs)


# ---------------------------------------------------------------- refused

# A piece returned. The frame ends and the caller still holds it.
def returns_a_piece(text):
    parts = text.split(":")
    return parts[0]


# A piece put in a global list, which outlives every frame there is.
def stores_a_piece(text):
    global kept
    parts = text.split(":")
    kept.append(parts[1])
    return len(parts)


# A piece kept from the loop the list belongs to. The region frees the previous
# iteration's list at the top of the next one, so `held` would be reading a row
# the string table has since handed to someone else.
def carries_a_piece(rounds):
    held = ""
    total = 0
    for index in range(rounds):
        parts = (str(index) + ":" + str(index) + "x").split(":")
        total = total + len(held)
        held = parts[1]
    return total + len(held)


# Pieces collected out of a loop and handed back.
def collects_the_pieces(text):
    out = []
    for piece in text.split(","):
        out.append(piece)
    return out


# Something else put in the list, which the frame does not own and must not
# free.
def appends_to_it(text, extra):
    parts = text.split(":")
    parts.append(extra)
    return parts[2]


# Handed to a callee, which could do any of the above out of sight.
def hands_it_over(text):
    parts = text.split(":")
    return counts(parts)


# ---------------------------------------------------------------- accepted

# Every piece measured and dropped: the shape the leak was found in.
def reads_the_pieces(rounds):
    total = 0
    for index in range(rounds):
        parts = ("a" + str(index) + ":bb" + str(index) + ":ccc").split(":")
        total = total + len(parts[0]) + len(parts[1]) + len(parts[2])
    return total


# The same through iteration rather than subscripts, which is how most code
# spells it.
def iterates_the_pieces(rounds):
    total = 0
    for index in range(rounds):
        for piece in ("x" + str(index) + ",yy," + str(index)).split(","):
            total = total + len(piece)
    return total


print(returns_a_piece("alpha:beta"))
print(stores_a_piece("alpha:beta"), kept[0])
print(carries_a_piece(ROUNDS))
print(collects_the_pieces("a,bb,ccc"))
print(appends_to_it("x:y", "zzz"))
print(hands_it_over("p:q:r"))
print(reads_the_pieces(ROUNDS))
print(iterates_the_pieces(ROUNDS))

# `splitlines` and `rsplit` reach the same runtime shape, so they are in the
# same set and get the same proof.
print(len("one\ntwo\nthree".splitlines()))
print("a-b-c".rsplit("-")[0], "a-b-c".rsplit("-")[2])

# An empty piece is a real allocation too — `"a::b".split(":")` builds a
# zero-length string for the middle — and a piece that is the whole subject is
# still a fresh row rather than the subject's own.
print(len("a::b".split(":")[1]), len("nosep".split(":")[0]))
