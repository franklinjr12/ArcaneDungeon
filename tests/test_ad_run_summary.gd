extends RefCounted
## AD-270: run summary screen (stats from RunState counters, data-driven tip, readable layout).
## Discovered by run_tests.gd (run(t)). Step 1: failing acceptance tests defining the API.
## Visuals/focus at 720p/1080p are verified by captures and a visual verdict, not by tests.
const Flow = preload("res://world/run_flow.gd")
const Driver = preload("res://tests/m3_run_driver.gd")
const RunState = preload("res://world/run_state.gd")
const RUN_SUMMARY_PATH := "res://ui/run_summary.gd"
const Merchant = preload("res://world/merchant.gd")
const SEED := 20261022
const TIPS_PATH := "res://world/data/summary_tips.json"

var RunSummary: GDScript

func run(t) -> void:
	# Loaded at runtime so a missing ui/run_summary.gd is a named failure, not a parse error.
	var failed_before: int = t.failed
	var ok := ResourceLoader.exists(RUN_SUMMARY_PATH)
	t.check(ok,"AD-270 ui/run_summary.gd exists (RunSummary API)")
	test_ad_270_a_counters(t)
	if not ok:
		t.check(false,"AD-270 b) RunSummary.pick_tip unavailable")
		t.check(false,"AD-270 c) RunSummary.build unavailable")
		t.check(false,"AD-270 d) RunSummary.layout_ok unavailable")
		return
	RunSummary = load(RUN_SUMMARY_PATH)
	test_ad_270_b_tip_rules(t)
	test_ad_270_c_build(t)
	test_ad_270_d_layout(t)
	# Echoed by validate_godot.py (compact mode) so a green run names the task.
	if t.failed == failed_before:
		print("ACCEPT AD-270 a) counters b) tip rules c) summary data d) layout: all checks passed")

func _cfg() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Flow.CONFIG_V2))

func _fresh() -> Object:
	var cfg := _cfg()
	var formulas := {}
	for id in cfg["initial_formulas"]:
		formulas[id] = {"id":id}
	var r = RunState.new()
	r.initialize(SEED,cfg,formulas)
	return r

func _die(flow) -> void:
	flow.session.sim.actor.receive_damage(100000,"fire",2,100)
	flow.step({"cast":0})

func _total(d: Dictionary) -> float:
	var s := 0.0
	for k in d:
		s += float(d[k])
	return s

func test_ad_270_a_counters(t) -> void:
	var r = _fresh()
	t.equal(r.damage_by_element,{},"AD-270 a) damage_by_element starts empty")
	t.equal(r.best_hit,0.0,"AD-270 a) best_hit starts at 0")
	r.record_damage("fire",10.0)
	r.record_damage("fire",5.0)
	r.record_damage("water",7.0)
	r.record_damage("lightning",20.0)
	t.equal(float(r.damage_by_element["fire"]),15.0,"AD-270 a) fire damage summed")
	t.equal(float(r.damage_by_element["water"]),7.0,"AD-270 a) water damage summed")
	t.equal(r.best_hit,20.0,"AD-270 a) best_hit is the max single hit")
	r.record_combo("conduct")
	r.record_combo("conduct")
	r.record_combo("shatter")
	t.equal(int(r.combos_landed["conduct"]),2,"AD-270 a) combos counted per id (conduct)")
	t.equal(int(r.combos_landed["shatter"]),1,"AD-270 a) combos counted per id (shatter)")
	r.record_coins_earned(5)
	r.record_coins_earned(3)
	r.record_coins_spent(4)
	t.equal(r.coins_earned,8,"AD-270 a) coins earned adds up")
	t.equal(r.coins_spent,4,"AD-270 a) coins spent adds up")
	# snapshot / restore round trip, old saves still load
	var flow = Flow.new(SEED,Flow.CONFIG_V2)
	var f = flow.run
	f.record_damage("fire",12.0)
	f.record_combo("shatter")
	f.record_coins_earned(9)
	f.record_coins_spent(2)
	var snap: Dictionary = f.snapshot()
	for key in ["damage_by_element","combos_landed","best_hit","coins_earned","coins_spent"]:
		t.check(snap.has(key),"AD-270 a) snapshot has "+key)
	var restored = RunState.new()
	var max_rooms: int = flow.rooms.size()
	t.check(restored.restore(snap,flow.session.sim.registry,max_rooms)["ok"],"AD-270 a) snapshot restores")
	t.equal(float(restored.damage_by_element.get("fire",0.0)),12.0,"AD-270 a) damage round-trips")
	t.equal(int(restored.combos_landed.get("shatter",0)),1,"AD-270 a) combos round-trip")
	t.equal(restored.best_hit,12.0,"AD-270 a) best_hit round-trips")
	t.equal(restored.coins_earned,9,"AD-270 a) coins_earned round-trips")
	t.equal(restored.coins_spent,2,"AD-270 a) coins_spent round-trips")
	var legacy: Dictionary = snap.duplicate(true)
	for key in ["damage_by_element","combos_landed","best_hit","coins_earned","coins_spent"]:
		legacy.erase(key)
	var old = RunState.new()
	t.check(old.restore(legacy,flow.session.sim.registry,max_rooms)["ok"],"AD-270 a) old save without the keys still loads")
	# initialize resets
	var cfg := _cfg()
	var formulas := {}
	for id in cfg["initial_formulas"]:
		formulas[id] = {"id":id}
	r.initialize(SEED,cfg,formulas)
	t.check(r.damage_by_element.is_empty() and r.combos_landed.is_empty() and r.best_hit == 0.0 and r.coins_earned == 0 and r.coins_spent == 0,"AD-270 a) initialize() resets all counters")
	# integration: real fight records damage
	var fl = Flow.new(SEED,Flow.CONFIG_V2)
	if fl.prelude:
		fl.finish_prelude(true)
	Driver.fight(fl,600)
	if _total(fl.run.damage_by_element) <= 0.0:
		for i in 300:
			fl.step({"cast":0})
	t.check(_total(fl.run.damage_by_element) > 0.0,"AD-270 a) a fight records damage by element")
	t.check(fl.run.best_hit > 0.0,"AD-270 a) a fight records a best hit")
	_die(fl)
	t.equal(fl.state,"dead","AD-270 a) setup: run ended")
	t.check(_total(fl.run.damage_by_element) > 0.0 and fl.run.best_hit > 0.0,"AD-270 a) counters still readable after death")
	# merchant purchase raises coins_spent by the price
	var tuning := _cfg()
	var run2 = _fresh()
	run2.currency = 1000
	var shop = Merchant.new(tuning)
	var items: Array = shop.build(run2,["fire","water","lightning","projectile","burst","orbit","homing","split","pierce"])
	var idx := -1
	for i in items.size():
		if items[i]["id"] == "upgrade.hp":
			idx = i
	var price := int(items[idx]["price"])
	t.check(shop.purchase(idx,run2)["ok"],"AD-270 a) merchant purchase ok")
	t.equal(run2.coins_spent,price,"AD-270 a) merchant purchase raises coins_spent by the price")

func test_ad_270_b_tip_rules(t) -> void:
	t.check(FileAccess.file_exists(TIPS_PATH),"AD-270 b) summary_tips.json exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIPS_PATH))
	t.check(typeof(parsed) == TYPE_DICTIONARY and parsed.has("tips") and parsed["tips"] is Array and not parsed["tips"].is_empty(),"AD-270 b) tips array non-empty")
	var tips: Array = parsed["tips"] if typeof(parsed) == TYPE_DICTIONARY and parsed.has("tips") else []
	var strings := FileAccess.get_file_as_string("res://i18n/strings_en.csv")
	var has_combo_none := false
	for tip in tips:
		t.check(tip.has("id") and tip.has("text_key") and tip.has("priority") and tip.has("when"),"AD-270 b) tip has id/text_key/priority/when")
		t.check(int(tip.get("priority",-1)) == tip.get("priority",-1.5),"AD-270 b) priority is an int")
		var w: Dictionary = tip.get("when",{})
		t.check(w.has("stat") and w.has("value") and w.get("op","") in ["==","<",">",">="],"AD-270 b) when is {stat,op,value}")
		t.check(strings.contains(str(tip.get("text_key","?!"))+","),"AD-270 b) text_key in strings_en.csv: "+str(tip.get("text_key")))
		if tip.get("id","") == "combo_none":
			has_combo_none = true
	t.check(has_combo_none,"AD-270 b) a combo_none tip exists")
	t.equal(RunSummary.pick_tip({"combos_landed_total":0,"cause":"x"},tips),"combo_none","AD-270 b) no combos -> combo tip")
	t.check(RunSummary.pick_tip({"combos_landed_total":3,"cause":"x"},tips) != "combo_none","AD-270 b) combos landed -> not the combo tip")
	t.equal(RunSummary.pick_tip({"combos_landed_total":0},[]),"","AD-270 b) empty rules -> ''")
	var rules := [
		{"id":"low","text_key":"k","priority":1,"when":{"stat":"rooms_cleared","op":">=","value":0}},
		{"id":"high","text_key":"k","priority":9,"when":{"stat":"rooms_cleared","op":">=","value":0}},
		{"id":"never","text_key":"k","priority":99,"when":{"stat":"rooms_cleared","op":">","value":100}}]
	t.equal(RunSummary.pick_tip({"rooms_cleared":2},rules),"high","AD-270 b) highest priority matching rule wins")
	t.equal(RunSummary.pick_tip({"rooms_cleared":2},[rules[2]]),"","AD-270 b) nothing matches -> ''")
	for stats in [{"combos_landed_total":0},{"combos_landed_total":5,"cause":"slime"},{}]:
		t.check(RunSummary.pick_tip(stats,tips) is String,"AD-270 b) pick_tip always returns a string id")

func test_ad_270_c_build(t) -> void:
	var r = _fresh()
	r.record_damage("fire",10.0)
	r.record_damage("lightning",30.0)
	r.record_combo("conduct")
	r.record_combo("shatter")
	r.record_combo("shatter")
	r.record_coins_earned(12)
	r.record_coins_spent(5)
	var fs := {"rooms_cleared":4,"seconds":123.5}
	var s: Dictionary = RunSummary.build(r,fs,{"cause":"slime","room_reached":5})
	for key in ["rooms_cleared","seconds","damage_by_element","combos_landed_total","shatter","conduct","best_hit","coins_earned","coins_spent","cause","tip_id","tip_key"]:
		t.check(s.has(key),"AD-270 c) summary has "+key)
	t.equal(int(s.get("rooms_cleared",-1)),4,"AD-270 c) rooms_cleared from flow summary")
	t.equal(float(s.get("seconds",-1.0)),123.5,"AD-270 c) seconds from flow summary")
	t.equal(float(s.get("damage_by_element",{}).get("lightning",0.0)),30.0,"AD-270 c) damage by element from run")
	t.equal(int(s.get("combos_landed_total",-1)),3,"AD-270 c) combos total")
	t.equal(int(s.get("shatter",-1)),2,"AD-270 c) shatter count")
	t.equal(int(s.get("conduct",-1)),1,"AD-270 c) conduct count")
	t.equal(float(s.get("best_hit",-1.0)),30.0,"AD-270 c) best_hit")
	t.equal(int(s.get("coins_earned",-1)),12,"AD-270 c) coins_earned")
	t.equal(int(s.get("coins_spent",-1)),5,"AD-270 c) coins_spent")
	t.equal(s.get("cause",null),"slime","AD-270 c) cause from the death card")
	var win: Dictionary = RunSummary.build(r,fs,{})
	t.equal(win.get("cause",null),"","AD-270 c) cause is '' for a win")
	t.check(str(win.get("tip_id","")) != "" and str(win.get("tip_key","")) != "","AD-270 c) a tip is picked")
	t.equal(RunSummary.build(_fresh(),fs,{}).get("tip_id",null),"combo_none","AD-270 c) no combos -> combo tip in the built summary")

func test_ad_270_d_layout(t) -> void:
	# Focus and look are verified by captures + visual verdict; here only the geometry contract.
	t.check(RunSummary.layout_ok(Vector2i(1280,720)),"AD-270 d) summary rows fit the panel at 1280x720")
	t.check(RunSummary.layout_ok(Vector2i(1920,1080)),"AD-270 d) summary rows fit the panel at 1920x1080")
