#!/usr/bin/env python3
"""Differential smoke audit of the real installed Rich package.

Failures are failures: this exits nonzero if any reference or native case fails.
It is intentionally separate from the passing regression suite until pyib can
compile Rich. These examples do not replace Rich's upstream test suite.
"""
import concurrent.futures
import importlib.metadata
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PYIB = ROOT / "target/release/pyib"
ARTIFACTS = ROOT / "tests/.pyib_artifacts/rich_native"
CONSOLE = (
    'from rich.console import Console\n'
    'console = Console(width=60, force_terminal=True, color_system="standard", '
    'record=True, highlight=False)\n'
)
CASES = {
    "print": 'from rich import print\nprint("[green]hello[/green]")\n',
    "console": CONSOLE + 'console.print("[bold green]hello[/bold green]")\n',
    "text": CONSOLE + 'from rich.text import Text\nconsole.print(Text("hello 世界", style="bold"))\n',
    "style": CONSOLE + 'from rich.style import Style\nconsole.print("hello", style=Style(color="red", bold=True))\n',
    "table": CONSOLE + 'from rich.table import Table\nt = Table("Name", "Value")\nt.add_row("hello", "42")\nconsole.print(t)\n',
    "panel": CONSOLE + 'from rich.panel import Panel\nconsole.print(Panel("hello", title="Title"))\n',
    "tree": CONSOLE + 'from rich.tree import Tree\nt = Tree("root")\nt.add("child")\nconsole.print(t)\n',
    "columns": CONSOLE + 'from rich.columns import Columns\nconsole.print(Columns(["one", "two"], equal=True))\n',
    "layout": CONSOLE + 'from rich.layout import Layout\nx = Layout("hello", size=3)\nconsole.print(x, height=3)\n',
    "markdown": CONSOLE + 'from rich.markdown import Markdown\nconsole.print(Markdown("# Title\\n\\n**hello** `world`"))\n',
    "syntax": CONSOLE + 'from rich.syntax import Syntax\nconsole.print(Syntax("print(42)", "python", line_numbers=True))\n',
    "json": CONSOLE + 'from rich.json import JSON\nconsole.print(JSON.from_data({"hello": [1, True, None]}))\n',
    "pretty": CONSOLE + 'from rich.pretty import Pretty\nconsole.print(Pretty({"hello": [1, 2, 3]}))\n',
    "inspect": CONSOLE + 'from rich import inspect\ninspect([1, 2], console=console, methods=False, docs=False)\n',
    "progress": CONSOLE + (
        'from rich.progress import Progress, TextColumn, BarColumn, TaskProgressColumn\n'
        'p = Progress(TextColumn("{task.description}"), BarColumn(bar_width=10), '
        'TaskProgressColumn(), console=console, auto_refresh=False)\n'
        'p.add_task("work", total=10, completed=5)\nconsole.print(p)\n'
    ),
    "live": CONSOLE + 'from rich.live import Live\nwith Live("hello", console=console, auto_refresh=False, transient=True) as live:\n live.update("done", refresh=True)\n',
    "prompt": CONSOLE + 'from rich.prompt import Confirm\nprint(Confirm.ask("Continue", console=console, default=True))\n',
    "logging": CONSOLE + 'import logging\nfrom rich.logging import RichHandler\nh = RichHandler(console=console, show_time=False, show_path=False)\nlog = logging.getLogger("example")\nlog.addHandler(h)\nlog.warning("hello")\n',
    "traceback": CONSOLE + 'from rich.traceback import Traceback\ntry:\n 1 / 0\nexcept ZeroDivisionError as error:\n console.print(Traceback.from_exception(type(error), error, error.__traceback__, width=60))\n',
    "export_html": CONSOLE + 'console.print("[green]hello[/green]")\nhtml = console.export_html()\nprint("hello" in html, "<html>" in html)\n',
    "export_svg": CONSOLE + 'console.print("hello")\nsvg = console.export_svg(unique_id="rich-test")\nprint("<svg" in svg, "hello" in svg)\n',
    "rule": CONSOLE + 'console.rule("Title")\n',
    "spinner": CONSOLE + 'from rich.spinner import Spinner\nconsole.print(Spinner("dots", text="working").render(0.0))\n',
}


def run(command, env):
    try:
        proc = subprocess.run(command, cwd=ROOT, env=env, input=b"\n", capture_output=True, timeout=60)
        return {"code": proc.returncode, "stdout": proc.stdout.decode("utf-8", "replace"),
                "stderr": proc.stderr.decode("utf-8", "replace")}
    except subprocess.TimeoutExpired:
        return {"code": None, "stdout": "", "stderr": "timed out after 60s"}


def audit_case(item):
    name, source = item
    # Case names such as json, inspect, logging and traceback must not shadow
    # the standard library used by Rich or contaminate neighboring cases.
    folder = ARTIFACTS / name
    folder.mkdir(exist_ok=True)
    script = folder / "program.py"
    script.write_text(source, encoding="utf-8")
    env = dict(os.environ, PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable)
    env.pop("PYIB_PACKAGE_PATH", None)
    reference = run([sys.executable, str(script)], env)
    result = {"case": name, "reference": reference, "native": {}}
    for mode in ("jit", "aot"):
        binary = folder / "program.out"
        command = [str(PYIB), "--jit", str(script)] if mode == "jit" else [str(PYIB), str(script), str(binary)]
        actual = run(command, env)
        if mode == "aot" and actual["code"] == 0:
            standalone = dict(env, PATH="/nonexistent", PYIB_PYTHON="/nonexistent")
            actual = run([str(binary)], standalone)
        result["native"][mode] = {"pass": reference["code"] == 0 and actual == reference, **actual}
    return result


def main():
    try:
        version = importlib.metadata.version("rich")
    except importlib.metadata.PackageNotFoundError:
        print("Install Rich into the build-time Python environment to run this audit.", file=sys.stderr)
        return 2
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(audit_case, CASES.items()))
    report = {"rich_version": version, "python": sys.version, "cases": results}
    path = ARTIFACTS / "results.json"
    path.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    failures = 0
    for result in results:
        modes = " ".join(mode + "=" + ("PASS" if outcome["pass"] else "FAIL")
                         for mode, outcome in result["native"].items())
        failures += sum(not outcome["pass"] for outcome in result["native"].values())
        print(result["case"] + ": " + modes)
        if result["reference"]["code"] != 0:
            print("  reference failed: " + result["reference"]["stderr"].strip())
    print("Rich %s: %d/%d native checks passed; report: %s" % (
        version, 2 * len(results) - failures, 2 * len(results), path))
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
