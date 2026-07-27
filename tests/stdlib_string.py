import string
from string import ascii_letters, digits

# Reached through the module and through `from ... import`; both resolve the
# same constants.
print(string.ascii_lowercase)
print(string.ascii_uppercase)
print(string.ascii_letters)
print(ascii_letters)
print(string.digits)
print(digits)
print(string.hexdigits)
print(string.octdigits)
print(string.punctuation)
print(string.whitespace == " \t\n\r\x0b\x0c")
print(len(string.whitespace))

# They behave like ordinary strings.
print(len(string.ascii_letters))
print(string.ascii_lowercase.upper() == string.ascii_uppercase)
print(string.ascii_uppercase.lower() == ascii_letters.replace(string.ascii_uppercase, ""))
print(string.digits.startswith("012"))
print(string.digits.endswith("789"))
print(digits + string.octdigits)
print("-".join([string.octdigits, string.digits]))
print(string.punctuation.replace("!", ""))


# Usable inside functions and containers, like any other constant.
def alphabet_size(text):
    return len(text)


print(alphabet_size(string.ascii_letters))
print(alphabet_size(digits))

parts = [string.digits, string.octdigits]
print(len(parts))
print(string.digits in parts)
print(parts.index(string.octdigits))
