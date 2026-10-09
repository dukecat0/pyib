# Dictionary updates must retain Python evaluation order even when a call
# deletes an entry (and shifts every later entry) between the read and store.
def bump(d, key, amount):
    d[key] = d[key] + amount
    return d[key]


def mutate(d):
    d.pop("first")
    d["extra"] = 100
    return 2


def update_after_mutation(d):
    d["target"] = d["target"] + mutate(d)
    print(d["target"], d["extra"], len(d))


def rebound(d, other, key, other_key):
    old = d[key]
    d = other
    key = other_key
    d[key] = old + 5
    print(d[key])


def missing(d, key):
    try:
        d[key] = d[key] + 1
    except KeyError:
        print("missing", len(d))


def main():
    counts = {"a": 0, "b": 10}
    for index in range(200):
        key = "a"
        counts[key] = counts[key] + 1
        key = "b"
        counts[key] = counts[key] + 2
    print(counts["a"], counts["b"])
    print(bump(counts, "a", 0.5))
    text = {"key": "start"}
    print(bump(text, "key", " end"))
    numbers = {1: 10, 2: 20}
    print(bump(numbers, True, 3), numbers[1])
    print(bump(numbers, 2.0, 4), numbers[2])
    update_after_mutation({"first": 1, "target": 10, "last": 20})
    rebound({"a": 3}, {"b": 10}, "a", "b")
    missing(counts, "absent")


main()
