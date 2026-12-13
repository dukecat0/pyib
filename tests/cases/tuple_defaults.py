"""Tuple constants as default arguments: functions, methods, constructors,
nested tuples, and calls that pass the argument after all."""


def pair(x, extra=(1, 2)):
    return (x,) + extra


def nested(x, shape=((1, 2), ("a", None)), empty=()):
    return x, shape, empty, len(empty)


class Node:
    def __init__(self, data, children=(), grads=()):
        self.data = data
        self.children = children
        self.grads = grads

    def with_child(self, other, scale=(1.0,)):
        return Node(self.data + other.data, (self, other), scale + scale)


print(pair(0))
print(pair(0, (9,)))
print(nested(1))
print(nested(2, ()))
leaf = Node(1.5)
print(leaf.data, leaf.children, leaf.grads)
both = leaf.with_child(Node(2.5))
print(both.data, len(both.children), both.grads)
print(both.children[1].children == (), both.children[0] is leaf)
calls = [Node(float(i)).children for i in range(3)]
print(calls, all(c == () for c in calls))
# A function's defaults tuple is built once at the `def`, so the default it
# hands back is the same object on every call.
print(nested(0)[1] is nested(0)[1], nested(0)[2] is nested(0)[2], pair(0) == pair(0))
