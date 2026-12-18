# Basic dict operations at module level: int and str keys, assignment, and
# growth across the first resizes.

scores = {1: 10, 2: 20}
print(scores[1])
print(scores[2])
scores[2] = 99
scores[3] = scores[1] + scores[2]
print(scores[2])
print(scores[3])
print(len(scores))
print(scores)

names = {"a": 4, "b": 5}
print(names["a"])
names["b"] = 8
print(names["b"])

# Growth: 25 int keys inserted one at a time.
grown = {}
for n in range(25):
    grown[n] = n + 1
print(len(grown))
print(grown[0])
print(grown[7])
print(grown[8])
print(grown[24])
