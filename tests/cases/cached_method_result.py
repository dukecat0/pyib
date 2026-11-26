# A method that hands back a value it keeps -- here a tuple from a cache --
# called from another method's loop.
#
# The escape analysis counted any method call whose result tag was a tuple,
# list or str as the caller's own allocation, which is right for `s.upper()`
# but not for a user method: the caller's loop region freed the cached tuple
# at the end of the iteration, and the next lookup read a recycled row (a
# segfault, or another value in its place). This is the shape of a BPE
# tokenizer's cache.


class Cache:
    def __init__(self):
        self.entries = {}

    def get(self, key):
        if key in self.entries:
            return self.entries[key]
        value = tuple(key)
        self.entries[key] = value
        return value

    def lengths(self, keys):
        out = []
        for key in keys:
            parts = self.get(key)
            out.append(len(parts))
            junk = [key, key]
        return out

    def flatten(self, keys):
        out = []
        for key in keys:
            out.extend([part for part in self.get(key)])
        return out


c = Cache()
print(c.lengths(["ab", "ab", "xyz", "ab"]))
print(c.flatten(["ab", "q", "ab", "q"]))
print(c.entries)
