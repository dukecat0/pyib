import _codecs

raw, n1 = _codecs.utf_8_encode("hello é")
print(n1, raw)
text, n2 = _codecs.utf_8_decode(raw)
print(n2, text)
ab, n3 = _codecs.ascii_encode("abc")
print(n3, _codecs.ascii_decode(ab)[0])
lb, n4 = _codecs.latin_1_encode("café")
print(n4, _codecs.latin_1_decode(lb)[0])
print(_codecs.decode(_codecs.encode("hi!", "utf-8"), "utf-8"))
