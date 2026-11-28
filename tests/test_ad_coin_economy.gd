extends SceneTree
## AD-271 step 1: coin economy acceptance tests (written first; they fail until the data is tuned).
## Targets (never relax): 1-2 merchant buys or 1 statue blessing per map; coins left at run end <= 30% of earned.
const TestContext = preload("res://tests/test_context.gd")
const Flow = preload("res://world/run_flow.gd")
const Play = preload("res://tests/bench/coin_economy_play.gd")
const SEEDS := [20261022, 20261023, 20261024, 20261025, 20261026]
const MAX_LEFT_SHARE := 0.30
const DOC := "res://docs/benchmarks/coin_economy.md"
var _cache: Array = []

## Discovered by run_tests.gd (run(t)) and also runnable directly.
func _initialize() -> void:
	var t := TestContext.new()
	run(t)
	if t.failed > 0:
		print("TEST SUMMARY: %d passed / %d failed" % [t.passed, t.failed])
	else:
		print("TEST SUMMARY: %d passed, all OK" % t.passed)
	for failure in t.failures:
		printerr("FAILED: ", failure)
	quit(1 if t.failed > 0 else 0)

func run(t) -> void:
	test_ad_271_a_bench_reports_coin_economy(t)
	test_ad_271_b_affordability(t)
	test_ad_271_b_coins_left_at_most_30_percent(t)
	test_ad_271_c_only_data_tuned(t)

func _results() -> Array:
	if _cache.is_empty():
		for run_seed in SEEDS:
			_cache.append(_play(int(run_seed)))
	return _cache

func test_ad_271_a_bench_reports_coin_economy(t) -> void:
	print("test_ad_271_a_bench_reports_coin_economy")
	var results: Array = _results()
	t.equal(results.size(), SEEDS.size(), "AD-271 a: one result per seed")
	for res in results:
		t.check(res["maps"].size() >= 1, "AD-271 a: seed %d has per-map rows" % res["seed"])
		for m in res["maps"]:
			for key in ["earned", "spent", "merchant_prices", "statue_offers", "left"]:
				t.check(m.has(key), "AD-271 a: map row has " + key)
	var text := FileAccess.get_file_as_string(DOC)
	t.check(text != "", "AD-271 a: docs/benchmarks/coin_economy.md exists")
	for heading in ["Coins earned", "Merchant prices bought", "Divine Statue offers used", "Before", "After"]:
		t.check(text.contains(heading), "AD-271 a: doc contains '%s'" % heading)

func test_ad_271_b_affordability(t) -> void:
	print("test_ad_271_b_affordability")
	for res in _results():
		for i in res["maps"].size():
			var m: Dictionary = res["maps"][i]
			var buys: int = m["merchant_prices"].size()
			var offers: int = int(m["statue_offers"])
			var tag := "seed %d map %d" % [res["seed"], i]
			t.check(buys + offers >= 1, "AD-271 b: %s affords a merchant buy or a statue blessing (buys %d, offers %d)" % [tag, buys, offers])
			t.check(buys <= 2 or offers >= 1, "AD-271 b: %s merchant buys <= 2 unless a statue offer is used (buys %d)" % [tag, buys])

func test_ad_271_b_coins_left_at_most_30_percent(t) -> void:
	print("test_ad_271_b_coins_left_at_most_30_percent")
	var earned_all := 0
	var left_all := 0
	for res in _results():
		var earned: int = res["total_earned"]
		var left: int = res["coins_left"]
		earned_all += earned
		left_all += left
		t.check(earned > 0 and float(left) <= MAX_LEFT_SHARE * float(earned), "AD-271 b: seed %d coins left %d <= 30%% of earned %d" % [res["seed"], left, earned])
	t.check(earned_all > 0 and float(left_all) <= MAX_LEFT_SHARE * float(earned_all), "AD-271 b: aggregate coins left %d <= 30%% of earned %d" % [left_all, earned_all])

func test_ad_271_c_only_data_tuned(t) -> void:
	print("test_ad_271_c_only_data_tuned")
	var cfg = JSON.parse_string(FileAccess.get_file_as_string(Flow.CONFIG_V2))
	t.check(cfg is Dictionary, "AD-271 c: run_v2.json parses")
	if not cfg is Dictionary:
		return
	for key in ["room_reward_currency", "boss_currency", "duplicate_reward_currency", "initial_currency"]:
		t.check(cfg.has(key), "AD-271 c: currency key " + key)
	for key in ["rune_price", "max_hp_upgrade_price", "max_mana_upgrade_price", "dash_charge_upgrade_price", "reroll_price"]:
		t.check(cfg["merchant"].has(key), "AD-271 c: merchant key " + key)

func _play(run_seed: int) -> Dictionary:
	return Play.play(run_seed)

