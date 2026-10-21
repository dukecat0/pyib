print(2 ** 3)
print(2 ** 0)
print(0 ** 5)
print(2 ** -1)
print(2 ** -3)
print(4 ** 0.5)
print(2.0 ** 3)
print(2 ** 3.0)
print(9 ** 0.5)

a = 2
b = 5
print(a ** b)
print(a ** -2)


def power(x, y):
    return x ** y


print(power(3, 4))
print(power(2.0, 3))
print(power(2, 0))

x = 2
x **= 3
print(x)
x **= 0.5
print(x)

y = 10
y **= -1
print(y)

for n in range(0, 8):
    print(3 ** n)