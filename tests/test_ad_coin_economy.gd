extends SceneTree
## AD-271 step 1: coin economy acceptance tests (written first; they fail until the data is tuned).
## Targets (never relax): 1-2 merchant buys or 1 statue blessing per map; coins left at run end <= 30% of earned.
const TestContext = preload("res://tests/test_context.gd")
const Flow = preload("res://world/run_flow.gd")
const Play = preload("res://tests/bench/coin_economy_play.gd")
const SEEDS := [20261022, 20261023, 20261024, 20261025, 20261026]
const MAX_LEFT_SHARE := 0.30
const Difficulty = preload("res://game/core/difficulty.gd")
## AD-275: AD-274 economy target = 119 coins per map; run income within +-10%; boss bonus <= 25% of income.
const TARGET_PER_MAP := 119
const INCOME_TOLERANCE := 0.10
const BOSS_MAX_SHARE := 0.25
const OLD_BOSS_CURRENCY := 95
const SEEDS_10 := [20261022, 20261023, 20261024, 20261025, 20261026, 20261027, 20261028, 20261029, 20261030, 20261031]
const DOC :=  "res://docs/benchmarks/coin_economy.md"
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
	test_ad_275_a_room_clear_drop(t)
	test_ad_275_b_income_and_boss_cap(t)
	test_ad_275_c_doc_per_map(t)
	test_ad_275_d_early_buy_map1(t)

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


func _config(path: String) -> Dictionary:
	var cfg = JSON.parse_string(FileAccess.get_file_as_string(path))
	return cfg if cfg is Dictionary else {}

## AD-275 a. Implementation contract: Flow.room_clear_coin_drops (Array of {"amount": int, "position": Vector2})
## is non-empty right after a combat room is cleared; the coins are credited to run.currency when the
## player walks over the drop or exits the room (by the time try_exit succeeds), and the array is then empty.
func test_ad_275_a_room_clear_drop(t) -> void:
	print("test_ad_275_a_room_clear_drop")
	for path in [Flow.CONFIG_V2, Flow.CONFIG]:
		var cfg := _config(path)
		# Godot's JSON parser returns every number as float, so "int" means an integral number value.
		var rcc = cfg.get("room_clear_currency", null)
		t.check((rcc is int or rcc is float) and float(rcc) == floorf(float(rcc)) and int(rcc) > 0, "AD-275 a: %s has int room_clear_currency > 0" % path)
	var flow = Flow.new(SEEDS[0])
	var expected: int = Difficulty.scale_i(int(flow.config.get("room_clear_currency", 0)), "coin_rate", 0)
	t.check(expected > 0, "AD-275 a: scaled room_clear_currency %d > 0" % expected)
	var checked := false
	for guard in 12:
		if flow.state == "workshop":
			if not Play._reach_exit(flow).get("ok", false):
				break
			continue
		var is_combat: bool = flow.room.values["type"] == "combat"
		var before: int = int(flow.run.currency)
		Play._fight(flow)
		if flow.state != "reward" and flow.state != "cleared" and flow.state != "won" and flow.state != "workshop" and flow.state == "fighting":
			break
		if is_combat and flow.state != "dead":
			var drops = flow.get("room_clear_coin_drops")
			t.check(drops is Array and not drops.is_empty(), "AD-275 a: clearing a combat room spawns a coin drop (room_clear_coin_drops non-empty)")
			if drops is Array and not drops.is_empty():
				var sum := 0
				for d in drops:
					sum += int(d["amount"])
				t.equal(sum, expected, "AD-275 a: drop amount equals room_clear_currency scaled by coin_rate")
			Play._reach_exit(flow)
			t.check(int(flow.run.currency) - before >= expected, "AD-275 a: coins credited by room exit (+%d >= %d)" % [int(flow.run.currency) - before, expected])
			var after = flow.get("room_clear_coin_drops")
			t.check(after is Array and after.is_empty(), "AD-275 a: drop consumed after exit")
			checked = true
			break
		if flow.state == "dead" or flow.state == "won":
			break
		Play._pick(flow)
		Play._reach_exit(flow)
	t.check(checked, "AD-275 a: a combat room was cleared and checked")

func test_ad_275_b_income_and_boss_cap(t) -> void:
	print("test_ad_275_b_income_and_boss_cap")
	var cfg := _config(Flow.CONFIG)
	var boss: int = int(cfg.get("boss_currency", 999))
	t.check(boss < OLD_BOSS_CURRENCY, "AD-275 b: boss_currency %d < %d" % [boss, OLD_BOSS_CURRENCY])
	var maps_total := 0
	var earned_total := 0
	for run_seed in SEEDS_10:
		var res := _play(int(run_seed))
		earned_total += int(res["total_earned"])
		maps_total += res["maps"].size()
	var target := TARGET_PER_MAP * SEEDS_10.size()
	t.check(absf(float(earned_total) - float(target)) <= INCOME_TOLERANCE * float(target), "AD-275 b: 10-seed income %d within +-10%% of %d" % [earned_total, target])
	var boss_total: int = Difficulty.scale_i(boss, "coin_rate", 0) * SEEDS_10.size()
	t.check(earned_total > 0 and float(boss_total) <= BOSS_MAX_SHARE * float(earned_total), "AD-275 b: boss coins %d <= 25%% of income %d" % [boss_total, earned_total])

func test_ad_275_c_doc_per_map(t) -> void:
	print("test_ad_275_c_doc_per_map")
	var text := FileAccess.get_file_as_string(DOC)
	for needle in ["room_clear_currency", "Before", "After", "AD-275"]:
		t.check(text.contains(needle), "AD-275 c: doc contains '%s'" % needle)
	var rows := 0
	for line in text.split("\n"):
		if line.begins_with("|") and (line.contains("AD-275") or line.to_lower().contains("map")):
			rows += 1
	t.check(text.contains("AD-275") and rows >= 3, "AD-275 c: per-map table mentioning AD-275 (%d map rows)" % rows)

func test_ad_275_d_early_buy_map1(t) -> void:
	print("test_ad_275_d_early_buy_map1")
	var cfg := _config(Flow.CONFIG)
	var m_cfg: Dictionary = cfg.get("merchant", {})
	var cheapest := 1 << 30
	for key in ["rune_price", "max_hp_upgrade_price", "max_mana_upgrade_price", "dash_charge_upgrade_price", "reroll_price"]:
		if m_cfg.has(key):
			cheapest = mini(cheapest, int(m_cfg[key]))
	for res in _results():
		var m: Dictionary = res["maps"][0]
		var coins_in: int = int(m["earned"]) + int(cfg.get("initial_currency", 0))
		var tag := "seed %d" % res["seed"]
		t.check(coins_in >= cheapest, "AD-275 d: %s map 1 coins at shop %d >= cheapest price %d" % [tag, coins_in, cheapest])
		t.check(m["merchant_prices"].size() >= 1, "AD-275 d: %s map 1 affords >= 1 merchant buy" % tag)
