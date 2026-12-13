"""Closures with constant default arguments, used and overridden by keyword
and position."""
def make_logger(prefix):
    lines = []

    def log(msg, level="INFO", sep=": ", extra=None):
        lines.append(f"{prefix}[{level}]{sep}{msg}" + ("" if extra is None else f" ({extra})"))
        return len(lines)

    return log, lines


log, lines = make_logger("app")
log("start")
log("warn", "WARN")
log("x", sep=" - ", extra=3)
print(lines)


def make_scaler(factor):
    def scale(values, offset=0.5):
        return [v * factor + offset for v in values]
    return scale


s = make_scaler(2)
print(s([1, 2]), s([1], offset=0), s([3], 1))
