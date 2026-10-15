"""Runtime types required by binary VM workloads; run by fuzz_lc3.py."""
from pathlib import Path


def character(value, operation):
    if operation:
        return chr(value)
    return ord(value)


def run_features():
    for text in ["A", "\u4e2d", "\U0001f600"]:
        assert chr(character(text, False)) == text
    for value in [0, 65, 255, 0x4E2D, 0x10FFFF, True]:
        assert ord(character(value, True)) == value
    for value in [12, None, [], "", "ab"]:
        caught = False
        try:
            character(value, False)
        except TypeError:
            caught = True
        assert caught
    for value in ["A", 65.0, None]:
        caught = False
        try:
            character(value, True)
        except TypeError:
            caught = True
        assert caught
    for value in [-1, 0x110000]:
        caught = False
        try:
            character(value, True)
        except ValueError:
            caught = True
        assert caught
    caught = False
    try:
        raise NotImplementedError("pending")
    except RuntimeError as error:
        caught = str(error) == "pending"
    assert caught
    data = Path("BINARY_FIXTURE").read_bytes()
    assert len(data) == 256
    for i in range(256):
        assert data[i] == i
    assert data[-1] == 255
    assert list(data[1:4]) == [1, 2, 3]
    assert repr(data[1:4]) == "b'\\x01\\x02\\x03'"
    assert not data[0:0]
    assert list(data[1:4:None]) == [1, 2, 3]
    assert list(data[3:0:-1]) == [3, 2, 1]
    assert data[0:1] < data[1:2]
    keys = {data: 123}
    assert keys[Path("BINARY_FIXTURE").read_bytes()] == 123
    caught = False
    try:
        data[0] = 1
    except TypeError:
        caught = True
    assert caught and data[0] == 0
    total = 0
    for byte in data:
        total += byte
    assert total == 32640
    assert list(data) == list(range(256))
    assert data == Path("BINARY_FIXTURE").read_bytes()
    print(repr(data))
    caught = False
    try:
        Path("MISSING_FIXTURE").read_bytes()
    except OSError:
        caught = True
    assert caught
    print("dynamic characters, exception hierarchy and binary files passed")


run_features()
