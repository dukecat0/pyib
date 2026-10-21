from argparse import ArgumentParser

# Create multiple parsers to exercise compile-time ID assignment.
parser1 = ArgumentParser()
parser2 = ArgumentParser()

# add_argument returns an action in CPython and None in pyib.
# Discard both to avoid output differences.
parser1.add_argument("name")
parser1.add_argument("--output", "-o")
parser2.add_argument("filename")
parser2.add_argument("--verbose")
parser2.add_argument("--count")
parser1.add_argument("extra")

# parse_args returns a Namespace in CPython and a tuple in pyib.
# We exercise the call without printing the result, since the types differ.
parser1.parse_args(["Alice", "--output", "out.txt", "bonus"])
parser2.parse_args(["data.csv", "--verbose", "yes", "--count", "5"])

# Verify no crash occurred by printing a marker.
print("ok")
