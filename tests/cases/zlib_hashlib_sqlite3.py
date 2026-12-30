import zlib
import hashlib
import sqlite3
from zlib import error as ZlibError
from sqlite3 import IntegrityError, OperationalError

# --- zlib ---
data = b"hello world! " * 20
comp = zlib.compress(data, 6)
assert len(comp) < len(data)
print("zlib_rt:", zlib.decompress(comp) == data, len(zlib.decompress(comp)))
print("zlib_crc:", zlib.crc32(b"123456789"), zlib.adler32(b"Wikipedia"))

# raw deflate & gzip wrappers via wbits
raw = zlib.compress(data, 6, -zlib.MAX_WBITS)
print("zlib_raw:", zlib.decompress(raw, -zlib.MAX_WBITS) == data)
gz = zlib.compress(data, 6, 16 + zlib.MAX_WBITS)
print("zlib_gz:", zlib.decompress(gz, 16 + zlib.MAX_WBITS) == data)
print("zlib_auto:", zlib.decompress(gz, 32 + zlib.MAX_WBITS) == data)

# streaming compress & decompress with unused_data
co = zlib.compressobj(6)
c1 = co.compress(b"first part ")
c2 = co.compress(b"second part")
c3 = co.flush()
stream = c1 + c2 + c3 + b"TAIL"
do = zlib.decompressobj()
out = do.decompress(stream)
print("zlib_stream:", out, do.eof, do.unused_data)

# error handling
try:
    zlib.decompress(b"not valid zlib")
    print("zlib_err: FAIL")
except ZlibError:
    print("zlib_err: OK")

# --- hashlib ---
msg = b"The quick brown fox jumps over the lazy dog"
print("md5:", hashlib.md5(msg).hexdigest())
print("sha1:", hashlib.sha1(msg).hexdigest())
print("sha224:", hashlib.sha224(msg).hexdigest())
print("sha256:", hashlib.sha256(msg).hexdigest())
print("sha384:", hashlib.sha384(msg).hexdigest())
print("sha512:", hashlib.sha512(msg).hexdigest())
print("blake2b_32:", hashlib.blake2b(msg, digest_size=32).hexdigest())
print("blake2s_16:", hashlib.blake2s(msg, digest_size=16).hexdigest())
print("blake2b_key:", hashlib.blake2b(b"hi", digest_size=16, key=b"secret", salt=b"1234", person=b"app").hexdigest())

# incremental update + copy + new()
h1 = hashlib.new("sha256")
h1.update(b"The quick brown fox ")
h2 = h1.copy()
h1.update(b"jumps over the lazy dog")
h2.update(b"sleeps")
print("hash_inc:", h1.name, h1.digest_size, h1.block_size, h1.hexdigest() == hashlib.sha256(msg).hexdigest())
print("hash_copy:", h2.hexdigest() == hashlib.sha256(b"The quick brown fox sleeps").hexdigest())
print("hash_algs:", "sha256" in hashlib.algorithms_guaranteed, "blake2b" in hashlib.algorithms_available)

# pbkdf2_hmac (RFC 6070 vector 1)
dk = hashlib.pbkdf2_hmac("sha1", b"password", b"salt", 1, 20)
print("pbkdf2:", len(dk), dk[0], dk[19])

# --- sqlite3 ---
conn = sqlite3.connect(":memory:")
cur = conn.cursor()
cur.execute("CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT UNIQUE, price REAL, data BLOB)")
cur.execute("INSERT INTO items (name, price, data) VALUES (?, ?, ?)", ("apple", 1.5, b"\x01\x02"))
cur.executemany("INSERT INTO items (name, price, data) VALUES (?, ?, ?)", [("banana", 0.75, b"hi"), ("cherry", 3.25, None)])
print("sql_tx_before:", conn.in_transaction, cur.rowcount)
conn.commit()
print("sql_tx_after:", conn.in_transaction, conn.total_changes)

# rollback test
cur.execute("DELETE FROM items WHERE name = ?", ("apple",))
conn.rollback()
rows = cur.execute("SELECT name, price, data FROM items ORDER BY id").fetchall()
print("sql_rows:", rows)
print("sql_desc:", [d[0] for d in cur.description])

# named parameters
row = cur.execute("SELECT name, price FROM items WHERE name = :n", {"n": "cherry"}).fetchone()
print("sql_named:", row)

# Row factory
conn.row_factory = sqlite3.Row
r = conn.execute("SELECT name, price FROM items WHERE id = ?", (1,)).fetchone()
print("sql_row:", r["name"], r[1], r == ("apple", 1.5))

# context manager + IntegrityError
try:
    cur.execute("INSERT INTO items (name, price, data) VALUES (?, ?, ?)", ("apple", 2.0, None))
    print("sql_uniq: FAIL")
except IntegrityError:
    print("sql_uniq: OK")
conn.rollback()

try:
    cur.execute("SELECT * FROM nonexistent_table")
    print("sql_op: FAIL")
except OperationalError:
    print("sql_op: OK")

# JSON1 sanity
print("sql_json:", conn.execute("SELECT json_extract('{\"a\":42}', '$.a')").fetchone()[0])
conn.close()
