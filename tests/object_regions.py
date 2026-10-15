# Instances that a region may reclaim, and instances it may not.
#
# DESIGN.md#memory stage 3 finished here: an instance's attribute storage is a row in
# the runtime's slots table, so a frame that built one and let nothing out may
# free it. Everything below exists to pin down the "let nothing out" half, which
# for an instance is a harder question than for a list -- calling a method is
# the ordinary thing to do with one, and a method the program wrote can put
# `self` anywhere it likes.
#
# A reclamation bug here does not crash. `pyib_slots_release` empties the row
# rather than leaving it dangling, so an instance freed too early reads back as
# unset attributes and the wrong answer prints -- which is what this file is for.

registry = []
names = []


class Point:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def total(self):
        # Reads `self` and keeps nothing, so a caller's `Point` stays the
        # caller's to free.
        return self.x + self.y

    def scaled(self, k):
        # Builds a second instance and hands it back. The new one escapes by
        # being returned; the receiver still does not.
        return Point(self.x * k, self.y * k)


class Node:
    def __init__(self, n):
        self.n = n

    def register(self):
        # The case that makes the whole-program question necessary: `self` goes
        # into a global, and nothing at the call site says so. A region that
        # freed this instance would leave `registry` full of empty rows.
        registry.append(self)

    def label(self):
        return self.n


class Tagged:
    def __init__(self, i):
        # An attribute that is a fresh string. It is stored into an instance, so
        # it lives exactly as long as the instance does -- which means a frame
        # that frees the instance may free the string with it, and a frame that
        # may not free the instance must not free the string either.
        self.name = f"t{i}"

    def size(self):
        return len(self.name)

    def keep(self):
        names.append(self.name)


def frame_local(i):
    p = Point(i, i + 1)
    return p.total()


def frame_local_with_a_string(i):
    t = Tagged(i)
    return t.size()


def returned(i):
    # Escapes by being returned, so the frame that built it must not free it.
    return Point(i, i)


def escapes_through_a_method(i):
    node = Node(i)
    node.register()
    return node.label()


def string_escapes_through_a_method(i):
    t = Tagged(i)
    t.keep()
    return t.size()


def built_from_a_method(i):
    p = Point(i, 1)
    doubled = p.scaled(2)
    return doubled.total()


def stored_in_a_local_across_the_loop(n):
    # The instance version of `across_a_loop` in branch_tag_merge.py: what one
    # iteration stores is what the next one reads, and both the store and the
    # load sit inside the body, so nothing checking the body's boundary sees the
    # value cross the back edge.
    out = []
    held = Point(0, 0)
    for i in range(n):
        out.append(held.total())
        held = Point(i + 1, i + 1)
    return out


def a_list_of_instances(n):
    # The instances escape into a list; the list escapes by being returned.
    points = []
    for i in range(n):
        points.append(Point(i, i))
    return [p.total() for p in points]


total = 0
for i in range(4):
    total = total + frame_local(i)
    total = total + frame_local_with_a_string(i)
    total = total + escapes_through_a_method(i)
    total = total + string_escapes_through_a_method(i)
    total = total + built_from_a_method(i)
print(total)

kept = returned(7)
print(kept.total())
print(kept.x, kept.y)

print(len(registry))
for node in registry:
    print(node.label())
print(names)

print(stored_in_a_local_across_the_loop(4))
print(a_list_of_instances(4))
