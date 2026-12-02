extends RefCounted
## AD-290: workshop layout fixes (AD-286 audit MAJORs): side-wall exit door, mats under every idol and zone,
## factor rug inside the floor, contact shadows, name plates clear of heads/lamps/each other, calmer floor, varied crates.
const Art = preload("res://ui/pixel_art_renderer.gd")
const CANVAS := "res://ui/sandbox_canvas.gd"
const RunnerScript = preload("res://magic/runtime/spell_runner.gd")
const OLD_EXIT := "ad_prp_workshop_exit"
const AD289_FLOOR := "ad_til_guild_workshop"
## Room base size (run_controller TEST_RANGE_SIZE) and the scaled views the canvas can be laid out at.
const VIEWS := [Vector2(916, 650), Vector2(1280, 720), Vector2(1920, 1080)]

func run(t) -> void:
	test_ad_290_a_exit_door_on_side_wall(t)
	test_ad_290_b_every_idol_inside_a_mat_rect(t)
	test_ad_290_c_factor_rug_inside_floor(t)
	test_ad_290_d_contact_shadows_declared(t)
	test_ad_290_e_label_rects_clear_of_heads_and_each_other(t)
	test_ad_290_f_calmer_floor_variant(t)
	test_ad_290_g_crate_clusters_vary(t)

func _canvas():
	return load(CANVAS)

func _items(view: Vector2) -> Dictionary:
	var c = _canvas()
	var by_id := {}
	for it in c.resolve_layout(c.workshop_layout(), view):
		by_id[str(it["id"])] = it
	return by_id

func _idol_positions() -> Array:
	var runner = RunnerScript.new(7)
	runner.fill_targets()
	var out: Array = []
	var ids: Array = []
	for tg in runner.targets.all():
		if tg.id != runner.actor.id:
			ids.append(tg)
	ids.sort_custom(func(l, r): return l.id < r.id)
	for tg in ids:
		out.append({"p": tg.position, "stationary": tg.motion.is_zero_approx()})
	return out

func test_ad_290_a_exit_door_on_side_wall(t) -> void:
	var c = _canvas()
	var ex: Dictionary = c.workshop_layout().get("exit", {})
	t.check(not ex.is_empty(), "test_ad_290_a layout has exit block")
	t.check(str(ex.get("art", "")) != OLD_EXIT, "test_ad_290_a exit art is not the front-facing %s" % OLD_EXIT)
	t.check(str(ex.get("wall", "")) in ["east", "west"], "test_ad_290_a exit declares a side wall (east/west)")
	t.check(Art.export_manifest().has(str(ex.get("art", ""))), "test_ad_290_a side-wall exit art is in the export manifest")
	t.check(str(ex.get("art", "")).contains("side"), "test_ad_290_a exit art name is the side-wall variant")
	# The door sits on the side wall column (door_at x == view.x - 44 for the east wall, see run_controller.desk_door_position).
	for view in VIEWS:
		var it: Dictionary = _items(view).get("exit", {})
		if it.is_empty():
			t.check(false, "test_ad_290_a exit resolved at %s" % view)
			continue
		var at: Vector2 = it["at"]
		var near_side: bool = at.x <= 64.0 or at.x >= view.x - 64.0
		t.check(near_side, "test_ad_290_a exit foot point hugs a side wall at %s" % view)

## Mat rects exactly as _practice_mats/Art.practice_mat draw them (one per row of stationary idols), plus layout mats (id 'mat_*').
func _mat_rects(view: Vector2, idols: Array) -> Array:
	var rects: Array = []
	var rows := {}
	for i in idols:
		if i["stationary"]:
			var key := int(round((i["p"] as Vector2).y))
			if not rows.has(key):
				rows[key] = []
			rows[key].append((i["p"] as Vector2).x)
	for key in rows:
		var xs: Array = rows[key]
		xs.sort()
		var origin := Vector2(float(xs[0]) - 26.0, float(key) + 10.0 - 24.0)
		var tiles := maxi(2, int(ceil((float(xs[xs.size() - 1]) - origin.x + 22.0) / 96.0)))
		rects.append(Rect2(origin, Vector2(float(tiles) * 96.0, 64.0)))
	for id in _items(view):
		if str(id).begins_with("mat_"):
			rects.append(_items(view)[id]["rect"])
	return rects

func test_ad_290_b_every_idol_inside_a_mat_rect(t) -> void:
	var idols := _idol_positions()
	t.equal(idols.size(), 7, "test_ad_290_b seven practice idols")
	var view: Vector2 = VIEWS[0]
	var mats := _mat_rects(view, idols)
	for i in idols.size():
		var inside := false
		for m in mats:
			if (m as Rect2).has_point(idols[i]["p"]):
				inside = true
		t.check(inside, "test_ad_290_b idol %d at %s lies inside a mat rect" % [i + 1, idols[i]["p"]])
	var items := _items(view)
	for pair in [["rug_desk", "sigil_desk"], ["rug_factor", "factor"]]:
		t.check(items.has(pair[0]) and items.has(pair[1]), "test_ad_290_b %s and %s resolved" % pair)
		if items.has(pair[0]) and items.has(pair[1]):
			var rug: Rect2 = items[pair[0]]["rect"]
			t.check(rug.has_point(items[pair[1]]["at"]), "test_ad_290_b %s lies under the %s foot point" % pair)
			t.equal(str(items[pair[0]]["layer"]), "floor", "test_ad_290_b %s is a floor decal" % pair[0])

func test_ad_290_c_factor_rug_inside_floor(t) -> void:
	for view in VIEWS:
		var items := _items(view)
		if not items.has("rug_factor"):
			t.check(false, "test_ad_290_c rug_factor resolved at %s" % view)
			continue
		var it: Dictionary = items["rug_factor"]
		var e: Dictionary = Art.export_manifest()[str(it["art"])]
		var pv := Vector2(float(e["pivot"][0]), float(e["pivot"][1]))
		var full := Rect2((it["at"] as Vector2) - pv * 2.0, Vector2(float(e["canvas"][0]), float(e["canvas"][1])) * 2.0)
		# Floor = inside the 32 px border, below the back wall rows (wall row at y 64..96), above the bottom cap (view.y - 32).
		var floor_rect := Rect2(32.0, 96.0, view.x - 64.0, view.y - 32.0 - 96.0)
		t.check(floor_rect.encloses(full), "test_ad_290_c rug_factor %s inside floor %s at %s" % [full, floor_rect, view])

func test_ad_290_d_contact_shadows_declared(t) -> void:
	var c = _canvas()
	var ok: bool = c.has_method("contact_shadows")
	t.check(ok, "test_ad_290_d canvas has static contact_shadows(layout, view, idol_positions)")
	if not ok:
		return
	var idols: Array = []
	for i in _idol_positions():
		idols.append(i["p"])
	for view in VIEWS:
		var shadows: Array = c.contact_shadows(c.workshop_layout(), view, idols)
		var kinds := {}
		var ids := {}
		for s in shadows:
			kinds[str(s.get("kind", ""))] = int(kinds.get(str(s.get("kind", "")), 0)) + 1
			ids[str(s.get("id", ""))] = true
			t.check((s.get("rect", Rect2()) as Rect2).size.x > 0.0, "test_ad_290_d shadow %s has a rect at %s" % [s.get("id", ""), view])
		t.equal(int(kinds.get("idol", 0)), 7, "test_ad_290_d one shadow per idol at %s" % view)
		for k in ["furniture", "crate", "stall", "npc"]:
			t.check(int(kinds.get(k, 0)) >= 1, "test_ad_290_d shadow of kind %s at %s" % [k, view])
		for id in ["sigil_desk", "crate_a", "crate_b", "merchant", "factor"]:
			t.check(ids.has(id), "test_ad_290_d shadow for %s at %s" % [id, view])

func test_ad_290_e_label_rects_clear_of_heads_and_each_other(t) -> void:
	var c = _canvas()
	var ok: bool = c.has_method("plate_rects")
	t.check(ok, "test_ad_290_e canvas has static plate_rects(layout, view, door_open) -> [{id, rect}]")
	if not ok:
		return
	var idols := _idol_positions()
	for view in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var sc: float = floorf(minf(view.x / 916.0, view.y / 650.0))
		var base: Vector2 = Vector2(916, 650)
		for open in [true, false]:
			var plates: Array = c.plate_rects(c.workshop_layout(), base, open)
			t.check(plates.size() >= 3, "test_ad_290_e at least 3 plates (desk, exit, factor) at %s" % view)
			var obstacles: Array = []
			for i in idols:
				var p: Vector2 = i["p"]
				obstacles.append({"id": "idol_head", "rect": Rect2(p + Vector2(-16, -48), Vector2(32, 36))})
			var items := _items(base)
			for id in items:
				var it: Dictionary = items[id]
				if str(id).begins_with("lamp"):
					obstacles.append({"id": str(id), "rect": it["rect"]})
				elif str(id) in ["factor", "merchant"]:
					var r: Rect2 = it["rect"]
					obstacles.append({"id": str(id) + "_head", "rect": Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4))})
			for i in plates.size():
				var a: Rect2 = plates[i]["rect"]
				t.check(Rect2(Vector2.ZERO, base).encloses(a), "test_ad_290_e plate %s inside room at %s (scale %d)" % [plates[i]["id"], view, int(sc)])
				for o in obstacles:
					t.check(not a.intersects(o["rect"]), "test_ad_290_e plate %s clear of %s at %s" % [plates[i]["id"], o["id"], view])
				for j in range(i + 1, plates.size()):
					t.check(not a.intersects(plates[j]["rect"]), "test_ad_290_e plate %s clear of plate %s at %s" % [plates[i]["id"], plates[j]["id"], view])

func test_ad_290_f_calmer_floor_variant(t) -> void:
	var layout: Dictionary = _canvas().workshop_layout()
	var variant := str(layout.get("floor_variant", ""))
	var differs: bool = variant != "" and variant != "default" or str(layout.get("floor_asset", "")) != AD289_FLOOR
	t.check(differs, "test_ad_290_f layout selects a floor variant other than the AD-289 %s default" % AD289_FLOOR)
	t.equal(variant, "calm", "test_ad_290_f floor_variant is 'calm'")
	t.check(Art.export_manifest().has(str(layout.get("floor_asset", ""))), "test_ad_290_f floor asset is in the manifest")

func test_ad_290_g_crate_clusters_vary(t) -> void:
	var by_id := {}
	for p in _canvas().workshop_layout().get("props", []):
		by_id[str(p.get("id", ""))] = p
	t.check(by_id.has("crate_a") and by_id.has("crate_b"), "test_ad_290_g crate_a and crate_b exist")
	if by_id.has("crate_a") and by_id.has("crate_b"):
		var a: Dictionary = by_id["crate_a"]
		var b: Dictionary = by_id["crate_b"]
		var differ: bool = bool(a.get("flip", false)) != bool(b.get("flip", false)) or str(a.get("art", "")) != str(b.get("art", ""))
		t.check(differ, "test_ad_290_g crate_a and crate_b differ by flip or alternate art")
