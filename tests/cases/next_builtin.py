# next(it) and next(it, default) on generators

def gen(n):
    i = 0
    while i < n:
        yield i
        i = i + 1

# next exhausts and raises
it = gen(2)
print(next(it), next(it))
try:
    next(it)
    print("no raise")
except StopIteration:
    print("caught")

# next with default
it2 = gen(1)
print(next(it2, 99), next(it2, 99))

# next in a loop
it3 = gen(3)
out = []
while True:
    try:
        out.append(next(it3))
    except StopIteration:
        break
print(out)
