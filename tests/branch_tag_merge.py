def print_add_either(flag):
    if flag:
        s = "ab"
    else:
        s = 5
    print(s + s)


def print_size_either(flag):
    if flag:
        x = "abcd"
    else:
        x = [1, 2, 3]
    print(len(x))


def add_either(flag):
    if flag:
        s = "ab"
    else:
        s = 5
    return s + s


def size_either(flag):
    if flag:
        x = "abcd"
    else:
        x = [1, 2, 3]
    return len(x)


def fallthrough(flag):
    v = 7
    if flag:
        v = "seven"
    return v


def compare_either(flag):
    if flag:
        v = "5"
    else:
        v = 5
    return v == "5"


def across_a_loop(n):
    # The back edge carries a string into an iteration whose predecessor left a
    # list behind, and vice versa.
    out = []
    v = "zero"
    for i in range(n):
        out.append(len(v))
        if i == 0:
            v = [1, 2, 3]
        else:
            v = "text"
    return out


def after_a_handler(flag):
    v = "safe"
    try:
        if flag:
            raise ValueError
        v = 12
    except ValueError:
        v = "caught"
    return v


def stable_tag_survives_control_flow(flag):
    # `cfg` is a dict in every state, so the emitter may keep dispatching on
    # that tag after the loop and the branch. Method dispatch is resolved at
    # compile time, so losing the tag here is a compile error, not a slowdown.
    cfg = {"a": 1, "b": 2}
    for _ in range(2):
        pass
    if flag:
        pass
    return cfg.get("a", 0) + len(cfg)


def unstable_tag_is_not_restored(flag):
    # The mirror image: `box` is a dict on one path and a list on the other,
    # so no tag may be assumed after the merge.
    box = {"k": 1}
    n = len(box)
    if flag:
        box = [1, 2, 3]
    return n + len(box)


print_add_either(True)
print_add_either(False)
print_size_either(True)
print_size_either(False)
print(add_either(True), add_either(False))
print(size_either(True), size_either(False))
print(fallthrough(True), fallthrough(False))
print(compare_either(True), compare_either(False))
print(across_a_loop(3))
print(after_a_handler(True), after_a_handler(False))
print(stable_tag_survives_control_flow(True), stable_tag_survives_control_flow(False))
print(unstable_tag_is_not_restored(True), unstable_tag_is_not_restored(False))
