class JSONDecodeError(ValueError):
    def __init__(self, msg, doc, pos):
        lineno = doc.count("\n", 0, pos) + 1
        colno = pos - doc.rfind("\n", 0, pos)
        errmsg = "%s: line %d column %d (char %d)" % (msg, lineno, colno, pos)
        ValueError.__init__(self, errmsg)
        self.msg = msg
        self.doc = doc
        self.pos = pos
        self.lineno = lineno
        self.colno = colno

    def __reduce__(self):
        return self.__class__, (self.msg, self.doc, self.pos)

    @property
    def location(self):
        return (self.lineno, self.colno)


class SubDecodeError(JSONDecodeError):
    def summary(self):
        return self.msg + "@" + str(self.pos)


class ArgumentError(Exception):
    def __init__(self, argument_name, message):
        self.argument_name = argument_name
        self.message = message

    def __str__(self):
        if self.argument_name is None:
            return self.message
        return "argument " + self.argument_name + ": " + self.message


class TaggedValueError(ValueError):
    def tag(self):
        return "tagged:" + str(self)


def check_json_error():
    doc = "{\n  \"a\": \n}"
    try:
        raise JSONDecodeError("Expecting value", doc, 10)
    except ValueError as e:
        assert isinstance(e, ValueError)
        assert isinstance(e, JSONDecodeError)
        assert type(e) is JSONDecodeError
        assert e.__class__ is JSONDecodeError
        assert e.msg == "Expecting value"
        assert e.doc == doc
        assert e.pos == 10
        assert e.lineno == 3
        assert e.colno == 1
        assert e.location == (3, 1)
        assert str(e) == "Expecting value: line 3 column 1 (char 10)"
        assert e.args == ("Expecting value: line 3 column 1 (char 10)",)
        cls, reduced = e.__reduce__()
        assert cls is JSONDecodeError
        assert reduced == ("Expecting value", doc, 10)


def check_kwargs_and_subclass():
    e = SubDecodeError(msg="bad", doc="x\nyz", pos=2)
    assert isinstance(e, JSONDecodeError)
    assert isinstance(e, ValueError)
    assert e.lineno == 2
    assert e.colno == 1
    assert e.summary() == "bad@2"
    assert str(e) == "bad: line 2 column 1 (char 2)"


def check_str_override():
    e1 = ArgumentError("--count", "expected int")
    assert str(e1) == "argument --count: expected int"
    assert f"{e1}" == "argument --count: expected int"
    assert e1.args == ("--count", "expected int")

    e2 = ArgumentError(None, "boom")
    assert str(e2) == "boom"

    try:
        raise ArgumentError("-x", "invalid")
    except Exception as caught:
        assert str(caught) == "argument -x: invalid"
        assert caught.argument_name == "-x"
        assert caught.message == "invalid"
        print(caught)
        print([caught])


def check_inherited_init():
    e = TaggedValueError("plain message")
    assert isinstance(e, ValueError)
    assert str(e) == "plain message"
    assert e.args == ("plain message",)
    assert e.tag() == "tagged:plain message"


def check_plain_exception_unchanged():
    try:
        raise ValueError("normal")
    except ValueError as e:
        assert e.__class__ is ValueError
        assert str(e) == "normal"
        assert e.args == ("normal",)


def check_gc_stress():
    kept = None
    for i in range(400):
        payload = "item-" + str(i)
        try:
            raise JSONDecodeError(payload, "a\nb", 2)
        except ValueError as e:
            if i == 399:
                kept = e
            assert e.msg == payload
    assert kept is not None
    assert kept.msg == "item-399"
    assert kept.lineno == 2
    assert str(kept) == "item-399: line 2 column 1 (char 2)"


check_json_error()
check_kwargs_and_subclass()
check_str_override()
check_inherited_init()
check_plain_exception_unchanged()
check_gc_stress()
print("exception_members ok")
