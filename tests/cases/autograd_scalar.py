"""Reverse-mode autograd over scalars, the way a from-scratch training loop
writes it: a `Value` class with operator overloads and tuple defaults, a
graph walked by an explicit stack, and a two-layer MLP fit to XOR with SGD. The
losses print with every digit, so the compiled run has to do the same float
operations in the same order."""
import math


class Value:
    def __init__(self, data, children=(), local_grads=()):
        self.data = data
        self.grad = 0.0
        self.children = children
        self.local_grads = local_grads
        self.mark = 0

    def __add__(self, other):
        if not isinstance(other, Value):
            return Value(self.data + other, (self,), (1.0,))
        return Value(self.data + other.data, (self, other), (1.0, 1.0))

    def __radd__(self, other):
        return self + other

    def __mul__(self, other):
        if not isinstance(other, Value):
            return Value(self.data * other, (self,), (other,))
        return Value(self.data * other.data, (self, other), (other.data, self.data))

    def __rmul__(self, other):
        return self * other

    def __neg__(self):
        return self * -1.0

    def __sub__(self, other):
        return self + (-other)

    def __pow__(self, exponent):
        return Value(self.data ** exponent, (self,), (exponent * self.data ** (exponent - 1),))

    def tanh(self):
        t = math.tanh(self.data)
        return Value(t, (self,), (1.0 - t * t,))

    def backward(self, epoch):
        order = []
        stack = [(self, False)]
        while stack:
            node, expanded = stack.pop()
            if expanded:
                order.append(node)
                continue
            if node.mark == epoch:
                continue
            node.mark = epoch
            stack.append((node, True))
            for child in node.children:
                if child.mark != epoch:
                    stack.append((child, False))
        self.grad = 1.0
        for i in range(len(order) - 1, -1, -1):
            node = order[i]
            for j in range(len(node.children)):
                node.children[j].grad += node.local_grads[j] * node.grad


def layer(seed, n_in, n_out):
    rows = []
    for o in range(n_out):
        row = []
        for i in range(n_in + 1):
            seed = (seed * 1103515245 + 12345) % 2147483648
            row.append(Value(seed / 2147483648.0 - 0.5))
        rows.append(row)
    return rows, seed


def forward(rows, x):
    out = []
    for row in rows:
        acc = row[-1]
        for i in range(len(x)):
            acc = acc + row[i] * x[i]
        out.append(acc.tanh())
    return out


def main():
    hidden, seed = layer(42, 2, 6)
    output, seed = layer(seed, 6, 1)
    params = [p for rows in (hidden, output) for row in rows for p in row]
    data = [([0.0, 0.0], -0.5), ([0.0, 1.0], 0.5), ([1.0, 0.0], 0.5), ([1.0, 1.0], -0.5)]
    for step in range(200):
        loss = Value(0.0)
        for x, y in data:
            pred = forward(output, forward(hidden, x))[0]
            loss = loss + (pred - y) ** 2
        loss.backward(step + 1)
        for p in params:
            p.data -= 0.2 * p.grad
            p.grad = 0.0
        if step % 50 == 0 or step == 199:
            print(step, repr(loss.data))
    for x, y in data:
        print(x, y, round(forward(output, forward(hidden, x))[0].data, 4))


main()
