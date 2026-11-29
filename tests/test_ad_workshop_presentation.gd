extends RefCounted
## AD-276: workshop uses the animated mage actor, no debug overlays, title and pause hint do not overlap.
const Art = preload("res://ui/pixel_art_renderer.gd")
const CANVAS := "res://ui/sandbox_canvas.gd"
const RUN := "res://ui/run_controller.gd"

func run(t) -> void:
	test_ad_276_a_canvas_uses_actor_path(t)
	test_ad_276_b_no_debug_overlays(t)
	test_ad_276_c_title_and_pause_do_not_overlap(t)

func _csv_value(key: String) -> String:
	for line in FileAccess.get_file_as_string("res://i18n/strings_en.csv").split("\n"):
		if line.begins_with(key + ","):
			return line.substr(key.length() + 1)
	return ""

func test_ad_276_a_canvas_uses_actor_path(t) -> void:
	var script = load(CANVAS)
	t.check(script != null and script.has_method("mage_anim"), "AD-276a sandbox_canvas has static mage_anim")
	if script != null and script.has_method("mage_anim"):
		var o := Vector2(100, 100)
		var idle: Dictionary = script.mage_anim(o + Vector2(50, 0), o, 10, false, false)
		t.equal(str(idle.get("tag", "")), "idle_side", "AD-276a idle aim right tag")
		t.check(not bool(idle.get("face_left", true)), "AD-276a aim right is not face_left")
		var left: Dictionary = script.mage_anim(o + Vector2(-50, 0), o, 10, false, false)
		t.check(bool(left.get("face_left", false)), "AD-276a aim left is face_left")
		var down: Dictionary = script.mage_anim(o + Vector2(0, 50), o, 10, false, false)
		t.equal(str(down.get("tag", "")), "idle_down", "AD-276a aim down idle tag")
		var walk: Dictionary = script.mage_anim(o + Vector2(50, 0), o, 10, true, false)
		t.check(str(walk.get("tag", "")).begins_with("walk_"), "AD-276a moving gives walk_ tag")
		var cast: Dictionary = script.mage_anim(o + Vector2(50, 0), o, 10, false, true)
		t.check(str(cast.get("tag", "")).begins_with("cast_"), "AD-276a casting gives cast_ tag")
		for d in [idle, left, down, walk, cast]:
			t.check(Art.actor_has_tag("mage", str(d.get("tag", ""))), "AD-276a actor has tag %s" % d.get("tag", ""))
	var src := FileAccess.get_file_as_string(CANVAS)
	t.check(src.contains("mage_anim("), "AD-276a source passes a mage_anim result to Art.entity")
	t.check(not src.contains("Art.entity(self,\"mage\",runner.actor.position,tick,Vector2.ZERO,\n"), "AD-276a legacy mage draw removed")

func test_ad_276_b_no_debug_overlays(t) -> void:
	var script = load(CANVAS)
	t.check(script != null and script.has_method("debug_label_strings"), "AD-276b sandbox_canvas has static debug_label_strings")
	if script != null and script.has_method("debug_label_strings"):
		var out: Array = script.debug_label_strings(true, [2, 3, 4, 5, 6, 7, 8])
		t.equal(out.size(), 0, "AD-276b release mode draws no debug labels")
	var src := FileAccess.get_file_as_string(CANVAS)
	for bad in ["combat.mage_label", "\"#\"+str(t.id)", "draw_line(runner.actor.position,hover", "Color(\"#c39950\"),false"]:
		t.check(not src.contains(bad), "AD-276b canvas no longer contains %s" % bad)
	t.check(not _csv_value("run.test.line1").begins_with("TEST"), "AD-276b run.test.line1 is player-facing")
	t.check(not _csv_value("run.test.line1").contains("TEST hits"), "AD-276b no 'TEST hits'")
	for k in ["run.test.line1", "run.test.line2", "run.test.line3"]:
		var v := _csv_value(k)
		t.check(not v.contains("Budget warnings") and not v.contains("Triggers %d"), "AD-276b %s has no raw counters" % k)
	t.check(load(RUN) != null, "AD-276b run_controller loads")

func test_ad_276_c_title_and_pause_do_not_overlap(t) -> void:
	var script = load(RUN)
	var ok: bool = script != null and script.has_method("workshop_header_rects")
	t.check(ok, "AD-276c run_controller has static workshop_header_rects")
	if not ok:
		return
	for view in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var r: Dictionary = script.workshop_header_rects(view)
		var title: Rect2 = r.get("title", Rect2())
		var pause: Rect2 = r.get("pause", Rect2())
		var safe := Rect2(Vector2(16, 16), view - Vector2(32, 32))
		t.check(not title.intersects(pause), "AD-276c title/pause disjoint at %s" % view)
		t.check(safe.encloses(title), "AD-276c title inside safe margins at %s" % view)
		t.check(safe.encloses(pause), "AD-276c pause inside safe margins at %s" % view)
		t.check(abs(title.get_center().x - view.x / 2.0) <= 2.0, "AD-276c title centred at %s" % view)
		t.check(title.position.y <= 40.0, "AD-276c title at top at %s" % view)
		t.check(pause.get_center().x > view.x * 0.6, "AD-276c pause in corner at %s" % view)
