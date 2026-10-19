# Reclaiming the value a local held when the local is reassigned.
#
# DESIGN.md#memory's interprocedural case. `p = p.shifted(...)` in a loop allocates in
# the callee, returns it, and rebinds -- so the instance the previous iteration
# held dies at the store. No region can take it: the loop's rollback happens
# before the store and `p` is live across the header anyway, and the frame's
# rollback is however many iterations too late.
#
# What makes freeing it sound is that the slot was the value's only name, and
# everything below exists to attack that claim. Each function makes a *second*
# name for the instance by a different route -- another local, a list, a global,
# the return value -- and then reads through it after the rebind. If the
# analysis lets any of these through, the read comes back wrong or traps.
#
# A wrong answer rather than a crash is the likely symptom: releasing an
# instance empties its attribute row, so a premature free reads back as unset
# rather than as a dangling pointer. That is deliberate -- see stage 3.

held = []
seen = []


class Cell:
    def __init__(self, n):
        self.n = n

    def next(self):
        # A fresh instance, returned and nothing else. This is the shape the
        # whole optimisation turns on: the callee built it, so the caller may
        # own it.
        return Cell(self.n + 1)

    def value(self):
        # Reads and keeps nothing, so a receiver stays the caller's.
        return self.n

    def self_again(self):
        # Returns the receiver rather than an allocation. The caller must *not*
        # treat this as a fresh value -- freeing it on the next rebind would
        # free something the caller already had a name for.
        return self

    def keep(self):
        # Puts the receiver in a global, which is what disqualifies a method
        # from being called safe on its receiver at all.
        held.append(self)


def chained(n):
    # The reclaimable shape, and the only one here that should give memory
    # back. Nothing but the slot ever names an instance.
    c = Cell(0)
    for i in range(n):
        c = c.next()
    return c.value()


def aliased_in_a_local(n):
    # `keeper` names the same instance the slot does, so the rebind must not
    # free it. Read afterwards, which is what turns a wrong verdict into a
    # wrong number.
    c = Cell(0)
    keeper = c
    for i in range(n):
        c = c.next()
    return c.value() + keeper.value()


def aliased_in_a_list(n):
    # Every instance is appended before being replaced, so the list holds them
    # all and the rebind must free none.
    c = Cell(0)
    kept = []
    for i in range(n):
        kept.append(c)
        c = c.next()
    total = c.value()
    for cell in kept:
        total = total + cell.value()
    return total


def aliased_in_a_global(n):
    # Same, through a global rather than a local list.
    c = Cell(0)
    for i in range(n):
        c.keep()
        c = c.next()
    return c.value()


def returned_after_the_loop(n):
    # The last instance leaves the frame, so the frame's exit must not release
    # the slot either -- the caller is about to read it.
    c = Cell(0)
    for i in range(n):
        c = c.next()
    return c


def rebound_to_itself(n):
    # `self_again` hands back the receiver, so the value stored is the value
    # already in the slot. Freeing the "previous" one would free the new one.
    c = Cell(0)
    for i in range(n):
        c = c.self_again()
    return c.value()


def two_locals_one_chain(n):
    # Two slots alive at once, each rebound from the other. Neither may be
    # freed on the other's store.
    a = Cell(0)
    b = Cell(100)
    for i in range(n):
        a = b.next()
        b = a.next()
    return a.value() + b.value()


def not_in_a_loop():
    # Rebound twice outside any loop: the first instance dies at the second
    # store, the second dies with the frame.
    c = Cell(5)
    c = c.next()
    c = c.next()
    return c.value()


print(chained(6))
print(aliased_in_a_local(6))
print(aliased_in_a_list(6))
print(aliased_in_a_global(6))
print(returned_after_the_loop(6).value())
print(rebound_to_itself(6))
print(two_locals_one_chain(6))
print(not_in_a_loop())

print(len(held))
for cell in held:
    seen.append(cell.value())
print(seen)
