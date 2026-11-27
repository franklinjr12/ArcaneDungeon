#!/usr/bin/env python3
"""AD-267: acceptance tests for scripts/validate_godot.py compact output. Uses a fake godot; stdlib unittest."""
import contextlib
import importlib.util
import io
import json
import os
import re
import stat
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent

LABELS = [
    "Editor import / parser",
    "Gameplay entry navigation",
    "M1 sandbox UI smoke",
    "M2 combat UI smoke",
    "M3 vertical slice UI smoke",
    "Deterministic test suite",
    "M4 40-target stress profile",
    "Negative failure probe",
]
SCRIPTS = ["navigation_smoke.gd", "sandbox_ui_smoke.gd", "combat_ui_smoke.gd", "run_ui_smoke.gd", "run_tests.gd", "m4_stress_probe.gd"]

FAKE_GODOT = r'''#!/usr/bin/env python3
import json, os, sys, time
argv = sys.argv[1:]
log = os.environ.get("FAKE_GODOT_LOG")
if log:
    with open(log, "a") as fh:
        fh.write(json.dumps(argv) + "\n")
if "--import" in argv or "--editor" in argv:
    sys.exit(0)
script = ""
if "--script" in argv:
    script = argv[argv.index("--script") + 1].rsplit("/", 1)[-1]
noise = os.environ.get("FAKE_GODOT_NOISE", "NOISE_LINE_XYZ")
for i in range(5):
    print(noise, i)
if "--self-test-failure" in argv:
    print("intentional failure probe")
    sys.exit(1)
if os.environ.get("FAKE_GODOT_SLEEP") == script:
    time.sleep(6)
fails = {}
for item in os.environ.get("FAKE_GODOT_FAIL", "").split(","):
    if item:
        name, _, rc = item.partition(":")
        fails[name] = int(rc or 0)
markers = {
    "sandbox_ui_smoke.gd": ("M1 UI PASS:", 12),
    "combat_ui_smoke.gd": ("M2 UI PASS:", 17),
    "run_ui_smoke.gd": ("M3 UI PASS:", 26),
    "navigation_smoke.gd": ("NAVIGATION PASS:", 4),
}
failing = script in fails
if failing:
    print("SCRIPT ERROR: boom")
    print("FAIL: test_foo")
    if os.environ.get("FAKE_GODOT_LONG"):
        for i in range(500):
            print("SCRIPT ERROR: spam", i)
if script in markers:
    text, count = markers[script]
    if failing and script == "run_ui_smoke.gd":
        count = 2
    for i in range(count):
        print(text, i)
elif script == "run_tests.gd" and not failing:
    print("TEST SUMMARY: 5 passed / 0 failed / 3 suites")
elif script == "m4_stress_probe.gd":
    print("M4_STRESS: ok")
sys.exit(fails.get(script, 0))
'''


def load_module():
    spec = importlib.util.spec_from_file_location("validate_godot_ad267", ROOT / "scripts" / "validate_godot.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class ValidateGodotCompactTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.fake = Path(self.tmp.name) / "fake_godot"
        self.fake.write_text(FAKE_GODOT)
        self.fake.chmod(0o755)
        self.log = Path(self.tmp.name) / "argv.log"
        self.mod = load_module()

    def run_validate(self, *flags, env=None):
        environ = {"FAKE_GODOT_LOG": str(self.log)}
        if "AD_VALIDATE_TIMEOUT" not in (env or {}):
            os.environ.pop("AD_VALIDATE_TIMEOUT", None)
        environ.update(env or {})
        buf = io.StringIO()
        with mock.patch.dict(os.environ, environ), mock.patch.object(self.mod, "needs_import", return_value=False), \
                mock.patch.object(sys, "argv", ["validate_godot.py", "--godot", str(self.fake), *flags]), \
                contextlib.redirect_stdout(buf):
            try:
                rc = self.mod.main()
            except SystemExit as exc:
                self.fail(f"validate_godot exited via SystemExit({exc.code}) for flags {flags}: {buf.getvalue()}")
        return rc, buf.getvalue()

    def failures_section(self, out):
        self.assertIn("FAILURES", out)
        return out[out.index("FAILURES"):]

    def test_ad_267_a_default_output_is_compact_one_line_per_stage(self):
        rc, out = self.run_validate()
        self.assertEqual(rc, 0)
        lines = out.splitlines()
        for label in LABELS:
            hits = [l for l in lines if l.startswith(f"{label}: PASS") and "exit=" in l]
            self.assertEqual(len(hits), 1, f"{label}: {out}")
            self.assertIn("engine_errors=", hits[0])
            self.assertIn("elapsed=", hits[0])
        self.assertNotIn("NOISE_LINE_XYZ", out)
        self.assertLess(len(lines), 30, out)

    def test_ad_267_b_failures_section_lists_every_failed_stage(self):
        rc, out = self.run_validate(env={"FAKE_GODOT_FAIL": "run_ui_smoke.gd:0,run_tests.gd:1"})
        self.assertEqual(rc, 1)
        section = self.failures_section(out)
        self.assertIn("M3 vertical slice UI smoke", section)
        self.assertIn("Deterministic test suite", section)
        self.assertIn("M3 UI PASS", section)
        self.assertRegex(section, r"(?is)expected\D*26\D.*?(actual|got|found)\D*2\b")
        self.assertIn("TEST SUMMARY", section)
        self.assertIn("SCRIPT ERROR: boom", section)
        self.assertIn("FAIL: test_foo", section)
        self.assertNotIn("ALL 8 STAGES PASSED", out)
        rc, out = self.run_validate()
        self.assertEqual(rc, 0)
        self.assertEqual([l for l in out.splitlines() if "ALL 8 STAGES PASSED" in l], ["ALL 8 STAGES PASSED"])
        self.assertNotIn("FAILURES", out)

    def test_ad_267_b_failures_log_excerpt_is_capped(self):
        rc, out = self.run_validate(env={"FAKE_GODOT_FAIL": "run_tests.gd:1", "FAKE_GODOT_LONG": "1"})
        self.assertEqual(rc, 1)
        section = self.failures_section(out)
        self.assertIn("SCRIPT ERROR", section)
        self.assertLess(len(section.splitlines()), 80, section)
        self.assertLess(len(out.splitlines()), 110)

    def test_ad_267_b_timeout_reason(self):
        rc, out = self.run_validate("--timeout", "2", env={"FAKE_GODOT_SLEEP": "run_tests.gd"})
        self.assertEqual(rc, 1)
        section = self.failures_section(out)
        self.assertIn("Deterministic test suite", section)
        self.assertRegex(section, r"(?i)timeout|timed out")

    def test_ad_267_c_verbose_restores_full_logs(self):
        _, default_out = self.run_validate()
        for name in ("run_tests.gd", "navigation_smoke.gd"):
            self.assertNotIn(name, default_out)
        for flag in ("--verbose", "-v"):
            rc, out = self.run_validate(flag)
            self.assertEqual(rc, 0)
            self.assertIn("NOISE_LINE_XYZ", out, flag)
            for name in ("run_tests.gd", "navigation_smoke.gd"):
                self.assertIn(name, out, flag)

    def test_ad_267_d_exit_codes_and_options_unchanged(self):
        self.assertEqual(self.run_validate()[0], 0)
        self.assertEqual(self.run_validate(env={"FAKE_GODOT_FAIL": "navigation_smoke.gd:1"})[0], 1)
        self.assertEqual(self.run_validate(env={"AD_VALIDATE_TIMEOUT": "abc"})[0], 2)
        self.assertEqual(self.run_validate("--timeout", "5", env={"AD_VALIDATE_TIMEOUT": "abc"})[0], 0)
        rc, out = self.run_validate(env={"AD_VALIDATE_TIMEOUT": "2", "FAKE_GODOT_SLEEP": "run_ui_smoke.gd"})
        self.assertEqual(rc, 1)
        self.assertRegex(self.failures_section(out), r"(?i)timeout|timed out")
        self.log.unlink(missing_ok=True)
        self.assertEqual(self.run_validate()[0], 0)
        calls = [json.loads(l) for l in self.log.read_text().splitlines()]
        base = ["--headless", "--path", str(self.mod.PROJECT)]
        self.assertEqual(calls, [
            base + ["--editor", "--quit"],
            base + ["--script", "res://tests/navigation_smoke.gd"],
            base + ["--script", "res://tests/sandbox_ui_smoke.gd"],
            base + ["--script", "res://tests/combat_ui_smoke.gd"],
            base + ["--script", "res://tests/run_ui_smoke.gd"],
            base + ["--script", "res://tests/run_tests.gd"],
            base + ["--script", "res://tests/m4_stress_probe.gd"],
            base + ["--script", "res://tests/run_tests.gd", "--", "--self-test-failure"],
        ])

    def test_ad_267_e_negative_probe_pass_and_not_in_failures(self):
        rc, out = self.run_validate()
        self.assertEqual(rc, 0)
        probe = [l for l in out.splitlines() if "Negative failure probe" in l]
        self.assertTrue(probe and all("FAIL" not in l.replace("failure", "") for l in probe), out)
        self.assertIn("ALL 8 STAGES PASSED", out)
        rc, out = self.run_validate(env={"FAKE_GODOT_FAIL": "run_ui_smoke.gd:1"})
        self.assertEqual(rc, 1)
        self.assertIn("FAILURES", out)
        self.assertNotIn("Negative failure probe", self.failures_section(out))


if __name__ == "__main__":
    unittest.main()
