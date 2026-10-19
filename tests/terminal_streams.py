import sys
from time import monotonic, perf_counter

print(sys.stdout is sys.__stdout__, sys.stderr is sys.__stderr__)
print(sys.stdout.fileno(), sys.stderr.fileno())
print(sys.stdout.isatty(), sys.stderr.isatty())
print(sys.stdout.write("hello \u4e16\u754c\n"))
print(sys.stdout.write("\x1b[32mgreen\x1b[0m\n"))
sys.stdout.writelines(["left", "right\n"])
print(sys.stdout.flush())
count = sys.stderr.write("error \u4e16\u754c\n")
sys.stderr.writelines(["more", " errors\n"])
sys.stderr.flush()
print(count)
for invalid in [123, None, [1, 2]]:
    try:
        sys.stdout.write(invalid)
    except TypeError:
        print("write type error")
a = monotonic()
b = monotonic()
c = perf_counter()
d = perf_counter()
print(b >= a, d >= c)
