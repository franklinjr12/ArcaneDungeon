extends SceneTree
## AD-271: deterministic 10-seed coin economy bench (average policy, see coin_economy_play.gd). No gameplay change.
## Run: godot --headless --path . --script res://tests/bench/coin_economy_bench.gd
const Play = preload("res://tests/bench/coin_economy_play.gd")
const SEEDS := [20261022, 20261023, 20261024, 20261025, 20261026, 20261027, 20261028, 20261029, 20261030, 20261031]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var first: Array = _bench()
	var second: Array = _bench()
	var a: String = JSON.stringify(first, "", true)
	if a != JSON.stringify(second, "", true):
		printerr("AD_COIN_ECONOMY_BENCH nondeterministic: two runs differ")
		quit(1)
		return
	print("AD_COIN_ECONOMY_BENCH:" + a)
	print("BENCH_MD_BEGIN")
	print(_markdown(first))
	print("BENCH_MD_END")
	quit(0)

func _bench() -> Array:
	var results: Array = []
	for run_seed in SEEDS:
		results.append(Play.play(int(run_seed)))
	return results

func _pct(left: int, earned: int) -> String:
	return "%.1f%%" % (100.0 * float(left) / float(maxi(earned, 1)))

func _markdown(results: Array) -> String:
	var lines: Array = []
	lines.append("### Coins earned, spent and left per map")
	lines.append("")
	lines.append("| seed | outcome | map | Coins earned | coins spent | Merchant prices bought | Divine Statue offers used | coins left | left % of earned |")
	lines.append("|---|---|---|---|---|---|---|---|---|")
	var earned_all := 0
	var left_all := 0
	var spent_all := 0
	var buys_all := 0
	var offers_all := 0
	var map_count := 0
	for res in results:
		for i in res["maps"].size():
			var m: Dictionary = res["maps"][i]
			var prices: Array = m["merchant_prices"]
			lines.append("| %d | %s | %d | %d | %d | %s | %d | %d | %s |" % [res["seed"], res["outcome"], i + 1, m["earned"], m["spent"],
				(", ".join(prices.map(func(p): return str(p))) if not prices.is_empty() else "-"), m["statue_offers"], m["left"], _pct(int(m["left"]), int(m["earned"]))])
			spent_all += int(m["spent"])
			buys_all += prices.size()
			offers_all += int(m["statue_offers"])
			map_count += 1
	lines.append("")
	lines.append("### Per seed totals")
	lines.append("")
	lines.append("| seed | outcome | coins earned (run) | coins left at run end | left % of earned |")
	lines.append("|---|---|---|---|---|")
	for res in results:
		earned_all += int(res["total_earned"])
		left_all += int(res["coins_left"])
		lines.append("| %d | %s | %d | %d | %s |" % [res["seed"], res["outcome"], res["total_earned"], res["coins_left"], _pct(int(res["coins_left"]), int(res["total_earned"]))])
	lines.append("| all | - | %d | %d | %s |" % [earned_all, left_all, _pct(left_all, earned_all)])
	lines.append("")
	lines.append("Maps %d, merchant buys %d (%.2f per map), Divine Statue offers used %d (%.2f per map), coins spent %d." % [
		map_count, buys_all, float(buys_all) / maxf(map_count, 1), offers_all, float(offers_all) / maxf(map_count, 1), spent_all])
	return "\n".join(lines)
