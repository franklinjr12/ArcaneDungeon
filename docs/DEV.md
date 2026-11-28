# ArcaneDungeon — M0–M4 Developer Guide

- **Engine pin:** Godot 4.7.1.stable (official), GL Compatibility renderer. Pinned by owner decision (Franklin, AD-010).
- **Entry scene:** `res://scenes/main.tscn`; launcher buttons open `res://scenes/sandbox.tscn` (interactive M1 prototype) and `res://scenes/arena.tscn` (M2 playable combat arena) and `res://scenes/run.tscn` (M3 short vertical slice).
- **Input actions:** WASD/arrows, Space dodge, left/right mouse cast. M1 Sandbox uses WASD only as a debug caster-positioning aid, with left/right mouse casting two spell slots. M2 Combat Arena uses the shared M1 runner plus directional dodge, HUD and three enemy archetypes. See `docs/M2_combat.md`, `docs/M3_vertical_slice.md` and `docs/M4_validation.md`.
- **Art:** primitive UI elements only; follow `docs/art_direction.md` and the PNG reference before any explicitly assigned asset generation.

## Local commands

Studio rule: there is no CI. All checks run locally. Run the validation wrapper before every commit.

Run from repository root with `godot` on PATH or full path to the installed Godot binary.

```sh
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure
godot --path . --scene res://scenes/main.tscn
```

Full validation (Linux):

```sh
python3 scripts/validate_godot.py --godot /usr/local/bin/godot
```

The intentional-failure command **must exit nonzero**, proving the test runner detects a failure. The Python validation wrapper also scans Godot output for parser/runtime errors (because Godot may exit zero despite script errors), checks launcher navigation and verifies the negative test. The deterministic suite also includes M3 room sequencing, save validation, reward/shop/editor semantics, boss telegraphs, real-command full-route replay and UI scene smoke. The full M3 route uses `tests/m3_run_driver.gd` under seed `20261022`. The deterministic suite includes M1 target, status, manifestation, event, trigger, loadout and edge-case tests. The scene smokes exercise Water → Wet → Lightning through the M1 sandbox and casting/dodge/pause/retry through M2 combat. The M2 deterministic baseline is fixed in `tests/fixtures/m2_baseline_v1.json`. Full workflow: `docs/M1_magic_sandbox.md`. The M0 suite deterministically discovers `res://tests/test_*.gd` and validates bundled JSON fixtures.

Full validation wrapper: `python3 scripts/validate_godot.py --godot /path/to/godot`. Each stage has a timeout of 600 s for editor import and 300 s for other stages; `--timeout SECONDS` (or env `AD_VALIDATE_TIMEOUT`) overrides it for all stages, with the flag taking precedence. A stage that exceeds its timeout fails with a `timeout` message and a nonzero exit, and each stage prints its elapsed time. Output is compact by default: one line per stage (label, PASS/FAIL, exit code, `engine_errors` count, elapsed), with no Godot logs for passing stages. If any stage fails, a final `FAILURES` section lists every failed stage with its reason (timeout, exit code, engine error lines, or a missing success marker such as `TEST SUMMARY` or the expected `M3 UI PASS:` count, shown as expected vs actual), plus only its relevant log lines (capped per stage) and the last ~30 lines. If everything passes, the final line is `ALL N STAGES PASSED`. `--verbose` (or `-v`) restores the full per-stage logs and lists the test files/scripts each stage ran. Exit codes: 0 all pass, 1 any stage failed, 2 bad environment; `--godot`, `--timeout` and `AD_VALIDATE_TIMEOUT` are unchanged. On a fresh clone or worktree (no complete `.godot/` cache) the wrapper first runs `godot --headless --path . --import` automatically, using the same 600 s default and the same `--timeout`/`AD_VALIDATE_TIMEOUT` override, and prints its elapsed time; no manual import step is needed before the wrapper, and it skips the import when the cache is present. Running `tests/run_tests.gd` directly, without the wrapper, on a fresh checkout still needs `godot --headless --path . --import` once first.

Exports (after user configures and installs suitable export templates/presets; none required for M0):

```sh
godot --headless --path . --export-debug "Windows Desktop" build/ArcaneDungeon.exe
godot --headless --path . --export-release "Linux/X11" build/ArcaneDungeon.x86_64
```

These export commands require corresponding presets and templates and are examples only; do **not** claim exports currently pass.

## Code directories

`scenes/` launcher, M1 sandbox, M2 arena and M0 placeholder legacy scenes; `ui/` launcher plus M1 sandbox controls and primitive debug canvas; `game/core/` clock and diagnostics; `magic/data/` immutable rune data + budget knobs; `magic/compile/` codec, registry, validation and compilation; `magic/runtime/` events and bounded queues; `debug/` opt-in trace; `tests/` headless runner, test scripts and golden fixtures. `combat/` now holds shared M1 target, health, status, and interaction logic; `world/` now contains M2 obstacle geometry; it does not implement M3 room progression.

## Reduce flash / reduce shake (AD-083)

`ui/reduce_motion.gd` is the single policy. "Reduce screen shake" (`screen_shake=false`) zeroes the hit camera shake in `combat_canvas.gd camera_offset()`. "Reduce flashes" (`reduce_flashes`, or the arena F4 session flag) removes the full-screen hit overlay and the room-transition veil, replaces the player hit sprite flash with a steady tint, and freezes the `hit.spark`, `reaction.arc` and `boss.phase` fx into a constant translucent tint (0 Hz, under the 3 Hz limit). `telegraph.*` fx are never altered. The shake amplitude (3 px peak) is [PROPOSED FOR PROTOTYPE].

## Debugging

Runtime navigation failures are appended to `user://arcane_errors.log` and printed to stderr. `DebugTrace` stores normalized typed events and can export JSON; disable it without modifying simulation.

For opt-in test logs, M4 stress profiling, human-test deferral and owner gate see `docs/M4_validation.md`. The CLI validation wrapper includes the 40-target stress probe; normal-room rendered FPS still requires owner-approved hardware. Refer to `docs/architecture/magic_contract_v1.md` and `docs/backlog_v1.md` for shared semantics and acceptance tests.
