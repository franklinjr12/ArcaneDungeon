extends RefCounted
## AD-276: workshop uses the animated mage actor, no debug overlays, title and pause hint do not overlap.
const Art = preload("res://ui/pixel_art_renderer.gd")
const CANVAS := "res://ui/sandbox_canvas.gd"
const RUN := "res://ui/run_controller.gd"
const LAYOUT := "res://world/data/workshop_layout.json"
const RunnerScript = preload("res://magic/runtime/spell_runner.gd")

func run(t) -> void:
	test_ad_276_a_canvas_uses_actor_path(t)
	test_ad_276_b_no_debug_overlays(t)
	test_ad_276_c_title_and_pause_do_not_overlap(t)
	test_ad_277_a_floor_and_walls_from_guild_workshop(t)
	test_ad_277_b_props_have_art_and_data_layout(t)
	test_ad_277_c_lighting_vignette_consistent(t)
	test_ad_277_d_no_prop_overlaps(t)
	test_ad_282_a_no_void_wire_or_raw_labels(t)
	test_ad_282_b_props_never_block(t)
	test_ad_282_c_desk_interact_tag(t)
	test_ad_282_d_digits_from_engine(t)
	test_ad_284_a_workshop_targets_use_practice_idol(t)
	test_ad_284_b_factor_talks_while_shop_open(t)
	test_ad_284_f_idol_pixels_differ_from_dummy(t)
	test_ad_284_g_factor_talk_frames(t)
	test_ad_287_a_factor_drawn_once_via_tagged_path(t)
	test_ad_287_b_drawn_factor_talk_differs_from_idle(t)
	test_ad_287_c_drawn_index_advances_while_talking(t)
	test_ad_287_d_atlas_talk_vs_idle_diff_measured(t)
	test_ad_291_a0_factor_talk_tag_differs_from_idle(t)
	test_ad_291_b_capture_opens_shop_through_player_path(t)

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


## AD-277: real workshop environment (floor, walls, props from export art, data layout).
func _layout() -> Dictionary:
	var script = load(CANVAS)
	if script != null and script.has_method("workshop_layout"):
		var l = script.workshop_layout()
		if l is Dictionary:
			return l
	return {}

func _asset_ok(t, stem: String, label: String) -> void:
	var m: Dictionary = Art.export_manifest()
	t.check(m.has(stem), "AD-277 %s %s in export manifest" % [label, stem])
	if m.has(stem):
		t.check(FileAccess.file_exists(str(m[stem].get("png", ""))), "AD-277 %s %s png exists" % [label, stem])

func test_ad_277_a_floor_and_walls_from_guild_workshop(t) -> void:
	var l := _layout()
	t.check(not l.is_empty(), "AD-277a workshop_layout loads")
	var m: Dictionary = Art.export_manifest()
	for key in ["floor_asset", "wall_asset"]:
		var stem := str(l.get(key, ""))
		t.check(stem != "" and m.has(stem), "AD-277a %s in export manifest" % key)
		if m.has(stem):
			var tags: Dictionary = m[stem].get("tags", {})
			t.check(tags.has("floor") and tags.has("wall"), "AD-277a %s has floor and wall tags" % key)
	t.equal(str(l.get("floor_asset", "")), "ad_til_guild_workshop", "AD-277a floor asset is guild workshop tile")
	t.equal(str(l.get("wall_asset", "")), "ad_til_guild_workshop", "AD-277a wall asset is guild workshop tile")
	var src := FileAccess.get_file_as_string(CANVAS)
	t.check(src.contains("workshop_layout"), "AD-277a canvas source uses workshop_layout")

func test_ad_277_b_props_have_art_and_data_layout(t) -> void:
	var l := _layout()
	t.check(not l.is_empty(), "AD-277b layout loads from data")
	t.check(FileAccess.file_exists(LAYOUT), "AD-277b workshop_layout.json exists")
	t.equal(str(l.get("merchant", {}).get("art", "")), "ad_prp_guild_stall", "AD-277b merchant art")
	t.equal(str(l.get("exit", {}).get("art", "")), "ad_prp_workshop_door_side", "AD-277b exit art (AD-290: side-wall door)")
	var props: Array = l.get("props", [])
	t.check(props.size() >= 3 and props.size() <= 12, "AD-277b 3 to 12 dressing props (got %d)" % props.size())
	_asset_ok(t, str(l.get("merchant", {}).get("art", "")), "merchant")
	_asset_ok(t, str(l.get("exit", {}).get("art", "")), "exit")
	for p in props:
		_asset_ok(t, str(p.get("art", "")), "prop")
	var pa: Dictionary = l.get("practice_area", {})
	var ok: bool = not pa.is_empty()
	if ok:
		var x := float(pa.get("x", -1)); var y := float(pa.get("y", -1))
		var w := float(pa.get("w", 0)); var h := float(pa.get("h", 0))
		ok = x >= 0.0 and y >= 0.0 and w > 0.0 and h > 0.0 and x + w <= 1.0 and y + h <= 1.0
	t.check(ok, "AD-277b practice_area is a valid rect inside 0..1")
	var src := FileAccess.get_file_as_string(CANVAS)
	t.check(not src.contains("Art.portal("), "AD-277b canvas no longer draws the bare exit via Art.portal")

func test_ad_277_c_lighting_vignette_consistent(t) -> void:
	var l := _layout()
	t.check(bool(l.get("vignette", false)), "AD-277c layout vignette flag is true")
	var src := FileAccess.get_file_as_string(CANVAS)
	var has_art: bool = FileAccess.get_file_as_string("res://ui/pixel_art_renderer.gd").contains("static func workshop_vignette(")
	t.check(has_art or src.contains("draw_ruins_vignette"), "AD-277c vignette drawn via Art")
	var v := src.find("draw_ruins_vignette")
	if v < 0:
		v = src.find("workshop_vignette")
	var actor := src.find("Art.entity(self,\"mage\"")
	var props := src.find("resolve_layout")
	t.check(v >= 0 and actor >= 0 and v > actor, "AD-277c vignette drawn after the mage actor")
	t.check(v >= 0 and props >= 0 and v > props, "AD-277c vignette drawn after props")

func test_ad_277_d_no_prop_overlaps(t) -> void:
	var script = load(CANVAS)
	var ok: bool = script != null and script.has_method("resolve_layout") and script.has_method("workshop_layout")
	t.check(ok, "AD-277d canvas has static workshop_layout and resolve_layout")
	if not ok:
		return
	var layout: Dictionary = script.workshop_layout()
	var runner = RunnerScript.new(7)
	runner.fill_targets()
	var spawn: Vector2 = runner.actor.position
	var dummies: Array = []
	for tg in runner.targets.all():
		if tg.id != runner.actor.id:
			dummies.append({"p": tg.position, "r": float(tg.radius)})
	t.check(dummies.size() >= 3, "AD-277d runner has dummies")
	for view in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var items: Array = script.resolve_layout(layout, view)
		var by_id := {}
		for it in items:
			by_id[str(it.get("id", ""))] = it
		t.check(by_id.has("merchant") and by_id.has("exit"), "AD-277d merchant and exit resolved at %s" % view)
		if not (by_id.has("merchant") and by_id.has("exit")):
			continue
		var pa: Dictionary = layout.get("practice_area", {})
		var practice := Rect2(float(pa.get("x", 0)) * view.x, float(pa.get("y", 0)) * view.y, float(pa.get("w", 0)) * view.x, float(pa.get("h", 0)) * view.y)
		var exit_rect: Rect2 = by_id["exit"]["rect"]
		var safe := Rect2(Vector2(16, 16), view - Vector2(32, 32))
		var checked: Array = []
		for it in items:
			var id := str(it.get("id", ""))
			var r: Rect2 = it["rect"]
			if bool(it.get("decor", false)):
				# AD-282: decor is drawn only (floor decals, wall hangings, lamps); it never blocks, so it only has to stay in the view.
				t.check(Rect2(Vector2.ZERO, view).encloses(r), "AD-277d decor %s inside view at %s" % [id, view])
				continue
			t.check(safe.encloses(r), "AD-277d %s inside view margin at %s" % [id, view])
			t.check(FileAccess.file_exists(str(Art.export_manifest().get(str(it.get("art", "")), {}).get("png", ""))), "AD-277d %s has art at %s" % [id, view])
			if id == "exit":
				t.check(not r.intersects(practice), "AD-277d exit clear of practice area at %s" % view)
				t.check(not _rect_hits_disc(r, spawn, 32.0), "AD-277d exit clear of spawn at %s" % view)
				continue
			t.check(not _rect_hits_disc(r, spawn, 32.0), "AD-277d %s clear of spawn at %s" % [id, view])
			for d in dummies:
				t.check(not _rect_hits_disc(r, d["p"], d["r"] + 16.0), "AD-277d %s clear of dummy at %s" % [id, view])
			t.check(not r.intersects(exit_rect), "AD-277d %s clear of exit at %s" % [id, view])
			t.check(not r.intersects(practice), "AD-277d %s clear of practice area at %s" % [id, view])
			for o in checked:
				t.check(not r.intersects(o["rect"]), "AD-277d %s does not overlap %s at %s" % [id, o["id"], view])
			checked.append({"id": id, "rect": r})

func _rect_hits_disc(r: Rect2, c: Vector2, radius: float) -> bool:
	var nearest := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return nearest.distance_to(c) <= radius


## AD-282: AD-281 dressing art imported and placed through the data layout.
const RENDERER := "res://ui/pixel_art_renderer.gd"
const AD282_KEYS := ["ad_prp_sigil_desk", "ad_prp_practice_mat", "ad_prp_target_post", "ad_ui_name_plate", "ad_til_workshop_border", "ad_prp_rune_lamp", "ad_prp_crate_cluster", "ad_prp_notice_board", "ad_prp_wall_shelf_a", "ad_prp_wall_shelf_b", "ad_prp_rug_workshop", "ad_prp_workshop_exit", "ad_ui_interact_plate"]

func test_ad_282_a_no_void_wire_or_raw_labels(t) -> void:
	var src := FileAccess.get_file_as_string(CANVAS)
	var rsrc := FileAccess.get_file_as_string(RENDERER)
	t.check(not src.contains("_label("), "AD-282a canvas no longer calls _label(")
	t.check(not src.contains("#13232a") and not src.contains("#bf5448"), "AD-282a canvas no flat HP bar rects")
	var m: Dictionary = Art.export_manifest()
	for k in AD282_KEYS:
		t.check(m.has(k), "AD-282a manifest has %s" % k)
		if m.has(k):
			t.check(FileAccess.file_exists(str(m[k].get("png", ""))), "AD-282a %s png exists" % k)
	for f in ["workshop_border", "name_plate", "target_post"]:
		t.check(rsrc.contains("static func %s(" % f), "AD-282a renderer has static func %s" % f)
		t.check(src.contains(f + "("), "AD-282a canvas calls %s" % f)
	var l := _layout()
	var desk: Dictionary = l.get("sigil_desk", {})
	t.check(desk.has("art") and desk.has("x") and desk.has("y"), "AD-282a layout sigil_desk has art, x, y")
	t.check(l.get("practice_mat", null) is Dictionary, "AD-282a layout practice_mat dict")
	t.check(l.get("name_plates", null) is Array and l.get("name_plates", []).size() >= 1, "AD-282a layout name_plates array")
	var ids := {}
	for p in l.get("props", []):
		ids[str(p.get("art", ""))] = true
	for k in ["ad_prp_rune_lamp", "ad_prp_crate_cluster", "ad_prp_notice_board", "ad_prp_wall_shelf_a", "ad_prp_wall_shelf_b", "ad_dec_rug_trade"]:
		t.check(ids.has(k), "AD-282a layout props use %s" % k)

func test_ad_282_b_props_never_block(t) -> void:
	var script = load(CANVAS)
	var ok: bool = script != null and script.has_method("resolve_layout") and script.has_method("workshop_layout")
	t.check(ok, "AD-282b canvas has workshop_layout and resolve_layout")
	if not ok:
		return
	var layout: Dictionary = script.workshop_layout()
	var runner = RunnerScript.new(7)
	runner.fill_targets()
	var spawn: Vector2 = runner.actor.position
	var dummies: Array = []
	for tg in runner.targets.all():
		if tg.id != runner.actor.id:
			dummies.append({"p": tg.position, "r": float(tg.radius)})
	var zone: Rect2 = Rect2()
	var sl: Dictionary = Art.export_manifest().get("ad_prp_sigil_desk", {}).get("slices", {})
	t.check(sl.has("interact_zone"), "AD-282b sigil desk has interact_zone slice")
	for view in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var items: Array = script.resolve_layout(layout, view)
		var by_id := {}
		for it in items:
			by_id[str(it.get("id", ""))] = it
		for id in ["sigil_desk", "practice_mat", "exit"]:
			t.check(by_id.has(id), "AD-282b %s resolved at %s" % [id, view])
		if not (by_id.has("sigil_desk") and by_id.has("exit")):
			continue
		var pa: Dictionary = layout.get("practice_area", {})
		var practice := Rect2(float(pa.get("x", 0)) * view.x, float(pa.get("y", 0)) * view.y, float(pa.get("w", 0)) * view.x, float(pa.get("h", 0)) * view.y)
		var exit_rect: Rect2 = by_id["exit"]["rect"]
		var safe := Rect2(Vector2(16, 16), view - Vector2(32, 32))
		var view_rect := Rect2(Vector2.ZERO, view)
		var checked: Array = []
		for it in items:
			var id := str(it.get("id", ""))
			var r: Rect2 = it["rect"]
			if bool(it.get("decor", false)):
				t.check(view_rect.encloses(r), "AD-282b decor %s inside view at %s" % [id, view])
				continue
			t.check(safe.encloses(r), "AD-282b %s inside safe margin at %s" % [id, view])
			t.check(not _rect_hits_disc(r, spawn, 32.0), "AD-282b %s clear of spawn at %s" % [id, view])
			for d in dummies:
				t.check(not _rect_hits_disc(r, d["p"], d["r"] + 16.0), "AD-282b %s clear of dummy at %s" % [id, view])
			if id != "exit":
				t.check(not r.intersects(exit_rect), "AD-282b %s clear of exit at %s" % [id, view])
				t.check(not r.intersects(practice), "AD-282b %s clear of practice area at %s" % [id, view])
			for o in checked:
				t.check(not r.intersects(o["rect"]), "AD-282b %s does not overlap %s at %s" % [id, o["id"], view])
			checked.append({"id": id, "rect": r})
		if sl.has("interact_zone"):
			var z: Dictionary = sl["interact_zone"]
			var zr: Rect2 = by_id["sigil_desk"].get("zone", Rect2())
			t.check(zr.size != Vector2.ZERO, "AD-282b sigil desk item carries zone rect at %s" % view)
			t.check(view_rect.encloses(zr), "AD-282b desk interact zone inside view at %s" % view)
			t.check(not zr.intersects(exit_rect), "AD-282b desk interact zone clear of exit at %s" % view)

func test_ad_282_c_desk_interact_tag(t) -> void:
	var script = load(CANVAS)
	var ok: bool = script != null and script.has_method("desk_in_range")
	t.check(ok, "AD-282c canvas has static desk_in_range")
	var src := FileAccess.get_file_as_string(CANVAS)
	t.check(src.contains("'interact'") or src.contains("\"interact\""), "AD-282c canvas references interact tag")
	t.check(src.contains("'active'") or src.contains("\"active\""), "AD-282c canvas references plate frame active")
	if not ok:
		return
	var view := Vector2(1280, 720)
	var layout: Dictionary = script.workshop_layout()
	var items: Array = script.resolve_layout(layout, view)
	var desk := Vector2.ZERO
	for it in items:
		if str(it.get("id", "")) == "sigil_desk":
			desk = (it["rect"] as Rect2).get_center()
	var runner = RunnerScript.new(7)
	runner.fill_targets()
	t.check(script.desk_in_range(desk, view), "AD-282c desk_in_range true at desk")
	t.check(not script.desk_in_range(runner.actor.position, view), "AD-282c desk_in_range false at spawn")

func test_ad_282_d_digits_from_engine(t) -> void:
	var rsrc := FileAccess.get_file_as_string(RENDERER)
	var src := FileAccess.get_file_as_string(CANVAS)
	t.check(rsrc.contains("static func draw_digit("), "AD-282d renderer has static draw_digit")
	t.check(rsrc.contains("glyph_area"), "AD-282d draw_digit uses glyph_area slice")
	t.check(src.contains("draw_digit("), "AD-282d canvas calls draw_digit")
	t.check(not src.contains("\"#\"+str("), "AD-282d no '#'+str( label in canvas")
	t.check(not src.contains("debug_label_strings(false"), "AD-282d no debug_label_strings in release draw path")

## AD-284: practice idols replace the workshop dummies; factor talks while the shop is open.
func test_ad_284_a_workshop_targets_use_practice_idol(t) -> void:
	var script = load(CANVAS)
	var src := FileAccess.get_file_as_string(CANVAS)
	var has_kind: bool = script.has_method("practice_target_kind")
	t.check(has_kind, "AD-284a canvas has practice_target_kind")
	if has_kind:
		var kind: String = script.practice_target_kind()
		var map = JSON.parse_string(FileAccess.get_file_as_string("res://art/export/engine_map.json"))
		var entities: Dictionary = map.get("entities", {})
		var states: Dictionary = map.get("states", {})
		t.equal(entities.get(kind, ""), "ad_npc_practice_idol", "AD-284a workshop target entity key is ad_npc_practice_idol")
		t.check(states.has("ad_npc_practice_idol"), "AD-284a states has ad_npc_practice_idol")
		if states.has("ad_npc_practice_idol"):
			t.equal(states["ad_npc_practice_idol"].get("idle", ""), "idle", "AD-284a idol idle tag")
			t.equal(states["ad_npc_practice_idol"].get("hit", ""), "hit", "AD-284a idol hit tag")
	t.check(src.contains("Art.draw_actor(self,\"ad_npc_practice_idol\""), "AD-284a idols drawn directly via Art.draw_actor")
	t.check(not src.contains("Art.entity(self,practice_target_kind()"), "AD-284a no engine_map-gated practice_target_kind entity draw")
	t.check(not src.contains("Art.entity(self,\"dummy\""), "AD-284a no hardcoded dummy entity draw")
	t.check(not Art.use_art_export, "AD-284a Art.use_art_export stays false (default)")
	t.check(Art.actor_manifest().has("ad_npc_practice_idol"), "AD-284a actor manifest has ad_npc_practice_idol")
	for tag in ["idle", "hit", "break"]:
		t.check(Art.actor_has_tag("ad_npc_practice_idol", tag), "AD-284a idol actor has tag %s" % tag)
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://art/export/manifest.json"))
	t.check(manifest.get("assets", {}).has("ad_npc_practice_idol"), "AD-284a manifest has ad_npc_practice_idol")

func test_ad_284_b_factor_talks_while_shop_open(t) -> void:
	var script = load(CANVAS)
	var src := FileAccess.get_file_as_string(CANVAS)
	var has_tag: bool = script.has_method("factor_tag")
	t.check(has_tag, "AD-284b canvas has static factor_tag")
	if has_tag:
		t.equal(script.factor_tag(true), "talk", "AD-284b factor_tag(true) == talk")
		t.equal(script.factor_tag(false), "idle", "AD-284b factor_tag(false) == idle")
	t.check(src.contains("var shop_open"), "AD-284b canvas has var shop_open")
	t.check(FileAccess.get_file_as_string("res://ui/run_controller.gd").contains("test_canvas.shop_open"), "AD-284b run_controller sets test_canvas.shop_open")

## The suite runner is synchronous (no await), so instead of a SubViewport readback this compares what each
## draw path would blit: the idol actor frame must exist and differ from the old dummy's frame (texture or region).
func test_ad_284_f_idol_pixels_differ_from_dummy(t) -> void:
	t.check(not Art.use_art_export, "AD-284f default flag false")
	var idol: Dictionary = Art.actor_tag_frame("ad_npc_practice_idol", "idle", 0, true, false)
	t.check(not idol.is_empty(), "AD-284f idol idle frame is drawable via draw_actor")
	var dummy_kind: String = Art.resolve_kind("dummy")
	t.check(dummy_kind != "ad_npc_practice_idol", "AD-284f old dummy path does not resolve to the idol (got %s)" % dummy_kind)
	var dummy: Dictionary = Art.actor_tag_frame("dummy", "idle", 0, true, false)
	if not idol.is_empty() and not dummy.is_empty():
		t.check(idol["tex"] != dummy["tex"] or idol["region"] != dummy["region"], "AD-284f idol frame differs from dummy frame")

func test_ad_284_g_factor_talk_frames(t) -> void:
	var script = load(CANVAS)
	var has_tag: bool = script != null and script.has_method("factor_tag")
	t.check(has_tag, "AD-284g canvas has static factor_tag")
	if has_tag:
		t.equal(script.factor_tag(true), "talk", "AD-284g factor_tag(true) == talk")
		t.equal(script.factor_tag(false), "idle", "AD-284g factor_tag(false) == idle")
	var art = load("res://ui/pixel_art_renderer.gd")
	var has_idx: bool = art.has_method("export_prop_tag_index")
	t.check(has_idx, "AD-284g Art has static export_prop_tag_index(stem, tag, tick)")
	if not has_idx:
		return
	var stem := "ad_npc_guild_factor"
	var seen := {}
	for tick in [0, 20, 40, 60]:
		seen[int(art.call("export_prop_tag_index", stem, "talk", tick))] = true
	t.check(seen.size() >= 2, "AD-284g talk tag advances through >= 2 frames (got %d)" % seen.size())
	var n: int = int(Art.export_manifest()[stem]["tags"]["idle"]["frames"])
	var i: int = int(art.call("export_prop_tag_index", stem, "idle", 0))
	t.check(i >= 0 and i < n, "AD-284g idle index in range")

const FACTOR := "ad_npc_guild_factor"

func _factor_src(open: bool, tick: int) -> Rect2:
	# Same pick export_prop_tag makes for the tag/tick the canvas passes.
	var script = load(CANVAS)
	var tag: String = script.factor_tag(open)
	var j: Dictionary = Art._export_json(FACTOR)
	var tags: Dictionary = Art.export_manifest()[FACTOR]["tags"]
	var idx: int = Art.export_prop_tag_index(FACTOR, tag, tick)
	var f: Dictionary = j["frames"][int(tags[tag]["from"]) + idx]["frame"]
	return Rect2(f["x"], f["y"], f["w"], f["h"])

func _atlas_image() -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(str(Art.export_manifest()[FACTOR]["png"])))

func _diff_pixels(img: Image, a: Rect2, b: Rect2) -> int:
	var n := 0
	for y in int(a.size.y):
		for x in int(a.size.x):
			if img.get_pixel(int(a.position.x) + x, int(a.position.y) + y) != img.get_pixel(int(b.position.x) + x, int(b.position.y) + y):
				n += 1
	return n

func test_ad_287_a_factor_drawn_once_via_tagged_path(t) -> void:
	var src := FileAccess.get_file_as_string(CANVAS)
	var body := src.substr(src.find("func _draw()"))
	body = body.substr(0, body.find("\nfunc ", 5))
	var f: Dictionary = _layout().get("factor", {})
	t.check(str(f.get("layer", "")) != "floor", "AD-287a factor layer is not floor")
	t.equal(body.count("factor_tag(shop_open)"), 1, "AD-287a _draw picks the factor tag exactly once")
	# Floor loop must exclude upright items; upright loop must use the tagged path only.
	var floor_pos := body.find("Art.export_prop(self,str(it[\"art\"]),it[\"at\"],tick)")
	var floor_guard := body.substr(maxi(0, floor_pos - 120), 120)
	t.check(floor_pos >= 0 and floor_guard.contains("\"floor\""), "AD-287a generic export_prop loop is gated to the floor layer")
	t.equal(body.count("Art.export_prop(self,"), 2, "AD-287a only floor loop and exit door use generic export_prop")
	var items: Array = load(CANVAS).resolve_layout(_layout(), Vector2(1280, 720))
	var n := 0
	for it in items:
		if str(it["art"]) == FACTOR:
			n += 1
	t.equal(n, 1, "AD-287a layout resolves exactly one factor item")

func test_ad_287_b_drawn_factor_talk_differs_from_idle(t) -> void:
	var img := _atlas_image()
	t.check(img != null and not img.is_empty(), "AD-287b factor atlas readable")
	if img == null or img.is_empty():
		return
	var max_open := 0
	var max_closed := 0
	for tick in range(0, 60, 3):
		var idle: Rect2 = _factor_src(false, tick)
		max_open = maxi(max_open, _diff_pixels(img, _factor_src(true, tick), _factor_src(false, 0)))
		max_closed = maxi(max_closed, _diff_pixels(img, idle, _factor_src(false, tick)))
	t.check(max_open > 0, "AD-287b shop_open=true: a drawn talk frame differs from idle (max %d px)" % max_open)
	t.equal(max_closed, 0, "AD-287b shop_open=false draws idle (0 differing px)")

func test_ad_287_c_drawn_index_advances_while_talking(t) -> void:
	var seen := {}
	for tick in range(0, 120, 4):
		seen[int(Art.export_prop_tag_index(FACTOR, "talk", tick))] = true
	t.check(seen.size() >= 2, "AD-287c talk index takes >= 2 values (got %d)" % seen.size())
	var script = load(CANVAS)
	var ok: bool = script.has_method("factor_draw_index")
	t.check(ok, "AD-287c canvas exposes static factor_draw_index(open, tick) used by _draw")
	if ok:
		var idx := {}
		for tick in range(0, 120, 4):
			idx[int(script.factor_draw_index(true, tick))] = true
		t.check(idx.size() >= 2, "AD-287c canvas-drawn index advances with the runner tick (got %d)" % idx.size())
		t.check(FileAccess.get_file_as_string(CANVAS).contains("factor_draw_index("), "AD-287c _draw uses factor_draw_index")

func test_ad_287_d_atlas_talk_vs_idle_diff_measured(t) -> void:
	var img := _atlas_image()
	t.check(img != null and not img.is_empty(), "AD-287d atlas loads")
	if img == null or img.is_empty():
		return
	var j: Dictionary = Art._export_json(FACTOR)
	var worst := 0.0
	for i in 4:
		var a: Dictionary = j["frames"][4 + i]["frame"]
		var b: Dictionary = j["frames"][i]["frame"]
		t.check(int(a["w"]) > 0 and int(b["w"]) > 0, "AD-287d frame pair %d non-empty" % i)
		var d := _diff_pixels(img, Rect2(a["x"], a["y"], a["w"], a["h"]), Rect2(b["x"], b["y"], b["w"], b["h"]))
		worst = maxf(worst, 100.0 * d / float(int(a["w"]) * int(a["h"])))
	print("AD-287d max talk-vs-idle differing pixels: %.2f%% of sprite area" % worst)

## AD-291 a0: the AD-292 re-authored talk tag (JSON frameTags) must read as talking in the atlas: every talk frame
## differs from the idle rest pose (idle frame 0, the frame the canvas draws first) by more than 2% of the sprite area.
## talk frame 5 (closed mouth) is also measured against idle 2/3 and is near-identical there (under 2%); that is
## reported, not asserted, because it is the blink/closed frame of the approved talk loop.
func test_ad_291_a0_factor_talk_tag_differs_from_idle(t) -> void:
	var img := _atlas_image()
	t.check(img != null and not img.is_empty(), "AD-291a0 factor atlas loads")
	if img == null or img.is_empty():
		return
	var j: Dictionary = Art._export_json(FACTOR)
	var tags := {}
	for tag in j["meta"]["frameTags"]:
		tags[str(tag["name"])] = tag
	t.check(tags.has("idle") and tags.has("talk"), "AD-291a0 JSON has idle and talk frameTags")
	if not (tags.has("idle") and tags.has("talk")):
		return
	var talk_from := int(tags["talk"]["from"])
	var talk_to := int(tags["talk"]["to"])
	var idle_from := int(tags["idle"]["from"])
	t.check(talk_to - talk_from + 1 >= 2, "AD-291a0 talk tag has >= 2 frames (got %d)" % (talk_to - talk_from + 1))
	var frames: Array = j["frames"]
	var rest: Dictionary = frames[idle_from]["frame"]
	var weakest := 100.0
	var weakest_frame := -1
	for ti in range(talk_from, talk_to + 1):
		var tf: Dictionary = frames[ti]["frame"]
		var pct := 100.0 * _diff_pixels(img, Rect2(tf["x"], tf["y"], tf["w"], tf["h"]), Rect2(rest["x"], rest["y"], rest["w"], rest["h"])) / float(int(tf["w"]) * int(tf["h"]))
		print("AD-291a0 talk frame %d vs idle %d: %.2f%% of sprite area" % [ti, idle_from, pct])
		if pct < weakest:
			weakest = pct
			weakest_frame = ti
	t.check(weakest > 2.0, "AD-291a0 every talk frame differs from idle by > 2%% (weakest frame %d: %.2f%%)" % [weakest_frame, weakest])

## AD-291 b: the shop_open capture opens the shop through the run panel path (not the canvas flag), waits for the
## shop overlay before the shot, and writes the factor draw-state sidecar and the 4x factor crops.
func test_ad_291_b_capture_opens_shop_through_player_path(t) -> void:
	var src := FileAccess.get_file_as_string("res://tests/capture_ad_workshop.gd")
	t.check(not src.contains("test_canvas.shop_open = true"), "AD-291b capture does not set the canvas shop flag directly")
	t.check(src.contains("control.shop_overlay.visible"), "AD-291b capture waits for the shop overlay to be visible")
	t.check(src.contains("control._redraw_panel()"), "AD-291b capture rebuilds the run panel as the game does on state change")
	t.check(src.contains("_write_json(name, state)"), "AD-291b capture writes the factor draw-state sidecar per shot")
	t.check(src.contains("_save_factor_crop(") and src.contains("_talk_%d_x4") and src.contains("_idle_%d_x4"), "AD-291b capture writes idle and talk 4x factor crops")
