extends RefCounted
## AD-271: shared 'average policy' coin-economy run helper used by tests/bench/coin_economy_bench.gd
## and tests/test_ad_coin_economy.gd. Plays a full seeded run (fight, take the currency reward when
## offered, shop at every merchant workshop) and records coins earned/spent per map.
const Flow = preload("res://world/run_flow.gd")
const ROOM_TICK_CAP := 6000

static func play(run_seed: int) -> Dictionary:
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

static func _shop(flow, prev_left: int) -> Dictionary:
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

static func _pick(flow) -> void:
	var index := 0
	for i in flow.reward_options.size():
		if str(flow.reward_options[i]["kind"]) == "currency":
			index = i
			break
	flow.choose_reward(index)

static func _fight(flow) -> void:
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

static func _reach_exit(flow, max_ticks: int = 1100) -> Dictionary:
	for i in max_ticks:
		if flow.session.sim.actor.position.distance_to(flow.room.marker("exit")) <= 65:
			return flow.try_exit(flow.session.sim.actor.position)
		var point: Vector2 = flow.session.sim.actor.position
		var direction: Vector2 = flow.session.world.navigate_direction(point, flow.room.marker("exit"), flow.session.sim.actor.radius)
		flow.move_after_clear({"move": direction, "aim": direction})
	return {"ok": false, "reason": "EXIT_NAV_TIMEOUT"}
