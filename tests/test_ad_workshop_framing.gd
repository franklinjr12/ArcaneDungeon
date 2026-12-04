extends RefCounted
## AD-289: workshop framing. Room fills the play area at an integer scale, the side panel opens on demand and
## never covers the desk/mage, the banner sits above the room, no debug stats line, pixel theme text.
const RUN := "res://ui/run_controller.gd"
const CANVAS := "res://ui/sandbox_canvas.gd"
const RunnerScript = preload("res://magic/runtime/spell_runner.gd")
const VIEWS := [Vector2(1280, 720), Vector2(1920, 1080)]

func run(t) -> void:
	test_ad_289_a_room_fills_play_area_integer_scale(t)
	test_ad_289_b_panel_opens_on_demand_and_never_covers_desk_or_mage(t)
	test_ad_289_c_banner_does_not_intersect_room(t)
	test_ad_289_d_no_debug_stats_in_normal_play(t)
	test_ad_289_e_panel_and_banner_use_pixel_theme(t)
	test_ad_289_f_no_debug_label_in_normal_play(t)

func _has(script, name: String) -> bool:
	return script != null and script.has_method(name)

func _frame(script, view: Vector2) -> Dictionary:
	return script.workshop_frame(view)

func test_ad_289_a_room_fills_play_area_integer_scale(t) -> void:
	var script = load(RUN)
	var ok := _has(script, "workshop_frame")
	t.check(ok, "test_ad_289_a run_controller has static workshop_frame")
	var src := FileAccess.get_file_as_string(RUN)
	var base: Vector2 = script.TEST_RANGE_SIZE if script != null else Vector2(916, 650)
	if ok:
		for view in VIEWS:
			var f: Dictionary = _frame(script, view)
			var room: Rect2 = f.get("room", Rect2())
			var sc = f.get("scale", 0)
			t.check(typeof(sc) == TYPE_INT and sc >= 1, "test_ad_289_a scale is int >= 1 at %s" % view)
			if typeof(sc) == TYPE_INT and sc >= 1:
				t.check(room.size == base * float(sc), "test_ad_289_a room size == base*scale at %s" % view)
			t.check(Rect2(Vector2.ZERO, view).encloses(room), "test_ad_289_a room inside view at %s" % view)
			t.check(absf(room.get_center().x - view.x * 0.5) <= 1.0, "test_ad_289_a room centred horizontally at %s" % view)
			# AD-289 planner decision (Wren, 12-02): the room keeps its integer scale and coordinates; space outside it is
			# not "void" when the workshop backdrop art (full-rect behind the room) draws it. Undrawn space = view minus
			# (room + backdrop); the backdrop is full-rect, so undrawn is 0 whenever it is present.
			var backdrop_drawn: bool = src.contains("workshop_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)") and src.contains("arena_area.add_child(workshop_backdrop)")
			var undrawn_top: float = 0.0 if backdrop_drawn else room.position.y
			var undrawn_bottom: float = 0.0 if backdrop_drawn else view.y - room.end.y
			t.check(undrawn_top < view.y * 0.08, "test_ad_289_a top void < 8%% at %s" % view)
			t.check(undrawn_bottom < view.y * 0.08, "test_ad_289_a bottom void < 8%% at %s" % view)
	var csrc := FileAccess.get_file_as_string(CANVAS)
	for fn in ["workshop_floor", "workshop_wall", "workshop_border"]:
		t.check(csrc.contains("Art." + fn), "test_ad_289_a canvas draws Art.%s" % fn)
	t.check(not src.contains("arena_area.color") and not src.contains("ColorRect.new()\narena_area"), "test_ad_289_a no flat colour fill on arena_area")

func test_ad_289_b_panel_opens_on_demand_and_never_covers_desk_or_mage(t) -> void:
	var script = load(RUN)
	var src := FileAccess.get_file_as_string(RUN)
	t.check(src.contains("workshop_panel_open"), "test_ad_289_b run_controller has workshop_panel_open")
	t.check(not src.contains("workshop_holder.visible = in_workshop and not editor_open and not altar_open\n"), "test_ad_289_b holder not shown merely by being in workshop")
	t.check(src.contains("workshop_panel_open = not workshop_panel_open") or src.contains("workshop_panel_open = !workshop_panel_open"), "test_ad_289_b an input toggles workshop_panel_open")
	var ok := _has(script, "workshop_panel_rect") and _has(script, "workshop_frame")
	t.check(ok, "test_ad_289_b static workshop_panel_rect and workshop_frame exist")
	if not ok:
		return
	var canvas = load(CANVAS)
	var runner = RunnerScript.new(7)
	runner.fill_targets()
	var mage := Rect2(runner.actor.position - Vector2(32, 32), Vector2(64, 64))
	for view in VIEWS:
		var room: Rect2 = _frame(script, view)["room"]
		var panel: Rect2 = script.workshop_panel_rect(view)
		t.check(panel.size.x > 0.0 and panel.size.y > 0.0, "test_ad_289_b panel has size at %s" % view)
		var sc: float = float(_frame(script, view)["scale"])
		for it in canvas.resolve_layout(canvas.workshop_layout(), room.size / maxf(sc, 1.0)):
			if str(it["id"]) == "sigil_desk":
				var desk_rect := Rect2(room.position + (it["rect"] as Rect2).position * sc, (it["rect"] as Rect2).size * sc)
				var zone := Rect2(room.position + (it["zone"] as Rect2).position * sc, (it["zone"] as Rect2).size * sc)
				t.check(not panel.intersects(desk_rect), "test_ad_289_b panel does not cover desk at %s" % view)
				t.check(not panel.intersects(zone), "test_ad_289_b panel does not cover desk_zone at %s" % view)
		var mage_view := Rect2(room.position + mage.position * sc, mage.size * sc)
		t.check(not panel.intersects(mage_view), "test_ad_289_b panel does not cover mage spawn at %s" % view)

func test_ad_289_c_banner_does_not_intersect_room(t) -> void:
	var script = load(RUN)
	var ok := _has(script, "workshop_frame")
	t.check(ok, "test_ad_289_c run_controller has static workshop_frame")
	if not ok:
		return
	for view in VIEWS:
		var f: Dictionary = _frame(script, view)
		var banner: Rect2 = f.get("banner", Rect2())
		var room: Rect2 = f.get("room", Rect2())
		t.check(not banner.intersects(room), "test_ad_289_c banner does not intersect room at %s" % view)
		t.check(banner.end.y <= room.position.y, "test_ad_289_c banner above room at %s" % view)
		t.check(banner.size.y > 0.0, "test_ad_289_c banner has height at %s" % view)
		t.check(Rect2(Vector2.ZERO, view).encloses(banner), "test_ad_289_c banner inside view at %s" % view)

func test_ad_289_d_no_debug_stats_in_normal_play(t) -> void:
	var script = load(RUN)
	var ok := _has(script, "workshop_debug_visible")
	t.check(ok, "test_ad_289_d run_controller has static workshop_debug_visible")
	if ok:
		t.check(not script.workshop_debug_visible(false), "test_ad_289_d debug hidden in normal play")
	var src := FileAccess.get_file_as_string(RUN)
	var i := src.find("tr(\"run.test.line2\")")
	t.check(i >= 0, "test_ad_289_d run.test.line2 use located")
	if i >= 0:
		var window := src.substr(maxi(0, i - 600), 600)
		t.check(window.contains("workshop_debug_visible("), "test_ad_289_d workshop_debug_visible( guards run.test.line2")

func test_ad_289_e_panel_and_banner_use_pixel_theme(t) -> void:
	var src := FileAccess.get_file_as_string(RUN)
	t.check(src.contains("VisualTheme.apply(self)"), "test_ad_289_e pixel theme applied to the controller")
	var a := src.find("workshop_holder = MarginContainer.new()")
	var b := src.find("func _toast(")
	t.check(a >= 0 and b >= 0, "test_ad_289_e workshop panel and _toast located")
	if a < 0 or b < 0:
		return
	var panel_src := src.substr(a, 1200)
	var toast_src := src.substr(b, 1200)
	t.check(not panel_src.contains("font_size"), "test_ad_289_e workshop panel build sets no raw font_size")
	var toast_body := toast_src.substr(0, maxi(toast_src.find("\nfunc ", 10), 0) if toast_src.find("\nfunc ", 10) > 0 else toast_src.length())
	t.check(not toast_body.contains("font_size"), "test_ad_289_e _toast sets no raw font_size")
	t.check(not panel_src.contains("_heading(") or not src.contains("add_theme_font_size_override(\"font_size\",fontsize)"), "test_ad_289_e workshop headings do not use raw font size overrides")

func test_ad_289_f_no_debug_label_in_normal_play(t) -> void:
	var canvas = load(CANVAS)
	t.check(_has(canvas, "debug_label_strings"), "test_ad_289_f canvas has debug_label_strings")
	if _has(canvas, "debug_label_strings"):
		t.equal(canvas.debug_label_strings(true, [1, 2]).size(), 0, "test_ad_289_f no debug labels in release mode")
	var script = load(RUN)
	var ok := _has(script, "workshop_debug_visible")
	t.check(ok, "test_ad_289_f static workshop_debug_visible exists")
	if ok:
		t.check(not script.workshop_debug_visible(false), "test_ad_289_f debug not visible in normal play")
