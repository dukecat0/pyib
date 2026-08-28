z = complex(3, 4)
print(z)
print(repr(z))
print(z.real)
print(z.imag)
print(abs(z))

w = 0j
print(w)
print(repr(w))
print(bool(w))
print(bool(complex(0, 1)))

a = complex(1, 2)
b = complex(3, -1)
print(a + b)
print(a - b)
print(a * b)
print(a / b)
print(-a)
print(a + 1)
print(1 + a)
print(2 * a)
print(a * 2)
print(a - 1)
print(1 - a)

print(a == complex(1, 2))
print(a != complex(1, 2))
print(a == b)
print(a != b)

i = complex(0, 1)
print(i * i)
print(i ** 2)
print(complex(-1, 0) ** 2)
print(complex(1, 1) ** 0)
print(complex(2, 0) ** 3)
print(complex(1, 1) ** -1)

# abs agrees with the magnitude identity
z2 = complex(5, 12)
print(abs(z2))
print((abs(z2) * abs(z2)) == (z2 * (z2.real - z2.imag * 1j)).real)

# arithmetic inside a function
def magnitude(re, im):
    z = complex(re, im)
    return abs(z)

print(magnitude(3, 4))
print(magnitude(-3, -4))

# a complex in a loop inside a function, where regions are in play
def orbit(c, steps):
    z = 0j
    for _ in range(steps):
        z = z * z + c
    return z

print(orbit(complex(0.3, 0.5), 20))
print(orbit(complex(-1, 0), 50))
