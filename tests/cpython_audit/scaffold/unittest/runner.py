"""Structured per-test execution driver for the pyib unittest scaffold.

Writes structured JSON results to the path in PYIB_AUDIT_RESULT_FILE (when set)
and brackets each test's stdout/stderr with a per-run nonce so the harness can
capture per-test output separately from runner bookkeeping and isolate runtime
traps without recompiling.
"""
import json
import os
import sys
from pathlib import Path

from .case import (
    SkipTest,
    _ExpectedFailure,
    _OutOfScopeSkip,
    _UnexpectedSuccess,
    _reset_impl_detail_guard,
)


def _write_marker(nonce, kind, test_id):
    if nonce:
        line = "\n__PYIB_AUDIT_" + kind + "_" + nonce + " " + test_id + "__\n"
        sys.stdout.write(line)
        sys.stdout.flush()
        sys.stderr.write(line)
        sys.stderr.flush()


def _append_result(result_path, record):
    if not result_path:
        return
    p = Path(result_path)
    with p.open("a") as f:
        f.write(json.dumps(record) + "\n")


def _parse_selected_ids():
    selected = []
    i = 1
    args = sys.argv
    while i < len(args):
        arg = args[i]
        if arg != "--":
            selected.append(arg)
        i += 1
    return selected


def _noop():
    pass


def _run_driver(entries, set_up_module=_noop, tear_down_module=_noop):
    """Execute selected test entries from a compiled whole-module binary.

    Each entry is a 6-tuple:
      (test_id, cls_name, set_up_cls, tear_down_cls, factory, invoker)
    """
    selected = _parse_selected_ids()
    selected_set = {}
    for item in selected:
        selected_set[item] = True

    nonce = os.environ.get("PYIB_AUDIT_NONCE", "")
    result_path = os.environ.get("PYIB_AUDIT_RESULT_FILE", "")

    to_run = []
    for entry in entries:
        tid = entry[0]
        if len(selected) == 0 or tid in selected_set:
            to_run.append(entry)

    if len(to_run) == 0:
        return 0

    module_setup_error = None
    try:
        set_up_module()
    except _OutOfScopeSkip as exc:
        for entry in to_run:
            _append_result(
                result_path,
                {"id": entry[0], "outcome": "out_of_scope", "detail": str(exc)},
            )
        return 0
    except SkipTest as exc:
        for entry in to_run:
            _append_result(
                result_path,
                {"id": entry[0], "outcome": "skip", "detail": str(exc)},
            )
        return 0
    except Exception as exc:
        module_setup_error = str(exc)

    if module_setup_error is not None:
        for entry in to_run:
            _append_result(
                result_path,
                {"id": entry[0], "outcome": "error", "detail": module_setup_error},
            )
        return 1

    had_failure = False
    active_cls_name = ""
    active_tear_down_cls = _noop
    cls_setup_status = "ok"
    cls_setup_detail = ""

    idx = 0
    while idx < len(to_run):
        entry = to_run[idx]
        tid = entry[0]
        cls_name = entry[1]
        set_up_cls = entry[2]
        tear_down_cls = entry[3]
        factory = entry[4]
        invoker = entry[5]

        if cls_name != active_cls_name:
            if active_cls_name != "" and cls_setup_status == "ok":
                try:
                    active_tear_down_cls()
                except Exception:
                    had_failure = True
            active_cls_name = cls_name
            active_tear_down_cls = tear_down_cls
            cls_setup_status = "ok"
            cls_setup_detail = ""
            try:
                set_up_cls()
            except _OutOfScopeSkip as exc:
                cls_setup_status = "out_of_scope"
                cls_setup_detail = str(exc)
            except SkipTest as exc:
                cls_setup_status = "skip"
                cls_setup_detail = str(exc)
            except Exception as exc:
                cls_setup_status = "error"
                cls_setup_detail = str(exc)

        _write_marker(nonce, "START", tid)
        _reset_impl_detail_guard()
        outcome = "pass"
        detail = ""

        if cls_setup_status != "ok":
            outcome = cls_setup_status
            detail = cls_setup_detail
            if outcome == "error":
                had_failure = True
        else:
            case = None
            setup_ok = False
            try:
                case = factory()
                case.setUp()
                setup_ok = True
            except _OutOfScopeSkip as exc:
                outcome = "out_of_scope"
                detail = str(exc)
            except SkipTest as exc:
                outcome = "skip"
                detail = str(exc)
            except AssertionError as exc:
                outcome = "fail"
                detail = str(exc)
                had_failure = True
            except Exception as exc:
                outcome = "error"
                detail = str(exc)
                had_failure = True

            if setup_ok:
                try:
                    invoker(case)
                except _OutOfScopeSkip as exc:
                    outcome = "out_of_scope"
                    detail = str(exc)
                except SkipTest as exc:
                    outcome = "skip"
                    detail = str(exc)
                except _ExpectedFailure:
                    outcome = "expected_failure"
                except _UnexpectedSuccess:
                    outcome = "unexpected_success"
                    had_failure = True
                except AssertionError as exc:
                    outcome = "fail"
                    detail = str(exc)
                    had_failure = True
                except Exception as exc:
                    outcome = "error"
                    detail = str(exc)
                    had_failure = True

                try:
                    case.tearDown()
                except Exception as exc:
                    if outcome == "pass":
                        outcome = "error"
                        detail = str(exc)
                        had_failure = True

            if case is not None:
                try:
                    case.doCleanups()
                except Exception as exc:
                    if outcome == "pass":
                        outcome = "error"
                        detail = str(exc)
                        had_failure = True

        _write_marker(nonce, "END", tid)
        _append_result(result_path, {"id": tid, "outcome": outcome, "detail": detail})
        idx += 1

    if active_cls_name != "" and cls_setup_status == "ok":
        try:
            active_tear_down_cls()
        except Exception:
            had_failure = True

    try:
        tear_down_module()
    except Exception:
        had_failure = True

    if had_failure:
        return 1
    return 0


def main(*args, **kwargs):
    return None
