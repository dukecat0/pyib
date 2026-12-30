d = {"name": "pyib", "ver": 3, "hex": 255, "pi": 3.14159}
print("%(name)s v%(ver)d (%(hex)#x) %(pi).2f" % d)
print("%(a)s + %(a)s = %(b)r (100%%)" % {"a": "hi", "b": "hihi"})

def fmt(mapping):
    return "[%(k)s=%(v)d]" % mapping

print(fmt({"k": "score", "v": 42}))
print("%(wp)s:%(lt)s" % {"wp": "?!", "lt": "ab"})
