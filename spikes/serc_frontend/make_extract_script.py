"""Reassemble pyib's EXTRACT_SCRIPT so the current frontend can be timed standalone.

`src/python_bridge.rs` builds the helper CPython runs by `concat!`-ing several
`include_str!`s with a trailing inline block. To measure what that helper costs
today -- the number the spike's README compares against -- it has to exist as a
file. Generated rather than committed: it is a byte-for-byte duplicate of
sources already in this repository, and a copy would go stale silently.

    python3.12 make_extract_script.py
    python3.12 -S extract_script.py SOME_FILE.py '[]'
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BRIDGE = ROOT / "src" / "python_bridge.rs"

source = BRIDGE.read_text(encoding="utf-8")
start = source.index("const EXTRACT_SCRIPT: &str = concat!(")
block = source[start : source.index("\n);", start)]

includes = re.findall(r'include_str!\("([^"]+)"\)', block)
inline = re.search(r'r#"(.*)"#', block, re.S)

text = "".join((ROOT / "src" / name).read_text(encoding="utf-8") for name in includes)
if inline:
    text += inline.group(1)

target = Path(__file__).parent / "extract_script.py"
target.write_text(text, encoding="utf-8")
print(
    "wrote "
    + str(target)
    + ": "
    + str(len(text))
    + " bytes from "
    + str(len(includes))
    + " helpers"
    + (" plus the inline block" if inline else "")
)
