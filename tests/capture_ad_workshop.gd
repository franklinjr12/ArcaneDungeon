extends SceneTree
## AD-276 workshop capture (developer capture, not a test: needs a display). Run ALONE:
##   xvfb-run -a /usr/local/bin/godot --path . --script res://tests/capture_ad_workshop.gd -- /tmp/ad276_caps
## Writes ad276_<w>x<h>_<idle|walk|cast>.png per size (1280x720, 1920x1080) into the given directory
## (default user://ad276). Keep captures outside the repo; the Drive upload is manual.
const SETTLE_FRAMES := 4
var out_dir := "user://ad276"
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
		var tag := "ad276_%dx%d" % [size.x, size.y]
		var actor = flow.range_sim.actor
		var home: Vector2 = actor.position
		control.test_canvas.hover = home + Vector2(120, 40)
		await _shoot(tag + "_idle")
		actor.position = home + Vector2(14, 0)
		control.test_canvas.queue_redraw()
		await process_frame
		actor.position = home + Vector2(28, 0)
		await _shoot(tag + "_walk")
		control._test_cast_slot(0, control.test_canvas.hover)
		await _shoot(tag + "_cast")
	quit(1 if failed else 0)
