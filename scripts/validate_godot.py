#!/usr/bin/env python3
"""Verify Godot M0-M4 from a clean checkout and fail on engine errors.

Godot's CLI can exit 0 even when a GDScript dependency emits SCRIPT ERROR.
Use this wrapper in CI and locally; do not trust the process code alone.

Default output is compact: one line per stage plus a final FAILURES section (reasons and
relevant log lines of failed stages) or a single "ALL N STAGES PASSED" line. Pass -v/--verbose
for the full Godot log and the scripts run for every stage.
"""
import argparse
import dataclasses
import os
import pathlib
import re
import subprocess
import sys
import time

PROJECT = pathlib.Path(__file__).resolve().parents[1]
ENGINE_FAILURE = re.compile(r"(?m)^(?:SCRIPT ERROR:|ERROR:|WARNING:)")
SUCCESS_SUMMARY = re.compile(r"TEST SUMMARY: [0-9]+ passed / 0 failed / [1-9][0-9]* suites")


def _text(value: bytes | str | None) -> str:
    if value is None:
        return ""
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    return value


def needs_import() -> bool:
    # Both markers: a partial or interrupted cache can have .godot/ without the class cache.
    return not (PROJECT / ".godot" / "imported").is_dir() or not (PROJECT / ".godot" / "global_script_class_cache.cfg").is_file()


@dataclasses.dataclass
class StageResult:
    label: str
    okay: bool
    negative: bool = False
    returncode: int | None = None
    engine_errors: list[str] = dataclasses.field(default_factory=list)
    elapsed: float = 0.0
    timed_out: bool = False
    reasons: list[str] = dataclasses.field(default_factory=list)
    log: str = ""
    scripts: list[str] = dataclasses.field(default_factory=list)


def stage_scripts(args: list[str]) -> list[str]:
    # Test files/scripts a stage runs: the res:// script, plus the suite files run_tests.gd discovers.
    found = [a for a in args if a.startswith("res://")]
    if any(a.endswith("run_tests.gd") for a in found):
        found += [f"res://tests/{p.name}" for p in sorted((PROJECT / "tests").glob("test_*.gd"))]
    return found


def summary_line(res: StageResult) -> str:
    if res.timed_out:
        return f"{res.label}: FAIL ({res.reasons[0]}, elapsed={res.elapsed:.1f}s)"
    state = "PASS" if res.okay else "FAIL"
    return f"{res.label}: {state} (exit={res.returncode}, engine_errors={len(res.engine_errors)}, elapsed={res.elapsed:.1f}s)"


def check(godot: str, label: str, args: list[str], timeout: float, should_fail: bool = False, verbose: bool = False) -> StageResult:
    cmd = [godot, "--headless", "--path", str(PROJECT), *args]
    res = StageResult(label, False, negative=should_fail, scripts=stage_scripts(args))
    if verbose:
        print(f"\n--- {label} ---", flush=True)
        print("scripts: " + (", ".join(res.scripts) or "(none)"), flush=True)
    start = time.monotonic()
    try:
        proc = subprocess.run(cmd, cwd=PROJECT, capture_output=True, text=True, errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        res.elapsed = time.monotonic() - start
        res.timed_out = True
        res.log = _text(exc.stdout) + "\n" + _text(exc.stderr)
        res.reasons.append(f"timeout after {timeout:g}s")
        if verbose:
            print(res.log, flush=True)
        print(summary_line(res), flush=True)
        return res
    res.elapsed = time.monotonic() - start
    res.returncode = proc.returncode
    combined = proc.stdout + "\n" + proc.stderr
    res.log = combined
    if verbose:
        print(combined, flush=True)
    engine_errors = [m.group(0) for m in re.finditer(r"(?m)^(?:SCRIPT ERROR:|ERROR:|WARNING:).*$", combined)]
    res.engine_errors = engine_errors
    joined = " ".join(args)
    if should_fail:
        okay = proc.returncode != 0 and "intentional failure probe" in combined
        if not okay:
            res.reasons.append("negative probe did not fail as intended")
    else:
        okay = proc.returncode == 0 and not engine_errors
        if proc.returncode != 0:
            res.reasons.append(f"exit code {proc.returncode}")
        if engine_errors:
            res.reasons.append(f"engine errors: {len(engine_errors)}")
            res.reasons += [f"  {line}" for line in engine_errors[:3]]
        if "--import" in args:
            # First-time import can print benign ERROR/WARNING lines while building the cache.
            okay = proc.returncode == 0 and not needs_import()
            if proc.returncode == 0 and not okay:
                res.reasons.append("import cache (.godot/imported, global_script_class_cache.cfg) still missing")
        if "run_tests.gd" in joined:
            found = bool(SUCCESS_SUMMARY.search(combined))
            okay = okay and found
            if not found:
                res.reasons.append("missing success marker 'TEST SUMMARY: N passed / 0 failed / >=1 suites'")
        if "m4_stress_probe.gd" in joined:
            found = "M4_STRESS:" in combined
            okay = okay and found
            if not found:
                res.reasons.append('missing success marker "M4_STRESS:"')
        for script, marker, need, exact in (
            ("sandbox_ui_smoke.gd", "M1 UI PASS:", 12, False),
            ("run_ui_smoke.gd", "M3 UI PASS:", 26, False),
            ("combat_ui_smoke.gd", "M2 UI PASS:", 17, False),
            ("navigation_smoke.gd", "NAVIGATION PASS:", 4, True),
        ):
            if script in joined:
                got = combined.count(marker)
                good = got == need if exact else got >= need
                okay = okay and good
                if not good:
                    res.reasons.append(f'expected {"==" if exact else ">="}{need} "{marker}" lines, got {got}')
    res.okay = okay
    print(summary_line(res), flush=True)
    if not verbose:
        # Tests may emit "ACCEPT AD-nnn ..." lines for passed acceptance groups; keep them visible.
        for line in combined.splitlines():
            if line.startswith("ACCEPT AD-") and "FAIL" not in line:
                print("  " + line, flush=True)
    return res


def log_excerpt(log: str, max_relevant: int = 40, tail: int = 30) -> list[str]:
    lines = log.splitlines()
    tail_lines = lines[-tail:] if tail else []
    tail_start = len(lines) - len(tail_lines)
    relevant = [l for l in lines[:tail_start] if ENGINE_FAILURE.match(l) or "FAIL" in l]
    out = list(dict.fromkeys(relevant[:max_relevant]))
    omitted = len(lines) - len(out) - len(tail_lines)
    if omitted > 0:
        out.append(f"... {omitted} more lines omitted")
    return out + tail_lines


def print_summary(results: list[StageResult]) -> None:
    failed = [r for r in results if not r.okay]
    if not failed:
        print(f"ALL {len(results)} STAGES PASSED", flush=True)
        return
    print(f"\n=== FAILURES ({len(failed)} of {len(results)} stages) ===", flush=True)
    for res in failed:
        print(f"\n--- {res.label}: FAIL ---", flush=True)
        print("reason: " + ("; ".join(r.strip() if i == 0 else r for i, r in enumerate(res.reasons)) or "unknown"), flush=True)
        print("log excerpt:", flush=True)
        for line in log_excerpt(res.log):
            print("  " + line, flush=True)


def ensure_imported(godot: str, timeout: float, verbose: bool = False) -> StageResult | None:
    if not needs_import():
        print("Asset import: skipped (.godot/ cache present)", flush=True)
        return None
    return check(godot, "Asset import (fresh checkout)", ["--import"], timeout, verbose=verbose)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot", help="Godot console binary/executable")
    parser.add_argument(
        "--timeout",
        type=float,
        default=None,
        help="per-stage timeout in seconds for every stage; overrides env AD_VALIDATE_TIMEOUT "
        "(default: 600 for editor import, 300 for other stages)",
    )
    parser.add_argument("-v", "--verbose", action="store_true", help="print the full log and scripts run for every stage")
    args = parser.parse_args()
    override = args.timeout
    if override is None and os.environ.get("AD_VALIDATE_TIMEOUT"):
        try:
            override = float(os.environ["AD_VALIDATE_TIMEOUT"])
        except ValueError:
            print(f"error: AD_VALIDATE_TIMEOUT must be a number of seconds, got {os.environ['AD_VALIDATE_TIMEOUT']!r}", flush=True)
            return 2
    results: list[StageResult] = []
    imported = ensure_imported(args.godot, override if override is not None else 600, args.verbose)
    if imported is not None:
        results.append(imported)
        if not imported.okay:
            print_summary(results)
            return 1
    stages = [
        ("Editor import / parser", ["--editor", "--quit"], False, 600),
        ("Gameplay entry navigation", ["--script", "res://tests/navigation_smoke.gd"], False, 300),
        ("M1 sandbox UI smoke", ["--script", "res://tests/sandbox_ui_smoke.gd"], False, 300),
        ("M2 combat UI smoke", ["--script", "res://tests/combat_ui_smoke.gd"], False, 300),
        ("M3 vertical slice UI smoke", ["--script", "res://tests/run_ui_smoke.gd"], False, 300),
        ("Deterministic test suite", ["--script", "res://tests/run_tests.gd"], False, 300),
        ("M4 40-target stress profile", ["--script", "res://tests/m4_stress_probe.gd"], False, 300),
        ("Negative failure probe", ["--script", "res://tests/run_tests.gd", "--", "--self-test-failure"], True, 300),
    ]
    for label, argv, negative, stage_timeout in stages:
        timeout = override if override is not None else stage_timeout
        results.append(check(args.godot, label, argv, timeout, negative, args.verbose))
    print_summary(results)
    return 0 if all(r.okay for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())
