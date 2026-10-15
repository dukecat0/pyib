import tkinter as tk

# An unrelated callable's arity cannot constrain trace callback dispatch.
class Unrelated:
    def __call__(self, value):
        return value

root = tk.Tcl()
var = tk.StringVar(master=root, value="start")
print("initial", var.get(), var.trace_info())

def observed(name, index, operation):
    print("trace", name, repr(index), operation)

token = var.trace_add("write", observed)
print("token", token != "", var.trace_info()[0][1] == token)
print("modes", var.trace_info()[0][0])
var.set("next")
print("value", var.get())
print("removed", var.trace_remove("write", token))
print("empty", var.trace_info())
var.set("quiet")

# Tcl canonicalizes the mode tuple and lists the latest registration first.
first = var.trace_add(("write", "read"), observed)
second = var.trace_add(["write"], observed)
info = var.trace_info()
print("two", len(info), info[0][1] == second, info[1][1] == first)
print("combined", sorted(info[1][0]))
var.set("both")
print("read", var.get())
# A different mode set leaves the original trace and its command in place.
var.trace_remove("write", first)
print("still present", len(var.trace_info()))
var.trace_remove(["write"], second)
var.trace_remove(("write", "read"), first)
print("removed all", var.trace_info())

# Python wrapper keyword binding preserves the declared parameter names.
keyword_token = var.trace_add(callback=observed, mode="write")
var.set("keyword")
var.trace_remove(cbname=keyword_token, mode="write")
print("keyword info", var.trace_info())

# Captured values are owned by the Tcl registration, not by a Python local.
events = []
def capture(label):
    count = 0
    def callback(name, index, operation):
        nonlocal count
        count += 1
        events.append((label, count, name, index, operation))
    return callback

captured = var.trace_add("write", capture("retained-" + str(7)))
for i in range(16000):
    transient = "temporary-" + str(i)
var.set("one")
var.set("two")
var.trace_remove("write", captured)
var.set("three")
print("captured", events)

# Variadic callbacks and callable instances use the normal callable dispatcher.
variadic = var.trace_add("write", lambda *args: events.append(args))
var.set("variadic")
var.trace_remove("write", variadic)
print("variadic", events[-1])

class Handler:
    def __init__(self, label):
        self.label = label
    def __call__(self, name, index, operation):
        events.append((self.label, operation))

instance = var.trace_add("write", Handler("callable"))
for i in range(8000):
    transient = "instance-" + str(i)
var.set("instance")
var.trace_remove("write", instance)
print("instance", events[-1])

# Self-removal must keep captured data alive until the invocation returns.
holder = [""]
def removing(label):
    def callback(name, index, operation):
        var.trace_remove("write", holder[0])
        for i in range(8000):
            transient = "inside-" + str(i)
        print("self removed", label, operation)
    return callback
holder[0] = var.trace_add("write", removing("live-capture"))
var.set("remove")
var.set("no callback")
print("self info", var.trace_info())

# Nested callbacks restore the caller's captured environment.
other = tk.StringVar(root, "")
def nested(label):
    def callback(name, index, operation):
        other.set(label)
        print("nested return", label, var.get())
    return callback
other_token = other.trace_add("write", capture("nested observer"))
chain_token = var.trace_add("write", nested("outer context"))
var.set("nested value")
var.trace_remove("write", chain_token)
other.trace_remove("write", other_token)
print("nested event", events[-1])

# Values pass through Tcl objects, preserving NULs and scalar formatting.
for value in ["a\0b", "é🙂 {x} [y] $z;\\", "", 0, 0.0, True, False, 1152921504606846976, None]:
    var.set(value)
    print("roundtrip", repr(var.get()))
zero = tk.StringVar(root, 0.0)
print("zero", repr(zero.get()))
none = tk.StringVar(master=root, value=None)
print("none", repr(none.get()))
