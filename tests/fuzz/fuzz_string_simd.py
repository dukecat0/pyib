#!/usr/bin/env python3
"""Direct string-runtime differential/guard tests and an explicit-SSE2 contract.

No compiler rebuild required. CC defaults to clang. On macOS --arch selects
arm64 or x86_64; elsewhere the compiler's target is used by default.
PYIB_SANITIZE=1 enables ASan/UBSan. --codegen-only isolates the deterministic
vector contract; --semantics-only --strings-source PATH runs baseline controls.
"""
import argparse
import os
from pathlib import Path
import re
import random
import shlex
import struct
import subprocess
import sys
import tempfile
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags


ROOT = Path(__file__).resolve().parents[2]


def compiler_flags(arch):
    flags = shlex.split(os.environ.get("CFLAGS", ""))
    if arch:
        if sys.platform != "darwin":
            raise ValueError("--arch is supported on macOS; use CC/CFLAGS elsewhere")
        flags += ["-arch", arch]
    return flags


def codegen_contract(cc, flags, out, source):
    macros = subprocess.run([*cc, *flags, "-dM", "-E", "-x", "c", "-"],
                            input="", text=True, capture_output=True, check=True).stdout
    if not re.search(r"#define __x86_64__\b", macros):
        print("string SIMD codegen: SKIP (non-x86_64 target; semantics still run)")
        return
    # Baseline SSE2 only. Disable both loop and SLP vectorization so only
    # explicit runtime vector work can satisfy this contract.
    target = ["-march=x86-64", "-msse2", "-mno-avx", "-mno-avx2",
              "-fno-vectorize", "-fno-slp-vectorize"]
    ir_path = out / "strings.ll"
    command = [*cc, *flags, *target, "-O3", "-S", "-emit-llvm",
               *runtime_include_flags(ROOT), str(source),
               "-o", str(ir_path)]
    subprocess.run(command, check=True)
    assembly_path = out / "strings.s"
    subprocess.run([argument for argument in command[:-2] if argument != "-emit-llvm"]
                   + ["-o", str(assembly_path)], check=True)
    ir = ir_path.read_text()
    functions = dict(re.findall(
        r"^define\b[^\n]*@([\w.$]+)\([^\n]*\)[^{]*\{\n(.*?)^\}",
        ir, re.MULTILINE | re.DOTALL))
    assert "pyib_str_isascii" in functions, "setup: public isascii missing from compiled LLVM IR"
    pending = ["pyib_str_isascii"]
    reachable = set()
    while pending:
        name = pending.pop()
        if name in reachable or name not in functions:
            continue
        reachable.add(name)
        pending.extend(re.findall(r"\b(?:call|invoke)\b[^\n]*?@([\w.$]+)\(", functions[name]))
    body = "\n".join(functions[name] for name in sorted(reachable))
    loads = re.findall(r"\bload\s+<(?:16 x i8|8 x i16|4 x i32|2 x i64)>\s*,", body)
    # Optimized LLVM canonicalizes _mm_movemask_epi8 to icmp/bitcast in
    # recent clangs. Inspect actual instructions, not one intrinsic spelling.
    assembly = assembly_path.read_text()
    reachable_assembly = []
    for name in sorted(reachable):
        match = re.search(r"^_?" + re.escape(name) + r":[^\n]*\n(.*?)^\s*\.cfi_endproc\b",
                          assembly, re.MULTILINE | re.DOTALL)
        assert match, f"setup: assembly body missing for reachable function {name}"
        reachable_assembly.append(match.group(1))
    masks = re.findall(r"\bpmovmskb\b", "\n".join(reachable_assembly))
    print(f"string SIMD codegen: compiled LLVM IR + assembly; reachable={','.join(sorted(reachable))}; "
          f"16-byte loads={len(loads)}; SSE2 byte masks={len(masks)}", flush=True)
    assert loads and masks, (
        "missing explicit SSE2 ASCII detection: public pyib_str_isascii reachable code "
        "must load 16-byte vectors and reduce their high bits (auto-vectorization disabled)")
    # Flatten one constant predicate at a time. Following classify_string's
    # shared call graph would let unrelated isalpha/isdigit vectors satisfy
    # a stateful-predicate contract even when its own ASCII path is scalar.
    probe = out / "stateful.c"
    names = ("islower", "isupper", "istitle")
    probe.write_text(
        f'#include "{source.as_posix()}"\n' + "\n".join(
            f'__attribute__((flatten)) double probe_{name}(double s) {{ '
            f'return classify_string(s, IS_{name[2:].upper()}); }}' for name in names))
    probe_command = [*cc, *flags, *target, "-O3", "-S", *runtime_include_flags(ROOT),
                     str(probe)]
    probe_ir = out / "stateful.ll"
    probe_assembly = out / "stateful.s"
    subprocess.run([*probe_command, "-emit-llvm", "-o", str(probe_ir)], check=True)
    subprocess.run([*probe_command, "-o", str(probe_assembly)], check=True)
    probe_functions = dict(re.findall(
        r"^define\b[^\n]*@([\w.$]+)\([^\n]*\)[^{]*\{\n(.*?)^\}",
        probe_ir.read_text(), re.MULTILINE | re.DOTALL))
    assembly = probe_assembly.read_text()
    for name in names:
        body = probe_functions[f"probe_{name}"]
        loads = re.findall(r"\bload\s+<(?:16 x i8|8 x i16|4 x i32|2 x i64)>\s*,", body)
        match = re.search(r"^_?probe_" + name + r":[^\n]*\n(.*?)^\s*\.cfi_endproc\b",
                          assembly, re.MULTILINE | re.DOTALL)
        assert match, f"setup: missing {name} probe assembly"
        masks = re.findall(r"\bpmovmskb\b", match.group(1))
        assert loads and masks, (
            f"missing explicit SSE2 {name} ASCII path: constant-predicate probe "
            "must load 16-byte vectors and reduce byte masks (auto-vectorization disabled)")
        print(f"string SIMD codegen: {name}: 16-byte loads={len(loads)}; "
              f"SSE2 byte masks={len(masks)}", flush=True)
    print("string SIMD codegen: PASS")


PREDICATES = ("isascii", "isalpha", "isdecimal", "isdigit", "isnumeric",
              "isalnum", "isspace", "isprintable", "islower", "isupper",
              "istitle", "isidentifier")


def fixtures():
    # Keep duplicates: each occupies a different unaligned placement in C.
    for n in [*range(82), 127, 128, 129, 255, 256, 257,
              4079, 4080, 4081, 4095, 4096, 4097, 8159, 8160, 8161]:
        for atom in ("a", "Z", "7", " ", "A!b \x00\x1c\x1f", "Ab "):
            yield (atom * (n // len(atom) + 1))[:n]
    # Every ASCII value, including NUL/DEL and Python's 1C..1F whitespace,
    # in a homogeneous vector, a scalar tail, and every lane of four blocks.
    for value in range(128):
        ch = chr(value)
        for n in (1, 15, 16, 17, 31, 32, 33, 65):
            yield ch * n
        for position in range(65):
            for base in ("a", "A", "7", " "):
                yield base * position + ch + base * (64 - position)
    unicode_chars = ("é", "É", "ß", "İ", "Σ", "σ", "ς", "ǅ", "²",
                     "٦", "½", "\u0301", "\u00a0", "\u2003", "\u2028",
                     "\ufb03", "水", "🙂", "\U00010000", "\U0010ffff")
    for position in (0, 1, 14, 15, 16, 17, 30, 31, 32, 33, 47, 48, 63, 64, 65):
        for ch in unicode_chars:
            for base in ("a", "A", "7", " "):
                yield base * position + ch + base * 17
            yield "A" + "b" * position + ch + "Σ\u0301"
            yield "A" + "b" * position + ch + "Σ\u0301a"
        yield "A" + "b" * position + " Word"
        yield "A" + "b" * position + " word"
    rng = random.Random(0x53534532)
    # Force successful stateful scans and Unicode handoffs after many complete
    # vectors. Random mixed-case inputs usually reject in their first block.
    for n in (15, 16, 17, 31, 32, 33, 63, 64, 65, 1024, 65536):
        for pattern in ("az09 _by!xq", "AZ09 _BY!XQ", "Abc Def ", "123 _! "):
            prefix = (pattern * (n // len(pattern) + 1))[:n]
            yield prefix
            for suffix in ("é", "É", "ǅ", "Σ", "\u0301", "a", "A", " A", " a"):
                yield prefix + suffix
    for boundary in (16, 32, 48, 64):
        for pair in ("AA", "Aa", "aA", "aa", " A", " a", "A ", "a "):
            yield " " * (boundary - 1) + pair + " " * 32
    alphabet = [chr(n) for n in range(128)] + list(unicode_chars)
    for _ in range(1500):
        yield "".join(rng.choice(alphabet) for _ in range(rng.randrange(160)))


def frame(text):
    result = bytearray(struct.pack("<I", len(text)))
    result.extend(int(getattr(text, name)()) for name in PREDICATES)
    for mapped in (text.upper(), text.lower(), text.casefold()):
        data = mapped.encode("utf-8")
        result.extend(struct.pack("<I", len(data)))
        result.extend(data)
    return bytes(result)


def semantic_checks(cc, flags, out, source):
    dependency_flags, dependency_sources = runtime_dependencies(ROOT)
    sanitize = os.environ.get("PYIB_SANITIZE") == "1"
    sanitizer_flags = (["-fsanitize=address,undefined,float-cast-overflow",
                        "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]
                       if sanitize else [])
    binary = out / "check"
    runtime = runtime_c_sources(ROOT, exclude=("strings.c",))
    subprocess.run([
        *cc, *flags, *dependency_flags, "-O2", "-g", "-UNDEBUG", *sanitizer_flags,
        "-ffunction-sections", "-fdata-sections",
        "-Wl,-dead_strip" if sys.platform == "darwin" else "-Wl,--gc-sections",
        *runtime_include_flags(ROOT), str(ROOT / "tests/string_simd/check.c"),
        str(source), *map(str, runtime), *dependency_sources,
        *shlex.split(os.environ.get("LDFLAGS", "")), "-lm", "-o", str(binary),
    ], check=True)
    cases = list(fixtures())
    payload = bytearray()
    for text in cases:
        data = text.encode("utf-8")
        payload.extend(struct.pack("<I", len(data)))
        payload.extend(data)
    env = dict(os.environ)
    # Tables/pools intentionally live until process exit. Append so a caller's
    # detect_leaks=1 cannot accidentally override this harness's ownership rule.
    env["ASAN_OPTIONS"] = env.get("ASAN_OPTIONS", "") + ":detect_leaks=0"
    result = subprocess.run([str(binary)], input=payload, capture_output=True, env=env)
    if result.returncode:
        sys.stderr.buffer.write(result.stderr)
        raise AssertionError(f"C string runtime exited {result.returncode}")
    offset = 0
    placements = ("right guard", "left guard", "unaligned")
    for index, text in enumerate(cases):
        expected = frame(text)
        for placement in placements:
            actual = result.stdout[offset:offset + len(expected)]
            assert actual == expected, (
                f"CPython mismatch case={index}, placement={placement}, "
                f"input={text[:160]!r}, UTF-8 length={len(text.encode('utf-8'))}, "
                f"expected frame={expected[:160]!r}, actual={actual[:160]!r}")
            offset += len(expected)
    assert offset == len(result.stdout), "unexpected trailing C-runtime output"
    count = len(cases) * len(placements)
    print(f"string SIMD semantics: PASS {len(cases)} inputs, {count} guarded/unaligned "
          f"placements, {count * len(PREDICATES)} predicate comparisons, "
          f"{count * 3} exact upper/lower/casefold mappings; sanitizer={'on' if sanitize else 'off'}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--arch", choices=("arm64", "x86_64"))
    parser.add_argument("--codegen-only", action="store_true")
    parser.add_argument("--semantics-only", action="store_true")
    parser.add_argument("--strings-source", type=Path, default=ROOT / "runtime/core/strings.c",
                        help="source override for unchanged-baseline controls")
    args = parser.parse_args()
    if args.codegen_only and args.semantics_only:
        parser.error("choose at most one of --codegen-only and --semantics-only")
    cc = compiler_command()
    flags = compiler_flags(args.arch)
    with tempfile.TemporaryDirectory(prefix="pyib-string-simd-") as directory:
        if not args.semantics_only:
            codegen_contract(cc, flags, Path(directory), args.strings_source.resolve())
        if not args.codegen_only:
            semantic_checks(cc, flags, Path(directory), args.strings_source.resolve())


if __name__ == "__main__":
    main()
