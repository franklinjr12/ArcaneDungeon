extends SceneTree
## AD-270 run summary capture (developer capture, needs a display). Run:
##   xvfb-run -a -s '-screen 0 1280x720x24' /usr/local/bin/godot --path . --script res://tests/capture_ad270_summary.gd -- $TMPDIR/ad270
## Writes summary_<win|death>_<1280x720|1920x1080>.png into the given directory.
var out_dir := "user://ad270"
var failed := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("user://") else out_dir)
	call_deferred("_run")

func _run() -> void:
	for kind in ["win", "death"]:
		for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
			await _shoot(kind, size)
	quit(1 if failed else 0)

func _shoot(kind: String, size: Vector2i) -> void:
	root.size = size
	var control = load("res://scenes/run.tscn").instantiate()
	root.add_child(control)
	current_scene = control
	control.set_physics_process(false)
	control._stats_recorded = true
	await process_frame
	var flow = control.flow
	flow.run.record_damage("fire", 120.0)
	flow.run.record_damage("water", 40.0)
	flow.run.record_damage("lightning", 85.0)
	flow.run.record_combo("conduct")
	flow.run.record_combo("conduct")
	flow.run.record_coins_earned(34)
	flow.run.record_coins_spent(10)
	flow.state = "won" if kind == "win" else "dead"
	control._redraw_panel()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var base := out_dir
	if base.begins_with("user://"):
		base = ProjectSettings.globalize_path(base)
	var path := "%s/summary_%s_%dx%d.png" % [base, kind, size.x, size.y]
	var err := root.get_texture().get_image().save_png(path)
	print("CAPTURE ", path, " ", "ok" if err == OK else "ERR %d" % err)
	failed = failed or err != OK
	control.queue_free()
	await process_frame
