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

# ---- AD-279: real presentation ------------------------------------------------------------------
const SkinA = preload("res://ui/skin_a.gd")
const PixelTheme = preload("res://ui/pixel_theme.gd")
const InputActions = preload("res://ui/input_actions.gd")
const ICON_ATLAS_PATH := "res://art/export/ico/ad_ico_atlas_demo.png"
const ICON_INDEX_PATH := "res://art/export/ico/ad_ico_atlas_demo_index.json"
const PANEL_PATH := "res://art/export/ui/arc_ui_panel_9slice.png"
const PORTRAIT_PATH := "res://art/export/por/ad_por_mage_32.png"
const ENEMY_DIR := "res://art/export/enm/"
## Art is resolved by key so AD-283 can swap it by editing this table only (value = icon name in the demo icon atlas).
## Gaps for game-art rows (closest existing icon used meanwhile): rooms_cleared (door/room), best_hit (fist/star),
## damage (generic damage), tip (lightbulb), cause (skull / generic enemy), kills (skull), a pixel-font FontFile
## (art/export/fnt only has bitmap atlases, so labels use the engine font).
const ICON_KEYS := {
	"rooms_cleared": "dash", "time": "timer", "coins": "coin", "best_hit": "on_hit", "combos": "chain",
	"damage": "force", "tip": "upgrade", "cause": "undiscovered", "kills": "on_kill", "spells": "projectile",
}
const ELEMENT_COLORS := {"fire": Color("#e8742a"), "water": Color("#3f8fd8"), "lightning": Color("#f2d544"),
	"cold": Color("#8fd8e8"), "force": Color("#b07ad8")}
const DIM_COLOR := Color(0, 0, 0, 0.6)
static var _icon_index: Dictionary = {}

static func _icons() -> Dictionary:
	if _icon_index.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ICON_INDEX_PATH))
		_icon_index = parsed.get("icons", {}) if typeof(parsed) == TYPE_DICTIONARY else {}
	return _icon_index

## Icon for an ICON_KEYS key (16x16 region of the exported icon atlas).
static func icon_texture(key: String) -> Texture2D:
	var icons := _icons()
	var name := "ad_ico_" + str(ICON_KEYS.get(key, "undiscovered"))
	if not icons.has(name):
		name = "ad_ico_undiscovered"
	var t := AtlasTexture.new()
	t.atlas = load(ICON_ATLAS_PATH)
	if icons.has(name):
		var r: Dictionary = icons[name]
		t.region = Rect2(r["x"], r["y"], r["w"], r["h"])
	return t

## Enemy sprite (first exported frame) for a death cause; the generic cause icon when no export exists.
static func enemy_texture(cause: String) -> Texture2D:
	var png := "%sad_enm_%s.png" % [ENEMY_DIR, cause]
	if cause != "" and ResourceLoader.exists(png):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(png.replace(".png", ".json")))
		if typeof(parsed) == TYPE_DICTIONARY and parsed.get("frames", []) is Array and not parsed["frames"].is_empty():
			var f: Dictionary = parsed["frames"][0]["frame"]
			var t := AtlasTexture.new()
			t.atlas = load(png)
			t.region = Rect2(f["x"], f["y"], f["w"], f["h"])
			return t
	return icon_texture("cause")

static func _label(node_name: String, text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func _icon_rect(node_name: String, tex: Texture2D, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.texture = tex
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func _row(row_name: String, key: String, caption: String, value: String, s: int, px: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", 4 * s)
	row.add_child(_icon_rect("Icon", icon_texture(key), px))
	var name_l := _label("Name", caption.to_upper(), 7 * s, SkinA.label_color("normal"))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_l)
	row.add_child(_label("Value", value, 7 * s, SkinA.label_color("selected"), HORIZONTAL_ALIGNMENT_RIGHT))
	return row

## Short key/pad glyph for a ui_* action: "[Enter]" on keyboard, "(A)" / "(B)" once a gamepad was last used.
static func glyph_text(action: String) -> String:
	if InputActions.pad_last_used:
		return "(A)" if action == "ui_accept" else "(B)"
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var code: int = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
				return "[%s]" % OS.get_keycode_string(code)
	return "[Enter]" if action == "ui_accept" else "[Esc]"

static func _button(node_name: String, text: String, action: String, s: int, on_press: Callable, director) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(100 * s, 20 * s)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 7 * s)
	if director != null:
		director.bind_button(b, "ui.cancel" if action == "ui_cancel" else "ui.confirm")
	if on_press.is_valid():
		b.pressed.connect(on_press)
	# Keep text and glyph clear of the 9-slice end caps (focus/hover styles).
	var th := PixelTheme.make()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var src = th.get_stylebox(st, b.get_class())
		if src != null:
			var sb: StyleBox = src.duplicate()
			sb.content_margin_left = 10 * s
			sb.content_margin_right = 10 * s
			b.add_theme_stylebox_override(st, sb)
	var g := _label("Glyph", glyph_text(action), 7 * s, SkinA.label_color("hover"), HORIZONTAL_ALIGNMENT_RIGHT)
	g.anchor_left = 1.0
	g.anchor_right = 1.0
	g.anchor_top = 0.0
	g.anchor_bottom = 1.0
	g.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	g.offset_left = -12 * s
	g.offset_right = -12 * s
	b.add_child(g)
	return b

## Presentation of the run summary. opts (all optional): director, run_again_text, on_run_again, on_menu,
## on_retry, on_scriptorium (Callables), footer (String). Text-safe band above the header is left for a future banner.
static func build_view(stats: Dictionary, won: bool, card: Dictionary, vp: Vector2i, opts: Dictionary = {}) -> Control:
	var s := maxi(1, vp.y / 360)
	var px := 16 * ((s + 1) / 2)
	var pad := SkinA.label_color("normal")
	var lb: Dictionary = opts.get("labels", {})
	var inner_w := 264 * s # card content width
	var root := Control.new()
	root.name = "RunSummaryView"
	root.theme = PixelTheme.make()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM_COLOR
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	# Card: centred by anchors, 9-slice from art/export/ui.
	var w := 280 * s
	var h := mini(vp.y - 16 * s, 300 * s)
	var panel := PanelContainer.new()
	panel.name = "Card"
	var sb := StyleBoxTexture.new()
	sb.texture = load(PANEL_PATH)
	sb.set_texture_margin_all(4)
	sb.set_content_margin_all(8 * s)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -w / 2
	panel.offset_right = w / 2
	panel.offset_top = -h / 2
	panel.offset_bottom = h / 2
	panel.custom_minimum_size = Vector2(w, h)
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.name = "Content"
	col.add_theme_constant_override("separation", 4 * s)
	panel.add_child(col)
	# Header block: portrait + caption / header / map reached.
	var head := HBoxContainer.new()
	head.name = "HeaderRow"
	head.add_theme_constant_override("separation", 8 * s)
	var portrait := _icon_rect("Portrait", load(PORTRAIT_PATH), 32 * s)
	head.add_child(portrait)
	var titles := VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_child(_label("RunTitle", _t("run.summary.title_win" if won else "run.summary.title_lose"), 7 * s, SkinA.label_color("disabled")))
	titles.add_child(_label("Header", "VICTORY" if won else "YOU DIED", 14 * s, SkinA.label_color("selected")))
	var map_text := str(stats.get("map", ""))
	if map_text.strip_edges() == "":
		map_text = _t("run.death_card.room") % int(card.get("room_reached", int(stats.get("rooms_cleared", 0)) + 1))
	titles.add_child(_label("MapReached", map_text, 7 * s, pad))
	head.add_child(titles)
	col.add_child(head)
	if not won:
		var cause := str(card.get("cause", stats.get("cause", "")))
		var cause_row := HBoxContainer.new()
		cause_row.name = "CauseRow"
		cause_row.add_theme_constant_override("separation", 4 * s)
		cause_row.add_child(_icon_rect("CauseIcon", enemy_texture(cause), 32 * ((s + 1) / 2)))
		var enemy_key := "compendium.enemy." + cause
		var cause_text := _t("run.death_card.cause_unknown")
		if cause != "" and cause != "unknown" and _t(enemy_key) != enemy_key:
			cause_text = _t("run.death_card.cause") % _t(enemy_key)
		var cn := _label("CauseName", cause_text, 7 * s, SkinA.label_color("selected"))
		cn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cause_row.add_child(cn)
		col.add_child(cause_row)
	# Stats: the three that matter first (rooms, time, coins), then the detail rows.
	var rows := VBoxContainer.new()
	rows.name = "StatRows"
	rows.add_theme_constant_override("separation", 2 * s)
	col.add_child(rows)
	var secs := int(float(stats.get("seconds", 0.0)))
	rows.add_child(_row("row_rooms_cleared", "rooms_cleared", str(lb.get("rooms_cleared", _t("run.summary.l_rooms"))), "%d" % int(stats.get("rooms_cleared", 0)), s, px))
	rows.add_child(_row("row_time", "time", str(lb.get("time", _t("run.summary.l_time"))), "%d:%02d" % [secs / 60, secs % 60], s, px))
	rows.add_child(_row("row_coins", "coins", str(lb.get("coins", _t("run.summary.l_coins_earned"))), "%d" % int(stats.get("coins_earned", 0)), s, px))
	rows.add_child(_row("row_best_hit", "best_hit", str(lb.get("best_hit", _t("run.summary.l_best_hit"))), "%d" % int(round(float(stats.get("best_hit", 0.0)))), s, px))
	rows.add_child(_row("row_combos", "combos", str(lb.get("combos", _t("run.summary.l_combos"))), "%d" % int(stats.get("combos_landed_total", 0)), s, px))
	var by_el: Dictionary = stats.get("damage_by_element", {})
	var total := 0.0
	for el in by_el:
		total += maxf(0.0, float(by_el[el]))
	var dmg := VBoxContainer.new()
	dmg.name = "row_damage"
	var line := _row("line", "damage", str(lb.get("damage", _t("run.summary.l_damage"))), "%d" % int(round(total)), s, px)
	dmg.add_child(line)
	var bar := HBoxContainer.new()
	bar.name = "ElementBar"
	bar.add_theme_constant_override("separation", 0)
	bar.custom_minimum_size = Vector2(0, 4 * s)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var legend: Array = []
	for el in by_el:
		var v := float(by_el[el])
		if v <= 0.0:
			continue
		var seg := ColorRect.new()
		seg.name = "seg_" + str(el)
		seg.color = ELEMENT_COLORS.get(str(el), pad)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.size_flags_stretch_ratio = v
		seg.tooltip_text = "%s %d" % [str(el), int(round(v))]
		bar.add_child(seg)
		legend.append("%s %d" % [str(el).to_upper(), int(round(v))])
	dmg.add_child(bar)
	if not legend.is_empty():
		var leg := _label("ElementLegend", "  ".join(legend), 7 * s, pad)
		leg.clip_text = true
		dmg.add_child(leg)
	rows.add_child(dmg)
	if stats.has("kills"):
		rows.add_child(_row("row_kills", "kills", str(lb.get("kills", _t("run.summary.l_kills"))), "%d" % int(stats["kills"]), s, px))
	if stats.has("spells_used"):
		rows.add_child(_row("row_spells", "spells", str(lb.get("spells", _t("run.summary.l_spells"))), "%d" % int(stats["spells_used"]), s, px))
	# Tip in its own framed box.
	var tip_box := PanelContainer.new()
	tip_box.name = "TipBox"
	tip_box.add_theme_stylebox_override("panel", SkinA.stylebox("ad_ui_panel_inset", 4 * s))
	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override("separation", 6 * s)
	tip_row.add_child(_icon_rect("TipIcon", icon_texture("tip"), px))
	var tip_col := VBoxContainer.new()
	tip_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_col.add_child(_label("TipHeader", _t("run.summary.tip_header").to_upper(), 7 * s, SkinA.label_color("disabled")))
	var tip_key := str(stats.get("tip_key", ""))
	var tip := _label("TipLabel", _t(tip_key if tip_key != "" else "run.summary.tip.fallback"), 7 * s, pad)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(inner_w - 14 * s - px - 6 * s, 14 * s)
	tip_col.add_child(tip)
	tip_row.add_child(tip_col)
	tip_box.add_child(tip_row)
	col.add_child(tip_box)
	# Buttons.
	var director = opts.get("director", null)
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 8 * s)
	var again := _button("RunAgainButton", str(opts.get("run_again_text", _t("run.btn.run_again").to_upper())), "ui_accept", s, opts.get("on_run_again", Callable()), director)
	var menu := _button("MenuButton", str(opts.get("menu_text", _t("run.btn.menu").to_upper())), "ui_cancel", s, opts.get("on_menu", Callable()), director)
	buttons.add_child(again)
	buttons.add_child(menu)
	col.add_child(buttons)
	var chain: Array = [again, menu]
	if opts.has("on_retry") or opts.has("on_scriptorium"):
		var extras := HBoxContainer.new()
		extras.name = "Extras"
		extras.add_theme_constant_override("separation", 8 * s)
		if opts.has("on_retry"):
			var retry := Button.new()
			retry.name = "RetryButton"
			retry.text = str(opts.get("retry_text", _t("run.btn.retry").to_upper()))
			chain.append(retry)
			extras.add_child(retry)
			_style_extra(retry, s, opts["on_retry"], director)
		if opts.has("on_scriptorium"):
			var scr := Button.new()
			scr.name = "ScriptoriumButton"
			scr.text = str(opts.get("scriptorium_text", _t("run.btn.scriptorium").to_upper()))
			chain.append(scr)
			extras.add_child(scr)
			_style_extra(scr, s, opts["on_scriptorium"], director)
		col.add_child(extras)
	if str(opts.get("footer", "")) != "":
		var foot := _label("Footer", str(opts["footer"]), 7 * s, SkinA.label_color("disabled"), HORIZONTAL_ALIGNMENT_CENTER)
		foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		foot.custom_minimum_size = Vector2(inner_w, 0)
		col.add_child(foot)
	# Focus ring: wrap-around links so keyboard and gamepad reach every button.
	for i in chain.size():
		var b: Button = chain[i]
		var prev: NodePath = b.get_path_to(chain[(i - 1 + chain.size()) % chain.size()])
		var next: NodePath = b.get_path_to(chain[(i + 1) % chain.size()])
		b.focus_neighbor_left = prev
		b.focus_neighbor_top = prev
		b.focus_neighbor_right = next
		b.focus_neighbor_bottom = next
		b.focus_previous = prev
		b.focus_next = next
	# Run again is the default focus (death and win: it is the first button).
	root.ready.connect(func(): again.grab_focus())
	return root

static func _style_extra(b: Button, s: int, on_press: Callable, director) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(100 * s, 16 * s)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 7 * s)
	if director != null:
		director.bind_button(b, "ui.confirm")
	if on_press.is_valid():
		b.pressed.connect(on_press)

static func _t(key: String) -> String:
	return TranslationServer.translate(key)
