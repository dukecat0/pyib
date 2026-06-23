1. Dictionaries
     Add dict literals, key lookup, assignment, printing, and len(dict). This is the biggest everyday Python gap after lists.

  2. Runtime errors
     Add proper checks/messages for list index out of range, pop from empty list, divide by zero, unsupported min([]), and missing list.index.

  3. Real string runtime
     Current strings are mostly constants. Dynamic str(), concatenation, list string elements, and formatted values would be much better with heap-backed
     strings.

  4. Function return tags
     Functions currently return only the numeric value cleanly. To return lists, strings, or bools reliably, functions need to return both value and tag.

  5. More list features
     Slicing, insert, remove, clear, extend, len(reversed(...)), negative indexes.

  6. Keyword/default arguments
     Useful for more realistic Python functions and builtins.

  7. Tuples
     Similar to immutable lists, and CPython bytecode uses tuple constants often.