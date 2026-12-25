table = {ord("a"): ord("A"), ord("b"): "BB", ord("c"): None}
print("abcde".translate(table))
print("hello\tworld\n".translate({ord("\t"): ord(" "), ord("\n"): ord(" ")}))
print("café".translate({ord("é"): "e'"}))
print("abc".translate([ord("x")] * 100))
