# `urllib.parse` against CPython.
#
# Only the members that exist: quote, quote_plus, unquote, unquote_plus,
# urlencode, parse_qs, parse_qsl. What is absent (urlsplit and friends) is
# recorded at the top of runtime/urllib.c.

from urllib.parse import (
    parse_qs,
    parse_qsl,
    quote,
    quote_plus,
    unquote,
    unquote_plus,
    urlencode,
)

# --- quote: RFC 3986 unreserved survives, everything else escapes ---

print(quote("abc def"))
print(quote("alpha~beta.gamma-delta_epsilon"))
print(quote("a/b?c=d"))
print(quote("a/b?c=d", safe=""))
print(quote("a/b?c=d", safe="?"))
print(quote(""))
print(quote("100%"))
print(quote("100%", safe="%"))
print(quote("caf\xc3\xa9"))  # raw high bytes escape byte by byte

# --- quote_plus: spaces become +, and + itself escapes by default ---

print(quote_plus("hello world&x=1"))
print(quote_plus("already+plus", safe="+"))
print(quote_plus("/path/", safe="/"))

# --- unquote: %XX runs decode as UTF-8, invalid bytes become U+FFFD ---

print(unquote("abc%20def%7E"))
print(unquote("%C3%A9caf%C3%A9"))
print(unquote("no-escapes"))
print(unquote("bad%zz"))
print(unquote("%4"))
print(unquote("trailing%2"))
print(unquote("%C3"))  # a lone lead byte: one replacement character
print(unquote("%E2%82%AC"))  # euro sign
print(unquote("%FF%FE"))  # two invalid bytes, two replacements
print(unquote("%41%C3%A9"))  # one run mixing ascii and multibyte

# --- unquote_plus ---

print(unquote_plus("a+b%21"))
print(unquote_plus("%7e/abc+def"))

# --- urlencode: str() then quote_plus on both halves ---

print(urlencode({}))
print(urlencode({"a": "1"}))
print(urlencode({"a": "1", "b": "two three"}))
print(urlencode([("q", "hi there"), ("n", 5)]))
print(urlencode([("flag", True), ("ratio", -0.5)]))

# --- parse_qsl / parse_qs ---

print(parse_qsl("name=Ferret&color=purple"))
print(parse_qsl("a=1&a=2"))
print(parse_qsl("x+y=%26and%3D"))
print(parse_qsl("empty=&blank"))
print(parse_qsl("empty=&blank", keep_blank_values=True))
print(parse_qsl("novalue&=", keep_blank_values=True))
print(parse_qsl(""))
print(parse_qsl("&"))
print(parse_qsl("a=1&&b=2"))
print(parse_qs("a=1&a=2&b=x+y"))
print(parse_qs("a=1&b="))
print(parse_qs("a=1&b=", keep_blank_values=True))
print(parse_qs("z=1&a=2&m=3")["a"])
print("m" in parse_qs("z=1&a=2&m=3"))
print(len(parse_qs("z=1&a=2&m=3")))
