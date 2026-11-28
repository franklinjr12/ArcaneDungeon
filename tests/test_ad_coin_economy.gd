extends SceneTree
## AD-271 step 1: coin economy acceptance tests (written first; they fail until the data is tuned).
## Targets (never relax): 1-2 merchant buys or 1 statue blessing per map; coins left at run end <= 30% of earned.
const TestContext = preload("res://tests/test_context.gd")
const Flow = preload("res://world/run_flow.gd")
const SEEDS := [20261022, 20261023, 20261024, 20261025, 20261026]
const ROOM_TICK_CAP := 6000
const MAX_LEFT_SHARE := 0.30
const DOC := "res://docs/benchmarks/coin_economy.md"
var _cache: Array = []

## Discovered by run_tests.gd (run(t)) and also runnable directly.
func _initialize() -> void:
	var t := TestContext.new()
	run(t)
	print("TEST SUMMARY: %d passed / %d failed" % [t.passed, t.failed])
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

# ---- BEGIN bench helper (moves to tests/bench/coin_economy_bench.gd in a later step) ----
func _play(run_seed: int) -> Dictionary:
	var flow = Flow.new(run_seed)
	var maps: Array = []
	var prev_left: int = int(flow.run.currency)
	var outcome := "won"
	while true:
		if flow.state == "workshop":
			if flow.merchant != null and not flow.prelude:
				maps.append(_shop(flow, prev_left))
				prev_left = int(flow.run.currency)
		else:
			_fight(flow)
			if flow.state == "dead":
				outcome = "dead"
				break
			if flow.state == "fighting":
				outcome = "timeout"
				break
			if flow.state == "won":
				break
			if flow.room.values["type"] == "combat":
				_pick(flow)
		if not _reach_exit(flow).get("ok", false):
			outcome = "error"
			break
	var final_left: int = int(flow.run.currency)
	var tail: int = final_left - prev_left
	if tail != 0 or maps.is_empty():
		maps.append({"earned": tail, "spent": 0, "merchant_prices": [], "merchant_items": [], "statue_offers": 0, "left": final_left})
	var earned := 0
	for m in maps:
		earned += int(m["earned"])
	return {"seed": run_seed, "outcome": outcome, "maps": maps, "total_earned": earned, "coins_left": final_left}

func _shop(flow, prev_left: int) -> Dictionary:
	var coins_in: int = int(flow.run.currency)
	# the Divine Statue exposes the merchant stock
	var seen: Dictionary = flow.shrine_interact("statue", flow.shrine_objects()[1]["position"]) if flow.shrine_objects().size() > 1 else {}
	var stock: Array = seen.get("stock", flow.merchant.stock)
	var prices: Array = []
	var items: Array = []
	var offers := 0
	var spent := 0
	for index in stock.size():
		var item: Dictionary = stock[index]
		if int(item["price"]) > flow.run.currency:
			continue
		if flow.buy(index).get("ok", false):
			spent += int(item["price"])
			if str(item["kind"]) == "artifact":
				offers += 1  # statue blessing = artifact offer
			else:
				prices.append(int(item["price"]))
				items.append(str(item["id"]))
	return {"earned": coins_in - prev_left, "spent": spent, "merchant_prices": prices, "merchant_items": items,
		"statue_offers": offers, "left": int(flow.run.currency)}

func _pick(flow) -> void:
	var index := 0
	for i in flow.reward_options.size():
		if str(flow.reward_options[i]["kind"]) == "currency":
			index = i
			break
	flow.choose_reward(index)

func _fight(flow) -> void:
	var session = flow.session
	for iteration in ROOM_TICK_CAP:
		if flow.state != "fighting":
			break
		var actor: Vector2 = session.sim.actor.position
		var foe = null
		var best := INF
		for enemy in session.enemies:
			if enemy.target.alive():
				var d: float = enemy.target.position.distance_squared_to(actor)
				if d < best:
					best = d
					foe = enemy
		var movement := Vector2.ZERO
		var direction := Vector2.RIGHT
		var cursor: Vector2 = actor + Vector2.RIGHT * 130
		var sight := false
		if foe != null:
			cursor = foe.target.position
			direction = (cursor - actor).normalized()
			if direction.is_zero_approx():
				direction = Vector2.RIGHT
			sight = session.world.clear_sight(actor, cursor, 8)
			var distance: float = actor.distance_to(cursor)
			if distance > 220 or not sight:
				movement = session.world.navigate_direction(actor, cursor, session.sim.actor.radius)
			elif distance < 120:
				movement = -direction
			else:
				movement = direction.rotated(PI / 2.0) * 0.4
		var slot := -1
		if sight and session.sim.loadout.slots[0]["cooldown"] == 0:
			var bolt = session.sim.loadout.get_plan(0)
			if bolt != null and session.sim.mana >= float(bolt.snapshot()["mana_cost"]):
				slot = 0
		flow.step({"move": movement, "aim": direction, "cursor": cursor, "cast": slot, "dash": false})

func _reach_exit(flow, max_ticks: int = 1100) -> Dictionary:
	for i in max_ticks:
		if flow.session.sim.actor.position.distance_to(flow.room.marker("exit")) <= 65:
			return flow.try_exit(flow.session.sim.actor.position)
		var point: Vector2 = flow.session.sim.actor.position
		var direction: Vector2 = flow.session.world.navigate_direction(point, flow.room.marker("exit"), flow.session.sim.actor.radius)
		flow.move_after_clear({"move": direction, "aim": direction})
	return {"ok": false, "reason": "EXIT_NAV_TIMEOUT"}
# ---- END bench helper ----
