# An operator can delete a dictionary entry between its lookup and assignment.
class MovingValue:
    def __init__(self, d):
        self.d = d

    def __add__(self, amount):
        self.d.pop("first")
        return 40 + amount


def update(d):
    key = "target"
    d[key] = d[key] + 2
    print(d[key], d["last"], len(d))


d = {"first": 1, "target": 0, "last": 10}
d["target"] = MovingValue(d)
update(d)
