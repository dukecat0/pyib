"""`key=` given a bound method -- `max(d, key=d.get)`, `key=self.score` --
in max, min, sorted and list.sort."""
scores = {"a": 3, "b": 7, "c": 5}
print(max(scores, key=scores.get), min(scores, key=scores.get), sorted(scores, key=scores.get))


class Ranker:
    def __init__(self, weights):
        self.weights = weights

    def score(self, item):
        return self.weights.get(item, 0)

    def best(self, items):
        return sorted(items, key=self.score, reverse=True)


r = Ranker({"x": 2, "y": 9})
print(r.best(["x", "y", "z"]))
names = ["b", "a"]
names.sort(key=scores.get)
print(names)
