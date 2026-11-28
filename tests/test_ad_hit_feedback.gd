extends SceneTree
## AD-273: hit feedback pass (hit stop, shake, flash) inside the feel grid; values in data; reduce motion disables shake + hit stop.
const TestContext = preload("res://tests/test_context.gd")
## Untyped on purpose: calls to not-yet-existing statics must fail by assertion, not parse error.
var RM = load("res://ui/reduce_motion.gd")
const SettingsData = preload("res://game/core/settings.gd")
const TUNING := "res://combat/combat_tuning_v1.json"
const KEYS := ["hit_stop_ms_normal", "hit_stop_ms_kill", "shake_ms_big", "shake_ms_kill", "big_hit_damage", "flash_ms", "flash_max_per_sec", "shake_px"]

func _initialize() -> void:
	var t := TestContext.new()
	run(t)
	print("TEST SUMMARY: %d passed / %d failed" % [t.passed, t.failed])
	for failure in t.failures:
		printerr("FAILED: ", failure)
	if t.failed == 0:
		print("PASS")
	quit(1 if t.failed > 0 else 0)

func run(t) -> void:
	test_ad_273_a_values_in_band(t)
	test_ad_273_b_data_driven_and_reduce_motion(t)
	test_ad_273_c_test_covers_rules(t)

func _rm_has(name: String) -> bool:
	for m in RM.get_script_method_list():
		if m["name"] == name:
			return true
	return false

func _feel(t, who: String) -> Dictionary:
	var tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING))
	t.check(tuning is Dictionary and tuning.has("feel"), "AD-273 %s: tuning has top-level 'feel' block" % who)
	if not (tuning is Dictionary and tuning.has("feel")):
		return {}
	var feel: Dictionary = tuning["feel"]
	t.check(feel.has("hit_feedback"), "AD-273 %s: feel.hit_feedback block exists" % who)
	if not feel.has("hit_feedback"):
		return {}
	var hf: Dictionary = feel["hit_feedback"]
	for k in KEYS:
		t.check(hf.has(k), "AD-273 %s: hit_feedback has key %s" % [who, k])
	return hf

func test_ad_273_a_values_in_band(t) -> void:
	var hf := _feel(t, "test_ad_273_a_values_in_band")
	if hf.is_empty() or not hf.has_all(KEYS):
		t.check(false, "AD-273 test_ad_273_a_values_in_band: hit_feedback data incomplete, cannot check bands")
	else:
		var n := int(hf["hit_stop_ms_normal"])
		var k := int(hf["hit_stop_ms_kill"])
		t.check(n >= 50 and n <= 100, "AD-273 test_ad_273_a_values_in_band: hit_stop_ms_normal %d in 50..100" % n)
		t.check(k <= 130 and k >= n, "AD-273 test_ad_273_a_values_in_band: hit_stop_ms_kill %d in normal..130" % k)
		for key in ["shake_ms_big", "shake_ms_kill"]:
			var s := int(hf[key])
			t.check(s >= 200 and s <= 500, "AD-273 test_ad_273_a_values_in_band: %s %d in 200..500" % [key, s])
		t.check(int(hf["flash_ms"]) <= 100, "AD-273 test_ad_273_a_values_in_band: flash_ms <= 100")
		t.check(int(hf["flash_max_per_sec"]) <= 3 and int(hf["flash_max_per_sec"]) >= 1, "AD-273 test_ad_273_a_values_in_band: flash_max_per_sec in 1..3")
	t.check(_rm_has("hit_feedback"), "AD-273 test_ad_273_a_values_in_band: RM.hit_feedback exists")
	if _rm_has("hit_feedback") and hf.has_all(KEYS):
		var s = SettingsData.new()
		var big := float(hf["big_hit_damage"])
		var normal: Dictionary = RM.hit_feedback(hf, 0.0, false, s, null)
		t.check(int(normal["hit_stop_ms"]) >= 50 and int(normal["hit_stop_ms"]) <= 100, "AD-273 test_ad_273_a_values_in_band: normal hit stop 50..100")
		t.equal(int(normal["shake_ms"]), 0, "AD-273 test_ad_273_a_values_in_band: normal hit no shake")
		var kill: Dictionary = RM.hit_feedback(hf, 0.0, true, s, null)
		t.check(int(kill["hit_stop_ms"]) <= 130 and int(kill["hit_stop_ms"]) > 0, "AD-273 test_ad_273_a_values_in_band: kill hit stop <= 130")
		t.check(int(kill["shake_ms"]) >= 200 and int(kill["shake_ms"]) <= 500, "AD-273 test_ad_273_a_values_in_band: kill shake 200..500")
		var bigh: Dictionary = RM.hit_feedback(hf, big, false, s, null)
		t.check(int(bigh["shake_ms"]) >= 200 and int(bigh["shake_ms"]) <= 500, "AD-273 test_ad_273_a_values_in_band: big hit shake 200..500")
	t.check(_rm_has("flash_allowed"), "AD-273 test_ad_273_a_values_in_band: RM.flash_allowed exists")
	if _rm_has("flash_allowed") and hf.has_all(KEYS):
		var cap := int(hf["flash_max_per_sec"])
		t.check(RM.flash_allowed(hf, [], 100), "AD-273 test_ad_273_a_values_in_band: flash allowed with no history")
		var ticks := []
		for i in cap:
			ticks.append(100 + i)
		t.check(not RM.flash_allowed(hf, ticks, 120), "AD-273 test_ad_273_a_values_in_band: flash blocked at cap within 60 ticks")
		t.check(RM.flash_allowed(hf, ticks, 100 + 60), "AD-273 test_ad_273_a_values_in_band: flash allowed once oldest >= 60 ticks old")

func test_ad_273_b_data_driven_and_reduce_motion(t) -> void:
	var hf := _feel(t, "test_ad_273_b_data_driven_and_reduce_motion")
	t.check(_rm_has("hit_feedback"), "AD-273 test_ad_273_b_data_driven_and_reduce_motion: RM.hit_feedback exists")
	t.check(_rm_has("motion_reduced"), "AD-273 test_ad_273_b_data_driven_and_reduce_motion: RM.motion_reduced exists")
	if not _rm_has("hit_feedback") or not hf.has_all(KEYS):
		t.check(false, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: cannot run data-driven checks yet")
		return
	var s = SettingsData.new()
	var mod: Dictionary = hf.duplicate()
	mod["hit_stop_ms_normal"] = 77
	mod["hit_stop_ms_kill"] = 111
	mod["shake_ms_kill"] = 333
	mod["shake_ms_big"] = 444
	mod["big_hit_damage"] = 5.0
	t.equal(int(RM.hit_feedback(mod, 1.0, false, s, null)["hit_stop_ms"]), 77, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: normal hit stop follows data")
	t.equal(int(RM.hit_feedback(mod, 1.0, true, s, null)["hit_stop_ms"]), 111, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: kill hit stop follows data")
	t.equal(int(RM.hit_feedback(mod, 1.0, true, s, null)["shake_ms"]), 333, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: kill shake follows data")
	t.equal(int(RM.hit_feedback(mod, 5.0, false, s, null)["shake_ms"]), 444, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: big shake follows data")
	var d: Dictionary = RM.hit_feedback(hf, 0.0, false, s, null)
	t.check(int(d["hit_stop_ms"]) > 0, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: defaults give non-zero hit stop")
	t.check(int(RM.hit_feedback(hf, 0.0, true, s, null)["shake_ms"]) > 0, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: defaults give non-zero kill shake")
	for mode in ["screen_shake_off", "reduce_flashes_on"]:
		var r = SettingsData.new()
		if mode == "screen_shake_off":
			r.screen_shake = false
		else:
			r.reduce_flashes = true
		if _rm_has("motion_reduced"):
			t.check(RM.motion_reduced(r, null), "AD-273 test_ad_273_b_data_driven_and_reduce_motion: motion_reduced true for %s" % mode)
		for case in [[0.0, false], [float(hf["big_hit_damage"]), false], [0.0, true]]:
			var out: Dictionary = RM.hit_feedback(hf, case[0], case[1], r, null)
			t.equal(int(out["hit_stop_ms"]), 0, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: %s hit_stop 0 (dmg %s kill %s)" % [mode, case[0], case[1]])
			t.equal(int(out["shake_ms"]), 0, "AD-273 test_ad_273_b_data_driven_and_reduce_motion: %s shake 0 (dmg %s kill %s)" % [mode, case[0], case[1]])
	if _rm_has("motion_reduced"):
		t.check(not RM.motion_reduced(s, null), "AD-273 test_ad_273_b_data_driven_and_reduce_motion: motion not reduced by default")

func test_ad_273_c_test_covers_rules(t) -> void:
	var src := FileAccess.get_file_as_string("res://tests/test_ad_hit_feedback.gd")
	t.check(src.contains("hit_stop_ms"), "AD-273 test_ad_273_c_test_covers_rules: test covers hit_stop_ms")
	t.check(src.contains("screen_shake"), "AD-273 test_ad_273_c_test_covers_rules: test covers screen_shake reduce-motion rule")
