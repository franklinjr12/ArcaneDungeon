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
		t.check(false,"AD-279 RunSummary.build_view unavailable (ui/run_summary.gd missing)")
		return
	RunSummary = load(RUN_SUMMARY_PATH)
	test_ad_270_b_tip_rules(t)
	test_ad_270_c_build(t)
	test_ad_270_d_layout(t)
	# Echoed by validate_godot.py (compact mode) so a green run names the task.
	if t.failed == failed_before:
		print("ACCEPT AD-270 a) counters b) tip rules c) summary data d) layout: all checks passed")
	var failed_279: int = t.failed
	test_ad_279_a_header(t)
	test_ad_279_b_card(t)
	test_ad_279_c_stat_rows(t)
	test_ad_279_d_portrait_cause(t)
	test_ad_279_e_tip_box(t)
	test_ad_279_f_buttons_focus(t)
	test_ad_279_g_readable(t)
	if t.failed == failed_279:
		print("ACCEPT AD-279 a) header b) card c) stat rows d) portrait+cause e) tip box f) buttons+focus g) readable: all checks passed")
	var failed_283: int = t.failed
	test_ad_283_a_win_death_distinct(t)
	test_ad_283_b_stat_icons(t)
	test_ad_283_c_card_plates_flat_dim(t)
	test_ad_283_d_assets_exported(t)
	if t.failed == failed_283:
		print("ACCEPT AD-283 a) win/death distinct b) stat icons c) card+plates+flat dim d) assets exported: all checks passed")
	var failed_285: int = t.failed
	test_ad_285_a_room_label_hidden(t)
	test_ad_285_b_damage_icon(t)
	test_ad_285_c_tip_contrast(t)
	if t.failed == failed_285:
		print("ACCEPT AD-285 a) room label hidden under results b) damage icon is an element icon c) tip contrast >= 4.5: all checks passed")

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

# ---- AD-279: real presentation (build_view) ----
const PORTRAIT_PATH := "res://art/export/por/ad_por_mage_32.png"
const ICON_KEY_NAMES := ["rooms_cleared","time","coins","best_hit","combos","tip","cause"] # AD-285: damage uses an element icon
const ROW_ORDER := ["row_rooms_cleared","row_time","row_coins","row_best_hit","row_combos","row_damage"]
var _views: Array = []

func _stats279() -> Dictionary:
	var r = _fresh()
	r.record_damage("fire",10.0)
	r.record_damage("lightning",30.0)
	r.record_combo("shatter")
	r.record_coins_earned(12)
	var fs := {"rooms_cleared":4,"seconds":123.5}
	var s: Dictionary = RunSummary.build(r,fs,{"cause":"slime","room_reached":5})
	s["rooms_cleared"] = 4
	s["seconds"] = 123.5
	s["map"] = "Crypt - Room 5"
	return s

# Returns the view added to the tree, or null (recorded as a failed check by the caller).
func _view(t, won: bool, vp := Vector2i(1280,720), tag := "AD-279") -> Control:
	if not RunSummary.has_method("build_view"):
		t.check(false,tag+" RunSummary.build_view exists")
		return null
	var card := {} if won else {"cause":"slime","room_reached":5}
	var v = RunSummary.build_view(_stats279(),won,card,vp)
	if not (v is Control):
		t.check(false,tag+" build_view returns a Control")
		return null
	v.size = Vector2(vp)
	Engine.get_main_loop().root.add_child(v)
	_views.append(v)
	return v

func _free_views() -> void:
	for v in _views:
		if is_instance_valid(v):
			Engine.get_main_loop().root.remove_child(v)
			v.free()
	_views.clear()

func _font_size(c: Control) -> int:
	if c.has_theme_font_size_override("font_size"):
		return c.get_theme_font_size("font_size")
	return c.get_theme_font_size("font_size")

func _tex_ok(n: Node) -> bool:
	return n is TextureRect and n.texture != null

func test_ad_279_a_header(t) -> void:
	var keys = RunSummary.get("ICON_KEYS")
	t.check(keys is Dictionary,"AD-279 a) RunSummary.ICON_KEYS is a Dictionary")
	if keys is Dictionary:
		for k in ICON_KEY_NAMES:
			t.check(keys.has(k),"AD-279 a) ICON_KEYS has "+k)
	for won in [true,false]:
		var v := _view(t,won,Vector2i(1280,720),"AD-279 a)")
		if v == null:
			continue
		var h = v.find_child("Header",true,false)
		t.check(h is Label,"AD-279 a) Header is a Label (won=%s)" % won)
		if h is Label:
			t.equal(h.text,"VICTORY" if won else "YOU DIED","AD-279 a) header text (won=%s)" % won)
			t.check(_font_size(h) >= 24,"AD-279 a) header font size >= 24")
		var m = v.find_child("MapReached",true,false)
		t.check(m is Label and m.text.strip_edges() != "","AD-279 a) MapReached label non-empty")
	_free_views()

func test_ad_279_b_card(t) -> void:
	var v := _view(t,false,Vector2i(1280,720),"AD-279 b)")
	if v == null:
		return
	var dim = v.find_child("Dim",true,false)
	t.check(dim is ColorRect,"AD-279 b) Dim is a ColorRect")
	if dim is ColorRect:
		t.check(dim.color.a >= 0.3 and dim.color.a <= 0.8,"AD-279 b) Dim alpha in 0.3..0.8")
		t.check(dim.material == null,"AD-279 b) Dim is flat (no vignette shader)")
		t.check(dim.anchor_right == 1.0 and dim.anchor_bottom == 1.0,"AD-279 b) Dim is full-rect")
	var card = v.find_child("Card",true,false)
	var textured := false
	if card is NinePatchRect:
		textured = card.texture != null and card.texture.resource_path.begins_with("res://art/export/ui/")
	elif card is PanelContainer:
		var sb = card.get_theme_stylebox("panel")
		textured = sb is StyleBoxTexture and sb.texture != null and sb.texture.resource_path.begins_with("res://art/export/ui/")
	t.check(textured,"AD-279 b) Card uses a 9-slice texture from art/export/ui")
	_free_views()

func test_ad_279_c_stat_rows(t) -> void:
	var v := _view(t,false,Vector2i(1280,720),"AD-279 c)")
	if v == null:
		return
	var rows = v.find_child("StatRows",true,false)
	t.check(rows is VBoxContainer,"AD-279 c) StatRows is a VBoxContainer")
	if not (rows is VBoxContainer):
		_free_views()
		return
	for i in ROW_ORDER.size():
		var name: String = ROW_ORDER[i]
		var row = rows.get_child(i) if i < rows.get_child_count() else null
		t.check(row != null and row.name == name,"AD-279 c) StatRows child %d is %s" % [i,name])
		var r = rows.find_child(name,false,false)
		if r == null:
			t.check(false,"AD-279 c) "+name+" exists")
			continue
		t.check(_tex_ok(r.find_child("Icon",true,false)),"AD-279 c) "+name+" Icon has a texture")
		t.check(r.find_child("Value",true,false) is Label,"AD-279 c) "+name+" has a Value label")
	var dmg = rows.find_child("row_damage",false,false)
	if dmg != null:
		var bar = dmg.find_child("ElementBar",true,false)
		t.check(bar != null,"AD-279 c) row_damage has ElementBar")
		if bar != null:
			t.equal(bar.get_child_count(),2,"AD-279 c) one ElementBar segment per element with damage (fire, lightning)")
	_free_views()

func test_ad_279_d_portrait_cause(t) -> void:
	t.check(ResourceLoader.exists(PORTRAIT_PATH),"AD-279 d) mage portrait export exists")
	var v := _view(t,false,Vector2i(1280,720),"AD-279 d)")
	if v != null:
		var p = v.find_child("Portrait",true,false)
		t.check(p is TextureRect and p.texture != null and p.visible,"AD-279 d) Portrait visible with texture")
		if p is TextureRect and p.texture != null:
			t.equal(p.texture.resource_path,PORTRAIT_PATH,"AD-279 d) Portrait is ad_por_mage_32")
		var cr = v.find_child("CauseRow",true,false)
		t.check(cr != null and cr.visible,"AD-279 d) CauseRow visible on death")
		t.check(_tex_ok(v.find_child("CauseIcon",true,false)),"AD-279 d) CauseIcon has a texture")
		var cn = v.find_child("CauseName",true,false)
		t.check(cn is Label and cn.text.strip_edges() != "","AD-279 d) CauseName non-empty")
		_free_views()
	var w := _view(t,true,Vector2i(1280,720),"AD-279 d)")
	if w != null:
		var cr2 = w.find_child("CauseRow",true,false)
		t.check(cr2 == null or not cr2.visible,"AD-279 d) CauseRow absent/hidden on win")
		var p2 = w.find_child("Portrait",true,false)
		t.check(p2 is TextureRect and p2.visible,"AD-279 d) Portrait visible on win")
		_free_views()

func test_ad_279_e_tip_box(t) -> void:
	var v := _view(t,false,Vector2i(1280,720),"AD-279 e)")
	if v == null:
		return
	var box = v.find_child("TipBox",true,false)
	t.check(box is Container or box is NinePatchRect or box is PanelContainer,"AD-279 e) TipBox exists as a framed container")
	t.check(_tex_ok(v.find_child("TipIcon",true,false)),"AD-279 e) TipIcon has a texture")
	var tl = v.find_child("TipLabel",true,false)
	t.check(tl is Label and tl.text.strip_edges() != "","AD-279 e) TipLabel non-empty")
	var keys = RunSummary.get("ICON_KEYS")
	t.check(keys is Dictionary and str(keys.get("tip","")) != "","AD-279 e) ICON_KEYS.tip resolves a lightbulb key")
	_free_views()

func test_ad_279_f_buttons_focus(t) -> void:
	var v := _view(t,false,Vector2i(1280,720),"AD-279 f)")
	if v == null:
		return
	var ra = v.find_child("RunAgainButton",true,false)
	var mn = v.find_child("MenuButton",true,false)
	t.check(ra is Button and mn is Button,"AD-279 f) RunAgainButton and MenuButton are Buttons")
	if ra is Button and mn is Button:
		t.check(ra.has_focus(),"AD-279 f) RunAgainButton has focus on death")
		t.check(ra.focus_mode == Control.FOCUS_ALL and mn.focus_mode == Control.FOCUS_ALL,"AD-279 f) both buttons focus_mode ALL")
		var ra_links := [ra.focus_neighbor_left,ra.focus_neighbor_right,ra.focus_neighbor_top,ra.focus_neighbor_bottom]
		var mn_links := [mn.focus_neighbor_left,mn.focus_neighbor_right,mn.focus_neighbor_top,mn.focus_neighbor_bottom]
		var ra_to_mn := false
		var mn_to_ra := false
		for l in ra_links:
			if str(l) != "" and ra.get_node_or_null(l) == mn:
				ra_to_mn = true
		for l in mn_links:
			if str(l) != "" and mn.get_node_or_null(l) == ra:
				mn_to_ra = true
		t.check(ra_to_mn and mn_to_ra,"AD-279 f) focus_neighbor links Run again <-> Menu")
		t.check(ra.find_child("Glyph",true,false) != null,"AD-279 f) RunAgainButton has Glyph")
		t.check(mn.find_child("Glyph",true,false) != null,"AD-279 f) MenuButton has Glyph")
	_free_views()

func test_ad_279_g_readable(t) -> void:
	for vp in [Vector2i(1280,720),Vector2i(1920,1080)]:
		var v := _view(t,false,vp,"AD-279 g)")
		if v == null:
			continue
		var n_text := 0
		var stack: Array = [v]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if n is Label or n is Button:
				n_text += 1
				t.check(_font_size(n) >= 12,"AD-279 g) %s font >= 12 at %dx%d" % [n.name,vp.x,vp.y])
		t.check(n_text >= 10,"AD-279 g) view has text nodes at %dx%d" % [vp.x,vp.y])
		var card = v.find_child("Card",true,false)
		if card is Control:
			var r := Rect2(card.global_position,card.size)
			t.check(Rect2(Vector2.ZERO,Vector2(vp)).encloses(r),"AD-279 g) Card fits viewport %dx%d" % [vp.x,vp.y])
		else:
			t.check(false,"AD-279 g) Card exists at %dx%d" % [vp.x,vp.y])
		_free_views()


# ---- AD-283: AD-280 art import ----
const UI_DIR := "res://art/export/ui/"
const ICO_ATLAS := "res://art/export/ico/ad_ico_results_atlas_16.png"
const ICO_INDEX := "res://art/export/ico/ad_ico_results_atlas_16_index.json"

# Resource path of a texture, looking through an AtlasTexture only when it has no own path.
func _tpath(tex: Texture2D) -> String:
	return "" if tex == null else tex.resource_path

# Texture path used by a node: TextureRect/NinePatchRect texture, or a StyleBoxTexture
# (theme slot `slot`, or the panel/normal override).
func _node_tex_path(n: Node, slot := "panel") -> String:
	if n == null:
		return ""
	if n is NinePatchRect or n is TextureRect:
		return _tpath(n.texture)
	if n is Control:
		var sb: StyleBox = n.get_theme_stylebox(slot)
		if sb is StyleBoxTexture:
			return _tpath(sb.texture)
	return ""

func test_ad_283_a_win_death_distinct(t) -> void:
	var banners := {}
	var heroes := {}
	for won in [true,false]:
		var tag := "AD-283 a) (won=%s)" % won
		var v := _view(t,won,Vector2i(1280,720),tag)
		if v == null:
			continue
		var b = v.find_child("Banner",true,false)
		var want := UI_DIR + ("ad_ui_results_banner_victory" if won else "ad_ui_results_banner_fallen")
		var bp: String = _node_tex_path(b)
		banners[won] = bp
		t.check(bp.begins_with(want),tag+" Banner texture starts with "+want)
		var h = v.find_child("Header",true,false)
		t.check(h is Label,tag+" Header is a Label")
		if h is Label:
			t.equal(h.text,"VICTORY" if won else "YOU DIED",tag+" header text")
			t.check(_font_size(h) >= 24,tag+" header font size >= 24")
		var hero = v.find_child("Hero",true,false)
		t.check(hero is TextureRect and hero.texture != null,tag+" Hero is a TextureRect with a texture")
		var hp: String = _node_tex_path(hero)
		t.check(hp.begins_with("res://art/export/chr/ad_chr_mage_results") or (hero is TextureRect and hero.texture is AtlasTexture and _tpath(hero.texture.atlas).begins_with("res://art/export/chr/ad_chr_mage_results")),tag+" Hero uses ad_chr_mage_results")
		var pose := "victory" if won else "defeat"
		t.equal(str(hero.get_meta("pose","")) if hero != null else "",pose,tag+" Hero meta pose")
		heroes[won] = hero.texture if hero is TextureRect else null
		var ped = v.find_child("Pedestal",true,false)
		var pp: String = ped.texture.resource_path if ped is TextureRect and ped.texture != null else ""
		if pp == "" and ped is TextureRect and ped.texture is AtlasTexture:
			pp = _tpath(ped.texture.atlas)
		t.check(pp.begins_with("res://art/export/prp/ad_prp_results_pedestal"),tag+" Pedestal uses ad_prp_results_pedestal")
		t.equal(str(ped.get_meta("pose","")) if ped != null else "","victory" if won else "fallen",tag+" Pedestal meta pose")
		_free_views()
	if banners.has(true) and banners.has(false):
		t.check(banners[true] != banners[false],"AD-283 a) win and death banners differ")
	if heroes.has(true) and heroes.has(false) and heroes[true] != null and heroes[false] != null:
		var same: bool = heroes[true] == heroes[false]
		if not same and heroes[true] is AtlasTexture and heroes[false] is AtlasTexture:
			same = heroes[true].region == heroes[false].region
		t.check(not same,"AD-283 a) Hero frame differs between win and death")

func test_ad_283_b_stat_icons(t) -> void:
	var keys = RunSummary.get("ICON_KEYS")
	t.check(keys is Dictionary,"AD-283 b) ICON_KEYS is a Dictionary")
	var idx = JSON.parse_string(FileAccess.get_file_as_string(ICO_INDEX)) if FileAccess.file_exists(ICO_INDEX) else null
	var icons: Dictionary = idx.get("icons",{}) if idx is Dictionary else {}
	t.check(not icons.is_empty(),"AD-283 b) results icon atlas index has icons")
	if keys is Dictionary:
		for k in keys.keys():
			var nm := "ad_ico_" + str(keys[k])
			t.check(icons.has(nm) and nm.begins_with("ad_ico_res_"),"AD-283 b) ICON_KEYS.%s -> %s is an ad_ico_res_* index entry" % [k,nm])
			var tex = RunSummary.icon_texture(k)
			t.check(tex is AtlasTexture,"AD-283 b) icon_texture(%s) is an AtlasTexture" % k)
			if tex is AtlasTexture:
				t.equal(_tpath(tex.atlas),ICO_ATLAS,"AD-283 b) icon_texture(%s) atlas" % k)
				t.equal(tex.region.size,Vector2(16,16),"AD-283 b) icon_texture(%s) region 16x16" % k)
	for vp in [Vector2i(1280,720),Vector2i(1920,1080)]:
		for won in [true,false]:
			var tag := "AD-283 b) %dx%d won=%s" % [vp.x,vp.y,won]
			var v := _view(t,won,vp,tag)
			if v == null:
				continue
			var rows = v.find_child("StatRows",true,false)
			t.check(rows != null,tag+" StatRows exists")
			if rows != null:
				var n := 0
				for r in rows.get_children():
					if not str(r.name).begins_with("row_"):
						continue
					n += 1
					var scope: Node = r
					if r.name == "row_damage" and r.find_child("line",true,false) != null:
						scope = r.find_child("line",true,false)
					var ic = scope.find_child("Icon",true,false)
					# AD-285: the damage row shows an element icon (demo atlas); the other rows stay on the results atlas.
					var want_atlas := ELEMENT_ICON_ATLAS if r.name == "row_damage" else ICO_ATLAS
					var ok: bool = ic is TextureRect and ic.texture is AtlasTexture and _tpath(ic.texture.atlas) == want_atlas
					t.check(ok,"%s %s Icon from %s" % [tag,r.name,want_atlas.get_file()])
				t.check(n >= 6,tag+" has >= 6 stat rows")
			_free_views()

func test_ad_283_c_card_plates_flat_dim(t) -> void:
	var v := _view(t,false,Vector2i(1280,720),"AD-283 c)")
	if v == null:
		return
	t.equal(_node_tex_path(v.find_child("Card",true,false)),UI_DIR+"ad_ui_results_card_9slice.png","AD-283 c) Card 9-slice texture")
	var rows = v.find_child("StatRows",true,false)
	t.check(rows != null,"AD-283 c) StatRows exists")
	if rows != null:
		for r in rows.get_children():
			if not str(r.name).begins_with("row_"):
				continue
			t.equal(_node_tex_path(r.find_child("Plate",true,false)),UI_DIR+"ad_ui_results_row_plate.png","AD-283 c) %s Plate texture" % r.name)
	t.equal(_node_tex_path(v.find_child("TipBox",true,false)),UI_DIR+"ad_ui_results_tip_plate.png","AD-283 c) TipBox plate texture")
	var dim = v.find_child("Dim",true,false)
	t.check(dim is ColorRect and dim.material == null,"AD-283 c) Dim is a flat ColorRect (no material)")
	t.check(v.find_child("Vignette",true,false) == null,"AD-283 c) no Vignette node")
	for pair in [["RunAgainButton","primary"],["MenuButton","secondary"]]:
		var b = v.find_child(pair[0],true,false)
		var sb: StyleBox = b.get_theme_stylebox("normal") if b is Button else null
		t.check(sb is StyleBoxTexture,"AD-283 c) %s normal is a StyleBoxTexture" % pair[0])
		if sb is StyleBoxTexture:
			t.equal(_tpath(sb.texture),UI_DIR+"ad_ui_results_button_%s.png" % pair[1],"AD-283 c) %s normal texture" % pair[0])
	_free_views()

func test_ad_283_d_assets_exported(t) -> void:
	for n in ["banner_victory","banner_fallen","card_9slice","card_socket","row_divider","row_plate","stage_9slice","tip_plate","button_primary","button_secondary"]:
		var p := UI_DIR + "ad_ui_results_%s.png" % n
		t.check(ResourceLoader.exists(p),"AD-283 d) exists "+p)
	t.check(ResourceLoader.exists(ICO_ATLAS),"AD-283 d) exists "+ICO_ATLAS)
	t.check(FileAccess.file_exists(ICO_INDEX),"AD-283 d) exists "+ICO_INDEX)
	t.check(ResourceLoader.exists("res://art/export/chr/ad_chr_mage_results.png"),"AD-283 d) exists res://art/export/chr/ad_chr_mage_results.png")
	t.check(ResourceLoader.exists("res://art/export/prp/ad_prp_results_pedestal.png"),"AD-283 d) exists res://art/export/prp/ad_prp_results_pedestal.png")

# ---- AD-285: room label under results, element icon for damage, tip text contrast ----
const COMBAT_CANVAS_PATH := "res://ui/combat_canvas.gd"
const ELEMENT_ICON_ATLAS := "res://art/export/ico/ad_ico_atlas_demo.png"
const ELEMENT_ICON_INDEX := "res://art/export/ico/ad_ico_atlas_demo_index.json"
const TIP_PLATE_PATH := "res://art/export/ui/ad_ui_results_tip_plate.png"

# WCAG relative luminance of an sRGB colour (0..1 channels).
func _rel_lum(c: Color) -> float:
	var lin := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * lin.call(c.r) + 0.7152 * lin.call(c.g) + 0.0722 * lin.call(c.b)

func _contrast(a: Color, b: Color) -> float:
	var la := _rel_lum(a)
	var lb := _rel_lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

func test_ad_285_a_room_label_hidden(t) -> void:
	# The room label (stage / room id) is drawn by the canvas's SlotHUD; it must not draw while results cover the arena.
	var canvas = load(COMBAT_CANVAS_PATH).new()
	Engine.get_main_loop().root.add_child(canvas)
	t.check(canvas.has_method("set_results_open"),"AD-285 a) CombatCanvas.set_results_open exists")
	if canvas.has_method("set_results_open"):
		canvas.set_results_open(false)
		t.check(canvas.slot_hud != null and canvas.slot_hud.visible,"AD-285 a) room label HUD drawn during play")
		canvas.set_results_open(true)
		t.check(canvas.slot_hud != null and not canvas.slot_hud.visible,"AD-285 a) no room label drawn while the results screen is open")
		t.check(canvas.get("results_open") == true,"AD-285 a) results_open flag set")
		canvas.set_results_open(false)
		t.check(canvas.slot_hud.visible,"AD-285 a) room label HUD back after results close")
	Engine.get_main_loop().root.remove_child(canvas)
	canvas.free()

func test_ad_285_b_damage_icon(t) -> void:
	var keys = RunSummary.get("ICON_KEYS")
	t.check(keys is Dictionary and not keys.has("damage"),"AD-285 b) damage row has no results-atlas key")
	t.equal(RunSummary.damage_icon_element({"fire":10.0,"lightning":30.0}),"lightning","AD-285 b) damage icon is the dominant element")
	t.equal(RunSummary.damage_icon_element({}),"fire","AD-285 b) no damage -> fire icon fallback")
	var idx = JSON.parse_string(FileAccess.get_file_as_string(ELEMENT_ICON_INDEX))
	var icons: Dictionary = idx.get("icons",{}) if idx is Dictionary else {}
	for el in ["fire","water","lightning"]:
		var tex = RunSummary.element_icon_texture(el)
		var nm: String = "ad_ico_" + str(el)
		t.check(icons.has(nm),"AD-285 b) element index has "+nm)
		t.check(tex is AtlasTexture and _tpath(tex.atlas) == ELEMENT_ICON_ATLAS,"AD-285 b) element_icon_texture(%s) from the demo atlas" % el)
		if tex is AtlasTexture and icons.has(nm):
			t.equal(tex.region,Rect2(icons[nm]["x"],icons[nm]["y"],16,16),"AD-285 b) element_icon_texture(%s) region" % el)
	var v := _view(t,false,Vector2i(1280,720),"AD-285 b)")
	if v != null:
		var dmg = v.find_child("row_damage",true,false)
		var best = v.find_child("row_best_hit",true,false)
		var dic = dmg.find_child("Icon",true,false) if dmg != null else null
		var bic = best.find_child("Icon",true,false) if best != null else null
		t.check(dic is TextureRect and dic.texture is AtlasTexture,"AD-285 b) damage row has an icon texture")
		t.check(bic is TextureRect and bic.texture is AtlasTexture,"AD-285 b) best-hit row has an icon texture")
		if dic is TextureRect and bic is TextureRect and dic.texture is AtlasTexture and bic.texture is AtlasTexture:
			t.check(_tpath(dic.texture.atlas) != _tpath(bic.texture.atlas) or dic.texture.region != bic.texture.region,"AD-285 b) damage and best-hit rows use different icons")
			t.check(_tpath(dic.texture.atlas) == ELEMENT_ICON_ATLAS and dic.texture.region == RunSummary.element_icon_texture("lightning").region,"AD-285 b) damage row shows the dominant element (lightning) icon")
	_free_views()

func test_ad_285_c_tip_contrast(t) -> void:
	var tip_tex = load(TIP_PLATE_PATH) # imported texture (Image.load_from_file on res:// logs an engine warning)
	var img: Image = tip_tex.get_image() if tip_tex is Texture2D else null
	t.check(img != null and not img.is_empty(),"AD-285 c) tip plate image loads")
	var v := _view(t,false,Vector2i(1280,720),"AD-285 c)")
	if v != null and img != null and not img.is_empty():
		for n in ["TipHeader","TipLabel"]:
			var l = v.find_child(n,true,false)
			t.check(l is Label,"AD-285 c) %s is a Label" % n)
			if l is Label:
				var ink: Color = l.get_theme_color("font_color")
				var worst := 99.0
				# Worst case over every opaque pixel inside the plate's 9-slice content area (margins L18 T6 R6 B6).
				for x in range(18, img.get_width() - 6):
					for y in range(6, img.get_height() - 6):
						var p := img.get_pixel(x, y)
						if p.a >= 0.5:
							worst = minf(worst, _contrast(ink, p))
				t.check(worst >= 4.5,"AD-285 c) %s text on tip plate contrast %.2f >= 4.5" % [n, worst])
	_free_views()
