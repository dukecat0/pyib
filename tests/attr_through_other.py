# An attribute written through a receiver that is not `self`.
#
# Instance attributes get a fixed slot per name, laid out at compile time from
# the `STORE_ATTR`s the program contains. Which class a store belongs to used to
# be read off the *enclosing method*: a store anywhere in `Board.useful` was
# `Board`'s, whoever it was actually storing through. So `other.tally = 0`
# inside a method of a different class gave the slot to the wrong class, and the
# right one never got one at all — the store landed in the slot-miss arm, which
# exits silently.
#
# Codon's `go` is where this was found: `Board.useful` sets `temp_ledges` on a
# `Square`, and the program died with no output and exit 1. Everything below is
# the same shape at a size a person can read.


class Cell:
    def __init__(self, label):
        self.label = label
        self.count = 0

    def show(self):
        # `mark` and `tally` are never assigned in this class, only through a
        # `Cell` held by someone else — so they exist only if the store that
        # made them was attributed here.
        return (self.label, self.count, self.mark, self.tally)


class Grid:
    def __init__(self):
        self.cells = [Cell("a"), Cell("b")]
        self.count = 99

    def stamp(self):
        for cell in self.cells:
            # Through a receiver that is not this method's `self`.
            cell.mark = cell.label * 2
            cell.tally = 0

    def bump(self):
        for cell in self.cells:
            # The augmented form: `LOAD_FAST cell; COPY; LOAD_ATTR; ...; SWAP;
            # STORE_ATTR`, where the receiver is three instructions back.
            cell.tally += 1
            cell.count += 10
        # And this method's own `self`, which still belongs to `Grid`.
        self.count += 1


grid = Grid()
grid.stamp()
grid.bump()
grid.bump()
for cell in grid.cells:
    print(cell.show())
print(grid.count)

# The same store from module level, where there is no enclosing method at all.
loose = Cell("c")
loose.mark = "!"
loose.tally = 7
print(loose.show())
