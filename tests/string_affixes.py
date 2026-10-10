# Exact removal of one affix, including misses, overlaps and empty strings.
subjects = ["", "a", "aaa", "ababa", "prefix-body-suffix", "台北🙂台北", "écoleé", "a\0b\0a"]
affixes = ["", "a", "aa", "aba", "prefix-", "-suffix", "台北", "🙂", "é", "a\0", "\0a", "longer-than-the-subject"]
for subject in subjects:
    for affix in affixes:
        print(repr(subject.removeprefix(affix)), repr(subject.removesuffix(affix)))

# The result remains a string through chained calls and function boundaries.
def clean(subject, prefix, suffix):
    return subject.removeprefix(prefix).removesuffix(suffix).upper()

print(clean("pre-value-end", "pre-", "-end"))
print(clean("台北🙂台北", "台北", "台北"))
print("Arthur: three".removeprefix("Arthur: "))
print("aaa".removeprefix("a"), "aaa".removesuffix("a"))

# A user method with the same name still dispatches to the correct receiver.
class Custom:
    def removeprefix(self, affix):
        return "custom prefix " + affix

    def removesuffix(self, affix):
        return "custom suffix " + affix

def remove_prefix(value, affix):
    return value.removeprefix(affix)

def remove_suffix(value, affix):
    return value.removesuffix(affix)

print(remove_prefix("pre-body", "pre-"))
print(remove_prefix(Custom(), "pre-"))
print(remove_suffix("body-end", "-end"))
print(remove_suffix(Custom(), "-end"))

# A receiver whose type is unsettled must not index a string table blindly.
for value in ["abc", 42, None, True, []]:
    try:
        print(repr(value.removeprefix("a")))
    except AttributeError:
        print("prefix attribute error")
    try:
        print(repr(value.removesuffix("a")))
    except AttributeError:
        print("suffix attribute error")

# Runtime-built strings, including unchanged copies that outlive their inputs.
retained = []
for i in range(80):
    source = "item-" + str(i)
    retained.append(source.removeprefix("missing"))
    retained.append(source.removesuffix(""))
print(retained[0], retained[1], retained[-2], retained[-1])

# Invalid affixes must raise before their payload can be read as a string id.
for invalid in [None, 42, True, [], ("a",)]:
    try:
        "abc".removeprefix(invalid)
    except TypeError:
        print("prefix type error")
    try:
        "abc".removesuffix(invalid)
    except TypeError:
        print("suffix type error")
