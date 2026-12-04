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
const ICON_ATLAS_PATH := "res://art/export/ico/ad_ico_results_atlas_16.png"
const ICON_INDEX_PATH := "res://art/export/ico/ad_ico_results_atlas_16_index.json"
const PORTRAIT_PATH := "res://art/export/por/ad_por_mage_32.png"
const ENEMY_DIR := "res://art/export/enm/"
## AD-283: AD-280 results art (unchanged exports). Frame rects come from the sheet JSONs (internal 1x pixels).
const UI_DIR := "res://art/export/ui/"
const MAGE_PATH := "res://art/export/chr/ad_chr_mage_results.png"
const PEDESTAL_PATH := "res://art/export/prp/ad_prp_results_pedestal.png"
const BANNER_SIZE := Vector2(208, 40)
const BANNER_TEXT_BAND := Rect2(40, 11, 128, 18)
const BANNER_INTRO_MS := [80, 80, 140]
const MAGE_FRAME := Vector2(32, 48)
const MAGE_PIVOT := Vector2(12, 46)
const PEDESTAL_FRAME := Vector2(48, 16)
const PEDESTAL_STAND := Vector2(24, 6)
const BTN_FRAME := Vector2(36, 28)
const BTN_STATES := ["normal", "hover", "focus", "pressed"] # sheet order: normal, hover, focused, pressed
## Art is resolved by key (value = icon name in ad_ico_results_atlas_16 without the "ad_ico_" prefix).
## The set has no lightbulb: the tip plate carries its own rune seal, `tip` resolves the unlock padlock.
## AD-285: the damage row has no results-atlas key; it shows the dominant element's icon (element_icon_texture).
const ICON_KEYS := {
	"rooms_cleared": "res_depth", "time": "res_time", "coins": "res_coins", "best_hit": "res_damage", "combos": "res_combo",
	"tip": "res_unlock", "cause": "res_death", "kills": "res_enemies", "spells": "res_spells",
}
## AD-285: element icons from the shared HUD atlas (16x16 cells, ad_ico_<element>); fallback when no damage is recorded.
const ELEMENT_ICON_ATLAS_PATH := "res://art/export/ico/ad_ico_atlas_demo.png"
const ELEMENT_ICON_INDEX_PATH := "res://art/export/ico/ad_ico_atlas_demo_index.json"
const DAMAGE_ICON_FALLBACK := "fire"
## AD-285: dark brown ink for the tip text on the tan tip plate (>= 6:1 on the plate's interior; the cream label colour was 2.3:1).
const TIP_INK := Color("#2a1c0c")
const ELEMENT_COLORS := {"fire": Color("#e8742a"), "water": Color("#3f8fd8"), "lightning": Color("#f2d544"),
	"cold": Color("#8fd8e8"), "force": Color("#b07ad8")}
const DIM_COLOR := Color(0, 0, 0, 0.6)
static var _icon_index: Dictionary = {}
static var _element_index: Dictionary = {}

static func _icons() -> Dictionary:
	if _icon_index.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ICON_INDEX_PATH))
		_icon_index = parsed.get("icons", {}) if typeof(parsed) == TYPE_DICTIONARY else {}
	return _icon_index

## Icon for an ICON_KEYS key (16x16 region of the exported icon atlas).
static func icon_texture(key: String) -> Texture2D:
	var icons := _icons()
	var name := "ad_ico_" + str(ICON_KEYS.get(key, "res_death"))
	if not icons.has(name):
		name = "ad_ico_res_death"
	var t := AtlasTexture.new()
	t.atlas = load(ICON_ATLAS_PATH)
	if icons.has(name):
		var r: Dictionary = icons[name]
		t.region = Rect2(r["x"], r["y"], r["w"], r["h"])
	return t

static func _element_icons() -> Dictionary:
	if _element_index.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELEMENT_ICON_INDEX_PATH))
		_element_index = parsed.get("icons", {}) if typeof(parsed) == TYPE_DICTIONARY else {}
	return _element_index

## AD-285: 16x16 icon of one element (ad_ico_fire / water / lightning / cold / force); fire when the element has no icon.
static func element_icon_texture(element: String) -> Texture2D:
	var icons := _element_icons()
	var name := "ad_ico_" + element
	if not icons.has(name):
		name = "ad_ico_" + DAMAGE_ICON_FALLBACK
	var t := AtlasTexture.new()
	t.atlas = load(ELEMENT_ICON_ATLAS_PATH)
	if icons.has(name):
		var r: Dictionary = icons[name]
		t.region = Rect2(r["x"], r["y"], r["w"], r["h"])
	return t

## AD-285: the element that dealt the most damage (ties: alphabetical); fire when nothing was dealt.
static func damage_icon_element(by_element: Dictionary) -> String:
	var best := ""
	var best_value := 0.0
	var names := by_element.keys()
	names.sort()
	for el in names:
		var v := float(by_element[el])
		if v > best_value:
			best = str(el)
			best_value = v
	return best if best != "" else DAMAGE_ICON_FALLBACK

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

## AD-283: StyleBoxTexture from an AD-280 sheet (region = one frame, margins L,T,R,B in source pixels, no content margin).
static func _sbt(file: String, region: Rect2, m: Array, content: Array = [0, 0, 0, 0]) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + file)
	if region.size != Vector2.ZERO:
		sb.region_rect = region
	sb.texture_margin_left = m[0]
	sb.texture_margin_top = m[1]
	sb.texture_margin_right = m[2]
	sb.texture_margin_bottom = m[3]
	sb.content_margin_left = content[0]
	sb.content_margin_top = content[1]
	sb.content_margin_right = content[2]
	sb.content_margin_bottom = content[3]
	return sb

## Frames are laid out in 1x art pixels and scaled by s, so nine-slice borders and ornaments keep the art's pixel size.
static func _scaled(c: Control, internal: Vector2, s: int) -> void:
	c.custom_minimum_size = internal
	c.size = internal
	c.scale = Vector2(s, s)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Puts unscaled content on a scaled frame: `body` has the frame's inner size in real pixels and cancels the frame scale.
static func _inner(body: Control, inner_internal: Vector2, s: int) -> Control:
	var wrap := Control.new()
	wrap.name = "Inner"
	wrap.custom_minimum_size = inner_internal
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.scale = Vector2(1.0 / s, 1.0 / s)
	body.position = Vector2.ZERO
	body.size = inner_internal * s
	wrap.add_child(body)
	return wrap

## Layout slot of real-pixel size holding a scaled frame.
static func _slot(frame: Control, internal: Vector2, s: int) -> Control:
	var slot := Control.new()
	slot.name = "Slot"
	slot.custom_minimum_size = internal * s
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(frame)
	return slot

static func _sprite(path: String, region: Rect2, pos: Vector2, pose: String) -> TextureRect:
	var t := AtlasTexture.new()
	t.atlas = load(path)
	t.region = region
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = region.size
	r.set_meta("pose", pose)
	return r

## Loops `frames` (column indexes of a horizontal sheet) on an AtlasTexture region, one Timer per sprite.
static func _animate(r: TextureRect, frames: Array, frame_size: Vector2, seconds: float) -> void:
	var tm := Timer.new()
	tm.name = "AnimTimer"
	tm.wait_time = seconds
	tm.autostart = true
	var i := [0]
	tm.timeout.connect(func():
		i[0] = (i[0] + 1) % frames.size()
		(r.texture as AtlasTexture).region = Rect2(Vector2(frames[i[0]] * frame_size.x, 0), frame_size))
	r.add_child(tm)

static func _row(row_name: String, key: String, caption: String, value: String, s: int, width: int = 272, icon: Texture2D = null) -> Control:
	var row := Control.new()
	row.name = row_name
	row.custom_minimum_size = Vector2(width * s, 18 * s)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := PanelContainer.new()
	plate.name = "Plate"
	plate.add_theme_stylebox_override("panel", _sbt("ad_ui_results_row_plate.png", Rect2(0, 0, 48, 18), [20, 4, 4, 4]))
	_scaled(plate, Vector2(width, 18), s)
	row.add_child(plate)
	var cells := HBoxContainer.new()
	cells.name = "Cells"
	cells.add_theme_constant_override("separation", 7 * s) # label starts 24 px into the plate, as in the AD-280 layout
	cells.position = Vector2(s, s)
	cells.size = Vector2((width - 8) * s, 16 * s)
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells.add_child(_icon_rect("Icon", icon if icon != null else icon_texture(key), 16 * s))
	var name_l := _label("Name", caption.to_upper(), 7 * s, SkinA.label_color("normal"))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cells.add_child(name_l)
	cells.add_child(_label("Value", value, 7 * s, SkinA.label_color("selected"), HORIZONTAL_ALIGNMENT_RIGHT))
	row.add_child(cells)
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

## AD-280 button (primary / secondary): a Button drawn at 1x art pixels and scaled by s; its caption and glyph are
## separate unscaled labels so the text stays crisp. Add `b.get_meta("slot")` to the layout, not `b`.
static func _button(node_name: String, text: String, action: String, s: int, on_press: Callable, director,
		kind: String = "primary", size: Vector2 = Vector2(124, 28), with_glyph: bool = true) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.clip_text = true # the hidden button text must not widen the scaled button
	b.add_theme_font_size_override("font_size", 7 * s)
	for i in BTN_STATES.size():
		var sb := _sbt("ad_ui_results_button_%s.png" % kind, Rect2(Vector2(i * BTN_FRAME.x, 0), BTN_FRAME), [8, 8, 8, 8])
		b.add_theme_stylebox_override(BTN_STATES[i], sb)
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color(0, 0, 0, 0)) # the Caption label draws the text
	_scaled(b, size, s)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var ink := Color("#f4f0e6") if kind == "primary" else SkinA.label_color("normal")
	var shadow := Color("#05060a")
	var glyph_w := 44 * s if with_glyph else 0
	var cap := _label("cap", text, 7 * s, ink, HORIZONTAL_ALIGNMENT_LEFT if with_glyph else HORIZONTAL_ALIGNMENT_CENTER)
	cap.name = "Caption"
	cap.add_theme_color_override("font_shadow_color", shadow)
	cap.add_theme_constant_override("shadow_offset_x", s)
	cap.add_theme_constant_override("shadow_offset_y", s)
	cap.scale = Vector2(1.0 / s, 1.0 / s)
	cap.position = Vector2(10, 0) # parent (button) space is 1x art pixels
	cap.size = Vector2((size.x - 20) * s - glyph_w, size.y * s)
	cap.clip_text = true
	b.add_child(cap)
	if with_glyph:
		var g := _label("Glyph", glyph_text(action), 7 * s, SkinA.label_color("hover"), HORIZONTAL_ALIGNMENT_RIGHT)
		g.scale = Vector2(1.0 / s, 1.0 / s)
		g.position = Vector2(size.x - 10 - glyph_w / s, 0)
		g.size = Vector2(glyph_w, size.y * s)
		b.add_child(g)
	if director != null:
		director.bind_button(b, "ui.cancel" if action == "ui_cancel" else "ui.confirm")
	if on_press.is_valid():
		b.pressed.connect(on_press)
	b.set_meta("slot", _slot(b, size, s))
	return b

## Presentation of the run summary. opts (all optional): director, run_again_text, on_run_again, on_menu,
## on_retry, on_scriptorium (Callables), footer (String), labels, intro (bool, default true: banner intro frames).
## Layout is in 1x art pixels (640x360 reference) scaled by s = viewport height / 360.
static func build_view(stats: Dictionary, won: bool, card: Dictionary, vp: Vector2i, opts: Dictionary = {}) -> Control:
	var s := maxi(1, vp.y / 360)
	var pad := SkinA.label_color("normal")
	var lb: Dictionary = opts.get("labels", {})
	var card_size := Vector2(384, 320)
	var inner := Vector2(360, 288) # card content box (6 px border + margins)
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
	# Card: ornamented 9-slice (margins 16), centred by anchors; frame at 1x art pixels scaled by s.
	var panel := PanelContainer.new()
	panel.name = "Card"
	panel.add_theme_stylebox_override("panel", _sbt("ad_ui_results_card_9slice.png", Rect2(), [16, 16, 16, 16], [12, 22, 12, 10]))
	_scaled(panel, card_size, s)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -card_size.x * s / 2
	panel.offset_right = panel.offset_left + card_size.x
	panel.offset_top = -card_size.y * s / 2
	panel.offset_bottom = panel.offset_top + card_size.y
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.name = "Content"
	col.add_theme_constant_override("separation", 3 * s)
	panel.add_child(_inner(col, inner, s))
	var card_top := -card_size.y * s / 2
	# Banner on the card's top edge: socket seat, then the VICTORY / FALLEN ribbon (frame 2 settled; intro plays once).
	var socket := Panel.new()
	socket.name = "CardSocket"
	socket.add_theme_stylebox_override("panel", _sbt("ad_ui_results_card_socket.png", Rect2(), [16, 0, 16, 0]))
	_scaled(socket, Vector2(128, 12), s)
	socket.anchor_left = 0.5
	socket.anchor_right = 0.5
	socket.anchor_top = 0.5
	socket.anchor_bottom = 0.5
	socket.offset_left = -64 * s
	socket.offset_right = -64 * s + 128
	socket.offset_top = card_top - 5 * s
	socket.offset_bottom = card_top - 5 * s + 12
	root.add_child(socket)
	var banner_sb := _sbt("ad_ui_results_banner_%s.png" % ("victory" if won else "fallen"), Rect2(Vector2(BANNER_SIZE.x * 2, 0), BANNER_SIZE), [0, 0, 0, 0])
	var banner := Panel.new()
	banner.name = "Banner"
	banner.add_theme_stylebox_override("panel", banner_sb)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.anchor_top = 0.5
	banner.anchor_bottom = 0.5
	banner.offset_left = -BANNER_SIZE.x * s / 2
	banner.offset_right = banner.offset_left + BANNER_SIZE.x * s
	banner.offset_top = card_top - 14 * s
	banner.offset_bottom = banner.offset_top + BANNER_SIZE.y * s
	root.add_child(banner)
	var header := _label("Header", "VICTORY" if won else "YOU DIED", 12 * s, Color("#f2d544") if won else Color("#e4e9f2"), HORIZONTAL_ALIGNMENT_CENTER)
	header.add_theme_color_override("font_shadow_color", Color("#3a2204") if won else Color("#05060a"))
	header.add_theme_constant_override("shadow_offset_x", s)
	header.add_theme_constant_override("shadow_offset_y", s)
	header.position = BANNER_TEXT_BAND.position * s
	header.size = BANNER_TEXT_BAND.size * s
	banner.add_child(header)
	if bool(opts.get("intro", true)):
		root.ready.connect(func():
			var set_frame := func(i: int): banner_sb.region_rect = Rect2(Vector2(BANNER_SIZE.x * i, 0), BANNER_SIZE)
			set_frame.call(0)
			var tw := root.create_tween()
			tw.tween_interval(BANNER_INTRO_MS[0] / 1000.0)
			tw.tween_callback(set_frame.bind(1))
			tw.tween_interval(BANNER_INTRO_MS[1] / 1000.0)
			tw.tween_callback(set_frame.bind(2)))
	# Body: hero stage + identity on the left, stat rows on the right.
	var body := HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 8 * s)
	col.add_child(body)
	var left := VBoxContainer.new()
	left.name = "Hero Column"
	left.add_theme_constant_override("separation", 3 * s)
	left.custom_minimum_size = Vector2(80 * s, 0)
	body.add_child(left)
	var stage := Panel.new()
	stage.name = "Stage"
	stage.add_theme_stylebox_override("panel", _sbt("ad_ui_results_stage_9slice.png", Rect2(), [4, 10, 4, 4]))
	_scaled(stage, Vector2(80, 76), s)
	var ped_pos := Vector2(16, 56) # 4 px above the stage bottom, centred
	var ped := _sprite(PEDESTAL_PATH, Rect2(Vector2(0 if won else PEDESTAL_FRAME.x, 0), PEDESTAL_FRAME), ped_pos, "victory" if won else "fallen")
	ped.name = "Pedestal"
	stage.add_child(ped)
	var hero_frames: Array = [0, 1, 2, 3] if won else [4, 5]
	var hero := _sprite(MAGE_PATH, Rect2(Vector2(hero_frames[0] * MAGE_FRAME.x, 0), MAGE_FRAME), ped_pos + PEDESTAL_STAND - MAGE_PIVOT, "victory" if won else "defeat")
	hero.name = "Hero"
	stage.add_child(hero)
	_animate(hero, hero_frames, MAGE_FRAME, 0.14 if won else 0.6)
	left.add_child(_slot(stage, Vector2(80, 76), s))
	var portrait := _icon_rect("Portrait", load(PORTRAIT_PATH), 32 * s)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(portrait)
	var run_title := _label("RunTitle", _t("run.summary.title_win" if won else "run.summary.title_lose"), 7 * s, SkinA.label_color("disabled"), HORIZONTAL_ALIGNMENT_CENTER)
	left.add_child(run_title)
	var map_text := str(stats.get("map", ""))
	if map_text.strip_edges() == "":
		map_text = _t("run.death_card.room") % int(card.get("room_reached", int(stats.get("rooms_cleared", 0)) + 1))
	var map_l := _label("MapReached", map_text, 7 * s, pad, HORIZONTAL_ALIGNMENT_CENTER)
	map_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_l.custom_minimum_size = Vector2(80 * s, 0)
	left.add_child(map_l)
	if not won:
		var cause := str(card.get("cause", stats.get("cause", "")))
		var cause_row := HBoxContainer.new()
		cause_row.name = "CauseRow"
		cause_row.add_theme_constant_override("separation", 3 * s)
		cause_row.add_child(_icon_rect("CauseIcon", enemy_texture(cause), 16 * s))
		var enemy_key := "compendium.enemy." + cause
		var cause_text := _t("run.death_card.cause_unknown")
		if cause != "" and cause != "unknown" and _t(enemy_key) != enemy_key:
			cause_text = _t("run.death_card.cause") % _t(enemy_key)
		var cn := _label("CauseName", cause_text, 7 * s, SkinA.label_color("selected"))
		cn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cn.custom_minimum_size = Vector2(58 * s, 0)
		cn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cause_row.add_child(cn)
		left.add_child(cause_row)
	# Stats: the three that matter first (rooms, time, coins), then the detail rows.
	var rows := VBoxContainer.new()
	rows.name = "StatRows"
	rows.add_theme_constant_override("separation", 1 * s)
	rows.custom_minimum_size = Vector2(272 * s, 0)
	body.add_child(rows)
	var secs := int(float(stats.get("seconds", 0.0)))
	rows.add_child(_row("row_rooms_cleared", "rooms_cleared", str(lb.get("rooms_cleared", _t("run.summary.l_rooms"))), "%d" % int(stats.get("rooms_cleared", 0)), s))
	rows.add_child(_row("row_time", "time", str(lb.get("time", _t("run.summary.l_time"))), "%d:%02d" % [secs / 60, secs % 60], s))
	rows.add_child(_row("row_coins", "coins", str(lb.get("coins", _t("run.summary.l_coins_earned"))), "%d" % int(stats.get("coins_earned", 0)), s))
	rows.add_child(_row("row_best_hit", "best_hit", str(lb.get("best_hit", _t("run.summary.l_best_hit"))), "%d" % int(round(float(stats.get("best_hit", 0.0)))), s))
	rows.add_child(_row("row_combos", "combos", str(lb.get("combos", _t("run.summary.l_combos"))), "%d" % int(stats.get("combos_landed_total", 0)), s))
	var by_el: Dictionary = stats.get("damage_by_element", {})
	var total := 0.0
	for el in by_el:
		total += maxf(0.0, float(by_el[el]))
	var dmg := VBoxContainer.new()
	dmg.name = "row_damage"
	dmg.add_theme_constant_override("separation", 0)
	dmg.add_child(_row("line", "damage", str(lb.get("damage", _t("run.summary.l_damage"))), "%d" % int(round(total)), s,
		272, element_icon_texture(damage_icon_element(by_el))))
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
		rows.add_child(_row("row_kills", "kills", str(lb.get("kills", _t("run.summary.l_kills"))), "%d" % int(stats["kills"]), s))
	if stats.has("spells_used"):
		rows.add_child(_row("row_spells", "spells", str(lb.get("spells", _t("run.summary.l_spells"))), "%d" % int(stats["spells_used"]), s))
	# Divider, then the tip on its own parchment plate (the plate carries its rune seal; the padlock TipIcon stays hidden).
	var div := Panel.new()
	div.name = "RowDivider"
	div.add_theme_stylebox_override("panel", _sbt("ad_ui_results_row_divider.png", Rect2(), [6, 0, 6, 0]))
	_scaled(div, Vector2(inner.x, 5), s)
	col.add_child(_slot(div, Vector2(inner.x, 5), s))
	var tip_box := PanelContainer.new()
	tip_box.name = "TipBox"
	tip_box.add_theme_stylebox_override("panel", _sbt("ad_ui_results_tip_plate.png", Rect2(), [18, 6, 6, 6], [20, 5, 6, 4]))
	var tip_size := Vector2(inner.x, 28) # two 7 px lines need ~19 px inside the 5+4 content margins
	_scaled(tip_box, tip_size, s)
	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override("separation", 4 * s)
	var tip_icon := _icon_rect("TipIcon", icon_texture("tip"), 16 * s)
	tip_icon.visible = false
	tip_row.add_child(tip_icon)
	var tip_col := VBoxContainer.new()
	tip_col.add_theme_constant_override("separation", 0)
	tip_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_col.add_child(_label("TipHeader", _t("run.summary.tip_header").to_upper(), 7 * s, TIP_INK))
	var tip_key := str(stats.get("tip_key", ""))
	var tip := _label("TipLabel", _t(tip_key if tip_key != "" else "run.summary.tip.fallback"), 7 * s, TIP_INK)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2((tip_size.x - 26) * s, 0)
	tip_col.add_child(tip)
	tip_row.add_child(tip_col)
	tip_box.add_child(_inner(tip_row, Vector2(tip_size.x - 26, tip_size.y - 9), s))
	col.add_child(_slot(tip_box, tip_size, s))
	# Buttons: AD-280 primary / secondary art.
	var director = opts.get("director", null)
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12 * s)
	var again := _button("RunAgainButton", str(opts.get("run_again_text", _t("run.btn.run_again").to_upper())), "ui_accept", s, opts.get("on_run_again", Callable()), director, "primary")
	var menu := _button("MenuButton", str(opts.get("menu_text", _t("run.btn.menu").to_upper())), "ui_cancel", s, opts.get("on_menu", Callable()), director, "secondary")
	buttons.add_child(again.get_meta("slot"))
	buttons.add_child(menu.get_meta("slot"))
	col.add_child(buttons)
	var chain: Array = [again, menu]
	if opts.has("on_retry") or opts.has("on_scriptorium"):
		var extras := HBoxContainer.new()
		extras.name = "Extras"
		extras.alignment = BoxContainer.ALIGNMENT_CENTER
		extras.add_theme_constant_override("separation", 12 * s)
		if opts.has("on_retry"):
			var retry := _button("RetryButton", str(opts.get("retry_text", _t("run.btn.retry").to_upper())), "ui_accept", s, opts["on_retry"], director, "secondary", Vector2(124, 28), false)
			chain.append(retry)
			extras.add_child(retry.get_meta("slot"))
		if opts.has("on_scriptorium"):
			var scr := _button("ScriptoriumButton", str(opts.get("scriptorium_text", _t("run.btn.scriptorium").to_upper())), "ui_accept", s, opts["on_scriptorium"], director, "secondary", Vector2(124, 28), false)
			chain.append(scr)
			extras.add_child(scr.get_meta("slot"))
		col.add_child(extras)
	if str(opts.get("footer", "")) != "":
		var foot := _label("Footer", str(opts["footer"]), 7 * s, SkinA.label_color("disabled"), HORIZONTAL_ALIGNMENT_CENTER)
		foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		foot.custom_minimum_size = Vector2(inner.x * s, 0)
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

static func _t(key: String) -> String:
	return TranslationServer.translate(key)
