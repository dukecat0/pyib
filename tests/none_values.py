x = None
print(x)
print(None)

# None is distinct from the number 0 and from False.
print(x == 0)
print(x == None)
print(x != None)

# None is falsy.
if x:
    print("truthy")
else:
    print("falsy")
print(not x)

# str() and f-strings render it as "None".
print(str(None))
print(f"value={x}")
print("got " + str(x))

# Inside containers.
print([None, 1])
print([x])
print({"a": None})
print((None, None))

# A function with no explicit return yields None.
def no_return(n):
    total = n + 1


print(no_return(1))


# An explicit bare return also yields None.
def bare_return():
    return


print(bare_return())


# A function whose every return is None.
def always_none(flag):
    if flag:
        return None
    return None


print(always_none(True))
print(always_none(False))

# None survives round-tripping through a list.
items = [1, None, 3]
print(items)
print(items[1])
print(items[1] == None)
print(len(items))
