extends SceneTree
## AD-277/AD-282/AD-284/AD-291 workshop capture (developer capture, not a test: needs a display). run ALONE with
##   xvfb-run -a /usr/local/bin/godot --path . --script res://tests/capture_ad_workshop.gd -- <dir outside the repo>
## Writes ad291_<w>x<h>_{overview,desk,practice,shop_open}.png per size (1280x720, 1920x1080) into the given directory.
## Each shot has a sidecar ad291_<w>x<h>_<view>.json with the factor draw state at that frame (tag, frame index, src rect).
## AD-291: shop_open opens the shop through the player path (actor walked to the factor, the open-merchant button pressed,
## shop overlay awaited) instead of setting the canvas flag; the factor has no interact in code, so the walk is a
## teleport to its foot point and the shop is opened by the same button a player clicks.
## Also writes ad291_<w>x<h>_factor_{idle,talk}_<k>_x4.png (4x crops of the factor rect, idle 0-2 and talk 0-2) and
## full_frame_<w>x<h>_{overview,shop_open}.png (normal play, no debug overlay) for the visual audit.
## (default user://ad277). Never commit captures; the Drive upload is manual.
const SETTLE_FRAMES := 4
const STEM := "ad_npc_guild_factor"
var out_dir := "user://ad277"
var control
var flow
var failed := false
var report: Array = []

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

func _write_json(name: String, data: Dictionary) -> void:
	var base := out_dir
	if base.begins_with("user://"):
		base = ProjectSettings.globalize_path(base)
	var f := FileAccess.open("%s/%s.json" % [base, name], FileAccess.WRITE)
	if f == null:
		print("CAPTURE ERR could not write sidecar ", name)
		failed = true
		return
	f.store_string(JSON.stringify(data, "  "))

func _settle() -> void:
	control.test_canvas.queue_redraw()
	for i in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw

func _shoot(name: String) -> void:
	await _settle()
	var err := root.get_texture().get_image().save_png(_path(name))
	print("CAPTURE ", _path(name), " ", "ok" if err == OK else "ERR %d" % err)
	if err != OK:
		failed = true

## Draw state of the factor at `tick` for the tag the canvas picks (open = talk, closed = idle). Same index math as _draw.
func _factor_state(open: bool, tick: int) -> Dictionary:
	var art = load("res://ui/pixel_art_renderer.gd")
	var canvas_script = load("res://ui/sandbox_canvas.gd")
	var tag: String = canvas_script.factor_tag(open)
	var m: Dictionary = art.export_manifest()[STEM]
	var idx: int = art.export_prop_tag_index(STEM, tag, tick)
	var j: Dictionary = art._export_json(STEM)
	var fr: Dictionary = j["frames"][int(m["tags"][tag]["from"]) + idx]["frame"]
	return {"tag": tag, "tick": tick, "frame_index": idx, "sheet_frame": int(m["tags"][tag]["from"]) + idx,
		"src": [fr["x"], fr["y"], fr["w"], fr["h"]]}

## Tick at which the factor draws frame `index` of `open` ? talk : idle (the clock is stepped, no game logic runs).
func _seek_factor_frame(open: bool, index: int) -> int:
	var art = load("res://ui/pixel_art_renderer.gd")
	var canvas_script = load("res://ui/sandbox_canvas.gd")
	var clk = control.test_canvas.runner.clock
	for guard in 960:
		if art.export_prop_tag_index(STEM, canvas_script.factor_tag(open), clk.tick) == index:
			break
		clk.step_once()
	return clk.tick

func _factor_item(view: Vector2) -> Dictionary:
	var canvas_script = load("res://ui/sandbox_canvas.gd")
	for it in canvas_script.resolve_layout(canvas_script.workshop_layout(), view):
		if str(it["art"]) == STEM:
			return it
	return {}

## Screen-space rect of the factor sprite as _draw places it (pivot 2x, frame size 2x in canvas pixels).
func _factor_screen_rect(view: Vector2) -> Rect2:
	var art = load("res://ui/pixel_art_renderer.gd")
	var it := _factor_item(view)
	var m: Dictionary = art.export_manifest()[STEM]
	var pv := Vector2(float(m["pivot"][0]), float(m["pivot"][1]))
	var canvas_rect := Rect2(Vector2(it["at"]) - pv * 2.0, Vector2(float(m["canvas"][0]), float(m["canvas"][1])) * 2.0)
	# canvas -> viewport (global transform) -> window pixels (the viewport's stretch transform, which scales at 1920x1080)
	var xf: Transform2D = control.get_viewport().get_final_transform() * control.test_canvas.get_global_transform_with_canvas()
	var p0: Vector2 = xf * canvas_rect.position
	var p1: Vector2 = xf * canvas_rect.end
	return Rect2(p0, p1 - p0)

## AD-291: 4x crop of the factor rect from the current screen image.
func _save_factor_crop(img: Image, rect: Rect2, name: String) -> void:
	var r := Rect2i(Vector2i(rect.position.floor()), Vector2i(rect.size.ceil()))
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var crop := img.get_region(r)
	crop.resize(r.size.x * 4, r.size.y * 4, Image.INTERPOLATE_NEAREST)
	var err := crop.save_png(_path(name))
	print("CAPTURE ", _path(name), " ", "ok" if err == OK else "ERR %d" % err)
	if err != OK:
		failed = true

## AD-287/AD-291: the shot plus its sidecar (draw state of the factor at this frame and the UI state).
func _shoot_feature(size: Vector2i, view: String, open: bool) -> void:
	var tag := "%dx%d_%s" % [size.x, size.y, view]
	await _settle()
	var img := root.get_texture().get_image()
	var clk = control.test_canvas.runner.clock
	var state := _factor_state(open, clk.tick)
	state["shop_open"] = control.test_canvas.shop_open
	state["shop_overlay_visible"] = control.shop_overlay.visible
	state["workshop_panel_open"] = control.workshop_panel_open
	state["actor"] = [control.test_canvas.runner.actor.position.x, control.test_canvas.runner.actor.position.y]
	state["screen_size"] = [size.x, size.y]
	var name := "ad291_" + tag
	var err := img.save_png(_path(name))
	print("CAPTURE ", _path(name), " ", "ok" if err == OK else "ERR %d" % err)
	if err != OK:
		failed = true
	_write_json(name, state)
	report.append({"shot": name, "state": state})

## AD-291: normal play (no debug overlay), used by the visual audit.
func _shoot_full(size: Vector2i, view: String) -> void:
	await _settle()
	await _shoot("full_frame_%dx%d_%s" % [size.x, size.y, view])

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
	# AD-291: the game rebuilds the run panel on the state change (builds the shop content and the open-merchant button).
	# The workshop auto-opens the merchant once; close it so the overview/desk/practice shots are the spawn state.
	control._redraw_panel()
	await process_frame
	if control.shop_open:
		control._set_shop_open(false)
	control._redraw_panel()
	await process_frame
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		await process_frame
		await _shoot_sizes(size)
	_write_json("ad291_report", {"shots": report})
	quit(1 if failed else 0)

func _walk_to(p: Vector2) -> void:
	control.test_canvas.runner.actor.position = p

func _shoot_sizes(size: Vector2i) -> void:
	var tag := "ad291_%dx%d" % [size.x, size.y]
	var view: Vector2 = control.test_canvas.size
	var canvas_script = load("res://ui/sandbox_canvas.gd")
	var items: Array = canvas_script.resolve_layout(canvas_script.workshop_layout(), view)
	var spawn: Vector2 = control.test_canvas.runner.actor.position
	# overview: spawn, normal play (no debug); also the full-frame audit shot
	control.test_canvas.hover = spawn + Vector2(120, 40)
	await _shoot_feature(size, "overview", false)
	await _shoot_full(size, "overview")
	# desk: inside the Sigil Desk interact zone, desk panel open
	for it in items:
		if str(it["id"]) == "sigil_desk":
			_walk_to((it["zone"] as Rect2).get_center())
			if not canvas_script.desk_in_range(control.test_canvas.runner.actor.position, view):
				print("CAPTURE WARN: desk zone centre not in range")
				failed = true
	control.test_canvas.hover = control.test_canvas.runner.actor.position + Vector2(0, 120)
	if not control.workshop_panel_open:
		control.toggle_workshop_panel()
	await _shoot_feature(size, "desk", false)
	if control.workshop_panel_open:
		control.toggle_workshop_panel()
	# practice: left end of the mat
	for it in items:
		if str(it["id"]) == "practice_mat":
			var r: Rect2 = it["rect"]
			_walk_to(Vector2(r.position.x - 24.0, r.get_center().y))
	control.test_canvas.hover = control.test_canvas.runner.actor.position + Vector2(160, 0)
	await _shoot_feature(size, "practice", false)
	_walk_to(spawn)
	# shop_open: the merchant is opened by the player's own input. In a shrine workshop the statue is the in-world
	# shop trigger: walk into its interact radius and press the interact action (run_controller._input -> _shrine_interact).
	# In an ordinary workshop the open-merchant button is the trigger: walk to the factor's foot point, press the button.
	_walk_to(spawn)
	var shrine_objs: Array = control.flow.shrine_objects()
	var statue := {}
	for obj in shrine_objs:
		if str(obj["id"]) == "statue":
			statue = obj
	var fac := _factor_item(view)
	var fat: Vector2 = fac["at"]
	if not statue.is_empty():
		var sp: Vector2 = statue["position"]
		_walk_to(sp + Vector2(0.0, 24.0))
		control.test_canvas.hover = sp + Vector2(0.0, -10.0)
		await process_frame
		var press := InputEventAction.new()
		press.action = "interact"
		press.pressed = true
		Input.parse_input_event(press)
	else:
		_walk_to(fat + Vector2(-40.0, 0.0))
		control.test_canvas.hover = fat + Vector2(-40.0, -10.0)
		if not control.workshop_panel_open:
			control.toggle_workshop_panel()
		await process_frame
		var btn = control.shop_reopen_button
		if btn != null and is_instance_valid(btn):
			btn.pressed.emit()
		else:
			print("CAPTURE WARN: no shop trigger (statue or open-merchant button) in this workshop")
	for guard in 60:
		if control.shop_overlay.visible:
			break
		await process_frame
	if not control.shop_overlay.visible:
		print("CAPTURE WARN: shop overlay did not open")
		failed = true
	# AD-291: talk frame 1 of the talk tag (the open mouth) is the shot; the clock is stepped only, no game logic.
	_seek_factor_frame(true, 1)
	await _shoot_feature(size, "shop_open", true)
	await _shoot_full(size, "shop_open")
	# factor crops at 4x: idle 0-2 and talk 0-2 (screen space, taken from the frame each state draws)
	var clk = control.test_canvas.runner.clock
	var rect := _factor_screen_rect(view)
	for k in 3:
		_seek_factor_frame(true, k)
		await _settle()
		_save_factor_crop(root.get_texture().get_image(), rect, "%s_factor_talk_%d_x4" % [tag, k])
	# idle crops: close the shop so the factor draws its idle tag
	control._set_shop_open(false)
	for k in 3:
		_seek_factor_frame(false, k)
		await _settle()
		_save_factor_crop(root.get_texture().get_image(), rect, "%s_factor_idle_%d_x4" % [tag, k])
	# leave the workshop as it was for the next size
	control.test_canvas.runner.actor.position = spawn
	control.test_canvas.hover = spawn + Vector2(120, 40)
	if control.workshop_panel_open:
		control.toggle_workshop_panel()
	control.test_canvas.queue_redraw()
