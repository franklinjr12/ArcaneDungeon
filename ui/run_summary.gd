extends RefCounted
## AD-270: run summary model. Stats from RunState counters; one tip picked by the data rule table.
const TIPS_PATH := "res://world/data/summary_tips.json"
const ROW_COUNT := 9
const ROW_HEIGHT := 28
const PANEL_MARGIN := 48
const TIP_HEIGHT := 72

static func load_rules(path: String = TIPS_PATH) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("tips"):
		return []
	return parsed["tips"]

static func _cond(stats: Dictionary, c: Dictionary) -> bool:
	var stat := str(c.get("stat",""))
	var v: float
	if stat == "always":
		v = 0.0
	elif stats.has(stat):
		v = float(stats[stat])
	else:
		return false
	var ref := float(c.get("value",0))
	match str(c.get("op","")):
		"==": return is_equal_approx(v,ref)
		"<": return v < ref
		">": return v > ref
		">=": return v >= ref
	return false

static func _rule_of(stats: Dictionary, rules: Array) -> Dictionary:
	var best := {}
	for rule in rules:
		if not _cond(stats,rule.get("when",{})):
			continue
		var ok := true
		for c in rule.get("also",[]):
			ok = ok and _cond(stats,c)
		if ok and (best.is_empty() or int(rule["priority"]) > int(best["priority"])):
			best = rule
	return best

static func pick_tip(stats: Dictionary, rules: Array) -> String:
	var r := _rule_of(stats,rules)
	return "" if r.is_empty() else str(r["id"])

static func build(run, flow_summary: Dictionary, death_card: Dictionary) -> Dictionary:
	var combos: Dictionary = run.combos_landed
	var total := 0
	for k in combos:
		total += int(combos[k])
	var s := {"rooms_cleared":int(flow_summary.get("rooms_cleared",0)),"seconds":float(flow_summary.get("seconds",0.0)),
		"damage_by_element":run.damage_by_element.duplicate(true),"combos_landed_total":total,
		"shatter":int(combos.get("shatter",0)),"conduct":int(combos.get("conduct",0)),"best_hit":float(run.best_hit),
		"coins_earned":int(run.coins_earned),"coins_spent":int(run.coins_spent),
		"coins_unspent":int(run.coins_earned)-int(run.coins_spent),"cause":str(death_card.get("cause",""))}
	for el in run.damage_by_element:
		s["damage_"+str(el)] = float(run.damage_by_element[el])
	if not s.has("damage_water"):
		s["damage_water"] = 0.0
	var rules := load_rules()
	var rule := _rule_of(s,rules)
	s["tip_id"] = "" if rule.is_empty() else str(rule["id"])
	s["tip_key"] = "" if rule.is_empty() else str(rule["text_key"])
	return s

## Geometry contract: all rows plus the tip block fit in the panel at the given viewport.
static func layout_ok(viewport: Vector2i) -> bool:
	var scale := maxi(1,viewport.y/360)
	var need := (ROW_COUNT*ROW_HEIGHT+TIP_HEIGHT+PANEL_MARGIN*2)
	return need <= viewport.y and viewport.x >= 640*scale/2
