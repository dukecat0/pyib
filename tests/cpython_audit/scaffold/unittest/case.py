"""Minimal pyib-owned unittest.case scaffold (strangler-replaced by Lib/unittest/case.py).

Every assertion, decorator, and lifecycle hook is cross-checked against upstream
CPython 3.12 unittest in tests/cpython_audit/test_scaffold_parity.py.
"""
import re


class SkipTest(Exception):
    pass


class _OutOfScopeSkip(SkipTest):
    pass


class _ExpectedFailure(Exception):
    pass


class _UnexpectedSuccess(Exception):
    pass


_impl_detail_guard = [False]


def _reset_impl_detail_guard():
    _impl_detail_guard[0] = False


def _mark_impl_detail_false():
    _impl_detail_guard[0] = True


def _identity(obj):
    return obj


def _make_skip_wrapper(reason, out_of_scope):
    def _skip_fn(*args, **kwargs):
        if out_of_scope:
            raise _OutOfScopeSkip(reason)
        raise SkipTest(reason)

    return _skip_fn


def skip(reason):
    def _decorator(test_item):
        return _make_skip_wrapper(reason, False)

    return _decorator


def _skip_out_of_scope(reason):
    def _decorator(test_item):
        return _make_skip_wrapper(reason, True)

    return _decorator


def skipIf(condition, reason):
    if condition:
        return skip(reason)
    return _identity


def skipUnless(condition, reason):
    if not condition:
        return skip(reason)
    return _identity


def expectedFailure(test_item):
    def _wrapped(*args, **kwargs):
        try:
            test_item(*args, **kwargs)
        except Exception:
            raise _ExpectedFailure()
        raise _UnexpectedSuccess()

    return _wrapped


class _AssertRaisesContext:
    def __init__(self, expected, expected_regex=None):
        self.expected = expected
        self.expected_regex = expected_regex
        self.exception = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, tb):
        if exc_type is None:
            raise AssertionError("expected exception was not raised")
        if isinstance(exc_value, self.expected):
            self.exception = exc_value
            if self.expected_regex is not None:
                if re.search(self.expected_regex, str(exc_value)) is None:
                    raise AssertionError(
                        "regex did not match: "
                        + str(self.expected_regex)
                        + " != "
                        + str(exc_value)
                    )
            return True
        return False


class _SubTestContext:
    def __init__(self, msg=None):
        self.msg = msg

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, tb):
        return False


def _format_msg(default_msg, msg):
    if msg is None:
        return default_msg
    return default_msg + " : " + str(msg)


class TestCase:
    longMessage = True
    maxDiff = 640

    def __init__(self, methodName="runTest"):
        self._testMethodName = methodName
        self._cleanups = []

    def setUp(self):
        pass

    def tearDown(self):
        pass

    @classmethod
    def setUpClass(cls):
        pass

    @classmethod
    def tearDownClass(cls):
        pass

    def addCleanup(self, function, *args, **kwargs):
        self._cleanups.append((function, args, kwargs))

    def doCleanups(self):
        first_err = None
        while len(self._cleanups) > 0:
            item = self._cleanups.pop()
            fn = item[0]
            c_args = item[1]
            c_kwargs = item[2]
            try:
                fn(*c_args, **c_kwargs)
            except Exception as exc:
                if first_err is None:
                    first_err = exc
        if first_err is not None:
            raise first_err

    def id(self):
        return self._testMethodName

    def shortDescription(self):
        return None

    def subTest(self, msg=None, **params):
        return _SubTestContext(msg)

    def fail(self, msg=None):
        if msg is None:
            raise AssertionError()
        raise AssertionError(msg)

    def skipTest(self, reason):
        if _impl_detail_guard[0]:
            raise _OutOfScopeSkip(reason)
        raise SkipTest(reason)

    def assertTrue(self, expr, msg=None):
        if not expr:
            raise AssertionError(_format_msg(repr(expr) + " is not true", msg))

    def assertFalse(self, expr, msg=None):
        if expr:
            raise AssertionError(_format_msg(repr(expr) + " is not false", msg))

    def assertEqual(self, first, second, msg=None):
        if not (first == second):
            raise AssertionError(_format_msg(repr(first) + " != " + repr(second), msg))

    def assertNotEqual(self, first, second, msg=None):
        if not (first != second):
            raise AssertionError(_format_msg(repr(first) + " == " + repr(second), msg))

    def assertIs(self, expr1, expr2, msg=None):
        if expr1 is not expr2:
            raise AssertionError(_format_msg(repr(expr1) + " is not " + repr(expr2), msg))

    def assertIsNot(self, expr1, expr2, msg=None):
        if expr1 is expr2:
            raise AssertionError(_format_msg("unexpectedly identical: " + repr(expr1), msg))

    def assertIsNone(self, obj, msg=None):
        if obj is not None:
            raise AssertionError(_format_msg(repr(obj) + " is not None", msg))

    def assertIsNotNone(self, obj, msg=None):
        if obj is None:
            raise AssertionError(_format_msg("unexpectedly None", msg))

    def assertIn(self, member, container, msg=None):
        if member not in container:
            raise AssertionError(_format_msg(repr(member) + " not found in " + repr(container), msg))

    def assertNotIn(self, member, container, msg=None):
        if member in container:
            raise AssertionError(_format_msg(repr(member) + " unexpectedly found in " + repr(container), msg))

    def assertIsInstance(self, obj, cls, msg=None):
        if not isinstance(obj, cls):
            raise AssertionError(_format_msg(repr(obj) + " is not an instance of " + repr(cls), msg))

    def assertNotIsInstance(self, obj, cls, msg=None):
        if isinstance(obj, cls):
            raise AssertionError(_format_msg(repr(obj) + " is an instance of " + repr(cls), msg))

    def assertGreater(self, a, b, msg=None):
        if not (a > b):
            raise AssertionError(_format_msg(repr(a) + " not greater than " + repr(b), msg))

    def assertGreaterEqual(self, a, b, msg=None):
        if not (a >= b):
            raise AssertionError(_format_msg(repr(a) + " not greater than or equal to " + repr(b), msg))

    def assertLess(self, a, b, msg=None):
        if not (a < b):
            raise AssertionError(_format_msg(repr(a) + " not less than " + repr(b), msg))

    def assertLessEqual(self, a, b, msg=None):
        if not (a <= b):
            raise AssertionError(_format_msg(repr(a) + " not less than or equal to " + repr(b), msg))

    def assertAlmostEqual(self, first, second, places=None, msg=None, delta=None):
        if first == second:
            return
        if delta is not None and places is not None:
            raise TypeError("specify delta or places not both")
        diff = abs(first - second)
        if delta is not None:
            if diff <= delta:
                return
            raise AssertionError(_format_msg(repr(first) + " != " + repr(second) + " within " + repr(delta) + " delta", msg))
        digits = 7
        if places is not None:
            digits = int(places)
        if round(diff, digits) == 0:
            return
        raise AssertionError(_format_msg(repr(first) + " != " + repr(second) + " within " + repr(digits) + " places", msg))

    def assertNotAlmostEqual(self, first, second, places=None, msg=None, delta=None):
        if delta is not None and places is not None:
            raise TypeError("specify delta or places not both")
        if first == second:
            raise AssertionError(_format_msg(repr(first) + " == " + repr(second), msg))
        diff = abs(first - second)
        if delta is not None:
            if not (diff <= delta):
                return
            raise AssertionError(_format_msg(repr(first) + " == " + repr(second) + " within " + repr(delta) + " delta", msg))
        digits = 7
        if places is not None:
            digits = int(places)
        if round(diff, digits) != 0:
            return
        raise AssertionError(_format_msg(repr(first) + " == " + repr(second) + " within " + repr(digits) + " places", msg))

    def assertRaises(self, expected_exception, *args, **kwargs):
        if len(args) == 0:
            return _AssertRaisesContext(expected_exception, None)
        callable_obj = args[0]
        call_args = args[1:]
        try:
            callable_obj(*call_args, **kwargs)
        except BaseException as exc:
            if isinstance(exc, expected_exception):
                return
            raise
        raise AssertionError("expected exception was not raised")

    def assertRaisesRegex(self, expected_exception, expected_regex, *args, **kwargs):
        if len(args) == 0:
            return _AssertRaisesContext(expected_exception, expected_regex)
        callable_obj = args[0]
        call_args = args[1:]
        try:
            callable_obj(*call_args, **kwargs)
        except BaseException as exc:
            if isinstance(exc, expected_exception):
                if re.search(expected_regex, str(exc)) is None:
                    raise AssertionError(
                        "regex did not match: " + str(expected_regex) + " != " + str(exc)
                    )
                return
            raise
        raise AssertionError("expected exception was not raised")

    def assertRegex(self, text, expected_regex, msg=None):
        if re.search(expected_regex, text) is None:
            raise AssertionError(_format_msg("Regex didn't match: " + repr(expected_regex) + " not found in " + repr(text), msg))

    def assertNotRegex(self, text, unexpected_regex, msg=None):
        if re.search(unexpected_regex, text) is not None:
            raise AssertionError(_format_msg("Regex matched: " + repr(unexpected_regex) + " matches in " + repr(text), msg))

    def assertSequenceEqual(self, seq1, seq2, msg=None, seq_type=None):
        if seq_type is not None:
            if not isinstance(seq1, seq_type):
                raise AssertionError(_format_msg("First sequence is not a " + repr(seq_type), msg))
            if not isinstance(seq2, seq_type):
                raise AssertionError(_format_msg("Second sequence is not a " + repr(seq_type), msg))
        if len(seq1) != len(seq2):
            raise AssertionError(_format_msg("Sequences differ in length", msg))
        i = 0
        while i < len(seq1):
            if seq1[i] != seq2[i]:
                raise AssertionError(_format_msg("Sequences differ at index " + str(i), msg))
            i += 1

    def assertListEqual(self, list1, list2, msg=None):
        if not isinstance(list1, list) or not isinstance(list2, list):
            raise AssertionError(_format_msg("Expected lists", msg))
        self.assertSequenceEqual(list1, list2, msg=msg)

    def assertTupleEqual(self, tuple1, tuple2, msg=None):
        if not isinstance(tuple1, tuple) or not isinstance(tuple2, tuple):
            raise AssertionError(_format_msg("Expected tuples", msg))
        self.assertSequenceEqual(tuple1, tuple2, msg=msg)

    def assertSetEqual(self, set1, set2, msg=None):
        if set1 != set2:
            raise AssertionError(_format_msg(repr(set1) + " != " + repr(set2), msg))

    def assertDictEqual(self, d1, d2, msg=None):
        if not isinstance(d1, dict) or not isinstance(d2, dict):
            raise AssertionError(_format_msg("Expected dicts", msg))
        if d1 != d2:
            raise AssertionError(_format_msg(repr(d1) + " != " + repr(d2), msg))

    def assertCountEqual(self, first, second, msg=None):
        first_seq = list(first)
        second_seq = list(second)
        if len(first_seq) != len(second_seq):
            raise AssertionError(_format_msg("Element counts were not equal", msg))
        used = [False] * len(second_seq)
        for item in first_seq:
            matched = False
            idx = 0
            while idx < len(second_seq):
                if not used[idx] and item == second_seq[idx]:
                    used[idx] = True
                    matched = True
                    break
                idx += 1
            if not matched:
                raise AssertionError(_format_msg("Element counts were not equal", msg))
