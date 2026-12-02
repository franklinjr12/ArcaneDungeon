extends SceneTree
## AD-277/AD-282/AD-284 workshop capture (developer capture, not a test: needs a display). run ALONE with
##   xvfb-run -a /usr/local/bin/godot --path . --script res://tests/capture_ad_workshop.gd -- <dir outside the repo>
## AD-290: names are ad290_<w>x<h>_... Writes ad287_<w>x<h>_{overview,desk,practice,shop_open}.png per size (1280x720, 1920x1080) into the given directory
## (AD-284 idols + factor talk; AD-287 render-path fix, shop_open on a talk frame that differs from idle; AD-286 retake: overview is the only spawn frame, shop_open is taken at the desk; use /workspace/tmp/capt/AD-287).
## AD-286 also writes full_frame_<w>x<h>_workshop.png (normal play, no debug) for the visual audit.
## (default user://ad277). Never commit captures; the Drive upload is manual.
const SETTLE_FRAMES := 4
var out_dir := "user://ad277"
var control
var flow
var failed := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("user://") else out_dir)
	call_deferred("_run")

func _path(name: String) -> String:
	var base := out_dir
	if base.begins_with("user://"):
		base = ProjectSettings.globalize_path(base)
	return "%s/%s.png" % [base, name]

func _shoot(name: String) -> void:
	control.test_canvas.queue_redraw()
	for i in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(_path(name))
	print("CAPTURE ", _path(name), " ", "ok" if err == OK else "ERR %d" % err)
	if err != OK:
		failed = true

## AD-289: also write the same normal-play frame as ad290_<w>x<h>_<view> and full_frame_<w>x<h>_<view>.
func _shoot_289(size: Vector2i, view: String, old_name: String = "") -> void:
	var tag := "%dx%d_%s" % [size.x, size.y, view]
	await _shoot("ad290_" + tag)
	var img := root.get_texture().get_image()
	var err := img.save_png(_path("full_frame_" + tag))
	print("CAPTURE ", _path("full_frame_" + tag), " ", "ok" if err == OK else "ERR %d" % err)
	if err != OK:
		failed = true
	if old_name != "":
		img.save_png(_path(old_name))

func _to_workshop() -> bool:
	for guard in 80:
		if flow.state == "fighting":
			for i in 3000:
				if flow.state != "fighting":
					break
				for enemy in flow.session.enemies:
					if enemy.target.alive():
						enemy.target.receive_damage(100000, "fire", 1, 100)
				flow.step()
		if flow.state == "workshop" and not flow.prelude:
			return true
		if flow.state == "won" or flow.state == "dead":
			return false
		if flow.state == "cleared" and not flow.reward_collected and flow.room.values["type"] != "boss":
			flow.choose_reward(0)
		var pos: Vector2 = flow.room.marker("exit")
		flow.session.sim.actor.position = pos
		flow.try_exit(pos, true)
	return false

func _run() -> void:
	root.size = Vector2i(1280, 720)
	control = load("res://scenes/run.tscn").instantiate()
	root.add_child(control)
	current_scene = control
	control.set_physics_process(false)
	control._stats_recorded = true
	await process_frame
	flow = control.flow
	if not _to_workshop():
		print("CAPTURE FAILED: could not reach the first workshop")
		quit(1)
		return
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		await process_frame
		# AD-286: no separate ad277 workshop frame; it was the same frame as the ad284 overview (identical md5).
		await _shoot_ad282(size)
	quit(1 if failed else 0)

## AD-282/AD-284: overview (mage at spawn), desk (inside the Sigil Desk interact zone), practice (left end of the mat).
func _shoot_ad282(size: Vector2i) -> void:
	var tag := "ad290_%dx%d" % [size.x, size.y]
	var view: Vector2 = control.test_canvas.size
	var canvas_script = load("res://ui/sandbox_canvas.gd")
	var items: Array = canvas_script.resolve_layout(canvas_script.workshop_layout(), view)
	var spawn: Vector2 = control.test_canvas.runner.actor.position
	control.test_canvas.hover = spawn + Vector2(120, 40)
	await _shoot_289(size, "overview", tag + "_overview")
	for it in items:
		if str(it["id"]) == "sigil_desk":
			var z: Rect2 = it["zone"]
			control.test_canvas.runner.actor.position = z.get_center()
			if not canvas_script.desk_in_range(control.test_canvas.runner.actor.position, view):
				print("CAPTURE WARN: desk zone centre not in range")
				failed = true
		elif str(it["id"]) == "practice_mat":
			var r: Rect2 = it["rect"]
			control.test_canvas.runner.actor.position = Vector2(r.position.x - 24.0, r.get_center().y)
	# desk first, then practice (the loop above leaves the practice position; redo desk shot order)
	for it in items:
		if str(it["id"]) == "sigil_desk":
			control.test_canvas.runner.actor.position = (it["zone"] as Rect2).get_center()
	control.test_canvas.hover = control.test_canvas.runner.actor.position + Vector2(0, 120)
	if not control.workshop_panel_open:
		control.toggle_workshop_panel()
	await _shoot_289(size, "desk", tag + "_desk")
	if control.workshop_panel_open:
		control.toggle_workshop_panel()
	for it in items:
		if str(it["id"]) == "practice_mat":
			var r2: Rect2 = it["rect"]
			control.test_canvas.runner.actor.position = Vector2(r2.position.x - 24.0, r2.get_center().y)
	control.test_canvas.hover = control.test_canvas.runner.actor.position + Vector2(160, 0)
	await _shoot_289(size, "practice", tag + "_practice")
	control.test_canvas.runner.actor.position = spawn
	# AD-284/AD-286: factor talking while the shop panel is open, with the actor at the Sigil Desk
	for it in items:
		if str(it["id"]) == "sigil_desk":
			control.test_canvas.runner.actor.position = (it["zone"] as Rect2).get_center()
	control.test_canvas.hover = control.test_canvas.runner.actor.position + Vector2(0, 120)
	# AD-286: the clock is frozen while physics is off, so the talk loop stays on whichever frame tick 0 gives.
	# Advance only the clock tick (no game logic) until the talk tag is on index 1 (sprite frame 5, the open mouth).
	# AD-287: the render path is correct (factor drawn once via the tagged path, atlas talk frames differ from idle), so
	# the AD-286 identical pixels came from the frozen clock; this frame is a talk frame that differs from idle.
	var art = load("res://ui/pixel_art_renderer.gd")
	var clk = control.test_canvas.runner.clock
	for guard in 480:
		if art.export_prop_tag_index("ad_npc_guild_factor", "talk", clk.tick) == 1:
			break
		clk.step_once()
	control.test_canvas.shop_open = true
	control.test_canvas.queue_redraw()
	await _shoot_289(size, "shop_open", tag + "_shop_open")
	control.test_canvas.shop_open = false
	control.test_canvas.runner.actor.position = spawn
	control.test_canvas.queue_redraw()
	# AD-286 visual audit: normal play at the spawn, no debug overlay, at a later tick so it is not a byte copy of overview.
	control.test_canvas.hover = spawn + Vector2(120, 40)
	await _shoot("full_frame_%dx%d_workshop" % [size.x, size.y])
