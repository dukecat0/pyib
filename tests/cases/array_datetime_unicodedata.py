import array
import datetime
import unicodedata


def main():
    # --- array ---
    a = array.array("i", [10, 20, 30])
    a.append(40)
    a.extend([50, 60])
    print("arr:", len(a), a.typecode, a.itemsize, a.tolist(), a[0], a[-1])
    print("arr_slice:", a[1:4].tolist())
    a[1] = 25
    print("arr_mut:", a.tolist(), a.pop(), a.count(25), a.index(30))
    raw = a.tobytes()
    b = array.array("i")
    b.frombytes(raw)
    print("arr_bytes:", len(raw), b == a, b.tolist())
    f = array.array("d", [1.5, 2.5])
    f.reverse()
    print("arr_float:", f.tolist(), f.itemsize)
    c = array.array("H", [0x0102])
    c.byteswap()
    print("arr_swap:", c.tolist())

    # --- datetime ---
    d = datetime.date(2024, 2, 29)
    print("date:", d.isoformat(), d.weekday(), d.isoweekday(), d.toordinal())
    print("date_fromord:", datetime.date.fromordinal(d.toordinal()).isoformat())
    print("date_iso:", datetime.date.fromisoformat("2025-12-25").isoformat())
    print("date_arith:", (d + datetime.timedelta(days=1)).isoformat(), (datetime.date(2024, 3, 10) - d).days)
    print("date_fmt:", d.strftime("%Y/%m/%d"))

    td = datetime.timedelta(days=2, hours=3, minutes=4, seconds=5, milliseconds=6)
    print("td:", td.days, td.seconds, td.microseconds, td.total_seconds())
    print("td_str:", str(td), str(-datetime.timedelta(seconds=5)))

    t = datetime.time(14, 30, 5)
    print("time:", t.isoformat(), t.replace(hour=9).isoformat())

    dt = datetime.datetime(2024, 6, 15, 12, 30, 45, 500000)
    print("dt:", dt.isoformat(), dt.date().isoformat(), dt.time().isoformat())
    print("dt_fmt:", dt.strftime("%Y-%m-%d %H:%M:%S"))
    print("dt_fromiso:", datetime.datetime.fromisoformat("2024-06-15T12:30:45").isoformat())
    dt2 = dt + datetime.timedelta(hours=2)
    print("dt_diff:", (dt2 - dt).total_seconds())
    utc_dt = datetime.datetime(2024, 1, 1, 0, 0, 0, tzinfo=datetime.UTC)
    print("dt_utc:", utc_dt.isoformat(), utc_dt.timestamp())
    print("dt_now:", datetime.datetime.now().year >= 2024)

    # --- unicodedata ---
    print("uc_cat:", unicodedata.category("A"), unicodedata.category("a"), unicodedata.category("7"), unicodedata.category(" "), unicodedata.category("("))
    print("uc_num:", unicodedata.decimal("5"), unicodedata.digit("9"), unicodedata.numeric("3"))
    print("uc_eaw:", unicodedata.east_asian_width("A"), unicodedata.east_asian_width("\u4e2d"))
    print("uc_comb:", unicodedata.combining("a"), unicodedata.combining("\u0301"), unicodedata.mirrored("("))
    nfd = unicodedata.normalize("NFD", "\xe9")
    nfc = unicodedata.normalize("NFC", nfd)
    print("uc_norm:", len(nfd), nfc == "\xe9")
    print("uc_name:", unicodedata.name(" "), unicodedata.lookup("SPACE") == " ")


main()
