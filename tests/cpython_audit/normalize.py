"""Single global stdout/stderr normalizer for CPython compatibility comparisons.

Normalizes memory addresses, timings, absolute paths, and traceback frames
uniformly across all tests with zero per-test exceptions.
"""
from __future__ import annotations

import re

_ADDR_RE = re.compile(r"0x[0-9a-fA-F]+")
_TIMING_RE = re.compile(r"\b\d+\.\d+s\b")
_POSIX_PATH_RE = re.compile(r"(?:/[A-Za-z0-9_.\-]+)+(?:\.[A-Za-z0-9_]+)?")
_WIN_PATH_RE = re.compile(r"[A-Za-z]:\\(?:[^\\\s\"']+\\)*[^\\\s\"']+")
_TRACEBACK_RE = re.compile(
    r"Traceback \(most recent call last\):\n(?:  File [^\n]+\n(?:    [^\n]+\n)*)*"
)


def normalize_output(text: str, extra_paths: tuple[str, ...] = ()) -> str:
    """Apply the single global normalization rules to captured stdout/stderr."""
    if not text:
        return ""
    out = text.replace("\r\n", "\n")
    for raw_path in sorted((p for p in extra_paths if p), key=len, reverse=True):
        out = out.replace(raw_path, "<PATH>")
    out = _TRACEBACK_RE.sub("Traceback (most recent call last):\n  <FRAME>\n", out)
    out = _WIN_PATH_RE.sub("<PATH>", out)
    out = _POSIX_PATH_RE.sub(_replace_posix_path, out)
    out = _ADDR_RE.sub("0xADDR", out)
    out = _TIMING_RE.sub("<TIME>s", out)
    return out


def _replace_posix_path(match: re.Match[str]) -> str:
    value = match.group(0)
    # Only replace absolute filesystem paths (2+ segments or .py/.so/.tmp files),
    # leaving short slash tokens like "/a" or URLs/fractions undisturbed unless
    # they look like real filesystem paths.
    if value.count("/") >= 2 or value.endswith((".py", ".pyc", ".so", ".ll", ".tmp")):
        return "<PATH>"
    return value
