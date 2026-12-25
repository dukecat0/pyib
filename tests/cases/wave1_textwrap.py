import textwrap

print("dedent:", repr(textwrap.dedent("    a\n      b\n    c\n")))
print("indent:", repr(textwrap.indent("a\n\nb\n", "> ")))
print("indent_pred:", repr(textwrap.indent("a\nb\nc\n", "+ ", lambda line: line.startswith("b"))))
print("wrap:", textwrap.wrap("hello world foo bar baz", width=10))
print("fill:", repr(textwrap.fill("hello world foo bar baz", width=10)))
print("hyphen:", textwrap.wrap("super-cali-fragilistic words here", width=12))
print("emdash:", textwrap.wrap("hello--world test--again", width=10))
print("shorten:", repr(textwrap.shorten("Hello  world!  This is a test.", width=20)))
