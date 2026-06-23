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
