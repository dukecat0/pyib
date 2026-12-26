import re
import base64
import hmac
import gzip
import calendar
import secrets
import os
import csv
import json

# --- csv & json ---
print("csv_rows:", list(csv.reader(["a,b", "1,2"])))
print("csv_q:", csv.QUOTE_MINIMAL, csv.QUOTE_ALL, csv.QUOTE_NONNUMERIC, csv.QUOTE_NONE)
obj = json.loads('{"k": [1, true, null]}')
print("json:", obj["k"][0], obj["k"][1], obj["k"][2] is None, json.dumps(obj, sort_keys=True))

# --- re.compile with flags= keyword ---
pat = re.compile("abc", flags=re.IGNORECASE)
print("re_flags:", pat.search("xxABCyy") is not None)

# --- base64 ---
raw = b"Hello, pyib!\x00\xff"
b64 = base64.b64encode(raw)
print("b64:", b64, base64.b64decode(b64) == raw)
ub64 = base64.urlsafe_b64encode(b"\xfb\xff\xfe")
print("ub64:", ub64, base64.urlsafe_b64decode(ub64) == b"\xfb\xff\xfe")
b16 = base64.b16encode(b"\x0a\xbc\xef")
print("b16:", b16, base64.b16decode(b16) == b"\x0a\xbc\xef")
b32 = base64.b32encode(b"foobar")
print("b32:", b32, base64.b32decode(b32) == b"foobar")
print("b32_pad:", base64.b32encode(b"f"), base64.b32decode(b"MY======") == b"f")

# --- hmac ---
mac = hmac.new(b"key", b"The quick brown fox jumps over the lazy dog", "sha256")
print("hmac_sha256:", mac.hexdigest(), mac.digest_size, mac.block_size, mac.name)
mac2 = hmac.new(b"key", b"The quick brown fox ", "sha256")
mac3 = mac2.copy()
mac2.update(b"jumps over the lazy dog")
print("hmac_copy:", mac2.hexdigest() == mac.hexdigest(), mac3.hexdigest() != mac.hexdigest())
print("hmac_fn:", hmac.digest(b"key", b"msg", "sha1") == hmac.new(b"key", b"msg", "sha1").digest())
print("hmac_cmp:", hmac.compare_digest(b"abc", b"abc"), hmac.compare_digest(b"abc", b"abd"), hmac.compare_digest("hi", "hi"))

# --- gzip ---
payload = b"compress me! " * 30
gz = gzip.compress(payload)
print("gzip_mem:", len(gz) < len(payload), gzip.decompress(gz) == payload)
path = "/tmp/pyib_wave2_bullet4_test.gz"
with gzip.open(path, "wb") as f:
    f.write(payload)
with gzip.open(path, "rb") as f:
    back = f.read()
os.remove(path)
print("gzip_file:", back == payload)

# --- calendar ---
print("cal_leap:", calendar.isleap(2024), calendar.isleap(1900), calendar.isleap(2000))
print("cal_leapdays:", calendar.leapdays(2000, 2025))
mr = calendar.monthrange(2024, 2)
print("cal_range:", int(mr[0]), mr[1], calendar.weekday(2024, 2, 29))
print("cal_names:", calendar.month_name[12], calendar.month_abbr[2], calendar.day_name[0], calendar.day_abbr[6])
print("cal_grid:", calendar.monthcalendar(2024, 2)[0], calendar.monthcalendar(2024, 2)[-1])
print("cal_timegm:", calendar.timegm((1970, 1, 1, 0, 0, 0)), calendar.timegm((2024, 2, 29, 12, 30, 0)))

# --- secrets (properties only, non-deterministic) ---
tb = secrets.token_bytes(16)
th = secrets.token_hex(16)
tu = secrets.token_urlsafe(16)
rb = secrets.randbits(20)
rl = secrets.randbelow(100)
ch = secrets.choice(["a", "b", "c"])
print("secrets:", len(tb), len(th), len(tu) > 0, 0 <= rb < (1 << 20), 0 <= rl < 100, ch in ("a", "b", "c"))
print("secrets_cmp:", secrets.compare_digest("x", "x"), secrets.compare_digest("x", "y"))
