# Two classes defining one method name with different signatures.
#
# A method call on a receiver the compiler cannot name dispatches on the
# receiver's class at runtime, with one arm per class defining the name. Every
# such class used to get an arm at every call site, so a program where two
# classes disagree about a name's *arity* could not be compiled at all: the arm
# for the class the call did not mean failed to bind its arguments, and that is
# a compile error rather than a branch that is never taken.
#
# Codon's `go` is the program: `EmptySet.add(self, pos)` and
# `ZobristHash.add(self)`, plus a `set` with an `add` of its own behind an
# attribute. `self.zobrist.add()` refused with "'EmptySet.add' is missing a
# value for parameter 'pos'" — about a class that call could never have named.
#
# Only the classes whose implementation can bind the call keep an arm now. A
# call no class can bind is still a compile error, because then there is
# nothing it could have meant.


class Counter:
    def __init__(self):
        self.total = 0

    # No argument.
    def add(self):
        self.total += 1
        return self.total


class Basket:
    def __init__(self):
        self.items = []
        self.seen = set()

    # One argument, same name.
    def add(self, item):
        self.items.append(item)
        # And the *set*'s `add`, which shares the name and the arity with
        # `Basket.add` itself — decided by the receiver's runtime tag.
        self.seen.add(item)
        return len(self.items)

    # A default makes one implementation take either arity.
    def take(self, count=1):
        return self.items[:count]


class Stack:
    def take(self, count):
        return count * 2


class Holder:
    def __init__(self):
        self.counter = Counter()
        self.basket = Basket()
        self.stack = Stack()

    def run(self):
        print(self.counter.add(), self.counter.add())
        print(self.basket.add("a"), self.basket.add("b"), self.basket.add("a"))
        print(sorted(self.basket.seen))
        # `take` with one argument: both classes can bind it.
        print(self.basket.take(2), self.stack.take(3))
        # `take` with none: only `Basket.take` can, through its default.
        print(self.basket.take())


Holder().run()

# Keyword arguments pick the arm the same way: only a class whose parameter is
# named `count` can bind this call.
print(Basket().take(count=0))
