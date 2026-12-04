extends SceneTree
## AD-270/AD-278 run summary capture (developer capture, needs a display). Run:
##   xvfb-run -a -s '-screen 0 1920x1080x24' /usr/local/bin/godot --path . --script res://tests/capture_ad270_summary.gd -- $TMPDIR/ad270
## Drives a scripted run (fixed seed) to a real WIN and to a real DEATH, waits until the summary overlay is the visible
## screen, then writes summary_<win|death>_<1280x720|1920x1080>.png into the given directory.
## Exit code: 0 ok; 1 summary not visible / save error / win and death images identical; 2 watchdog (300 s).
const Driver = preload("res://tests/m3_run_driver.gd")
const SEED := 20261022
const WATCHDOG_SECONDS := 300.0
var out_dir := "user://ad270"
var failed := false
var hashes := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if out_dir.begins_with("user://"):
		out_dir = ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var watchdog := create_timer(WATCHDOG_SECONDS, true, false, true)
	watchdog.timeout.connect(func():
		printerr("CAPTURE FAIL watchdog: exceeded %d s" % int(WATCHDOG_SECONDS))
		quit(2))
	call_deferred("_run")

func _run() -> void:
	for kind in ["win", "death"]:
		for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
			await _shoot(kind, size)
	for size in ["1280x720", "1920x1080"]:
		var w: String = hashes.get("win_" + size, "")
		var d: String = hashes.get("death_" + size, "")
		if w == "" or d == "" or w == d:
			printerr("CAPTURE FAIL %s: win and death images are identical or missing (%s / %s)" % [size, w, d])
			failed = true
	print("CAPTURE ", "FAILED" if failed else "OK")
	quit(1 if failed else 0)

func _fail(msg: String) -> void:
	printerr("CAPTURE FAIL ", msg)
	failed = true

func _shoot(kind: String, size: Vector2i) -> void:
	root.size = size
	var control = load("res://scenes/run.tscn").instantiate()
	control.perf_seed = SEED # fixed seed, and no resume from a player save
	root.add_child(control)
	current_scene = control
	control.set_physics_process(false)
	control._stats_recorded = true # keep the capture out of the player's save
	await process_frame
	var flow = control.flow
	if flow.prelude:
		flow.finish_prelude(true) # leave the Sigil Desk workshop prelude, enter room 1
	if kind == "win":
		_play_to_win(flow)
	else:
		_play_to_death(flow)
	flow.run.record_damage("fire", 120.0)
	flow.run.record_damage("water", 40.0)
	flow.run.record_damage("lightning", 85.0)
	flow.run.record_combo("conduct")
	flow.run.record_combo("conduct")
	flow.run.record_coins_earned(34)
	flow.run.record_coins_spent(10)
	control._redraw_panel()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var want := "won" if kind == "win" else "dead"
	if flow.state != want:
		_fail("%s %s: flow.state is '%s', expected '%s'" % [kind, size, flow.state, want])
	if control.summary_overlay == null or not control.summary_overlay.is_visible_in_tree():
		_fail("%s %s: summary overlay is not visible" % [kind, size])
	if control.workshop_holder.is_visible_in_tree():
		_fail("%s %s: workshop is still visible" % [kind, size])
	var tag := "%dx%d" % [size.x, size.y]
	var path := "%s/summary_%s_%s.png" % [out_dir, kind, tag]
	var img := root.get_texture().get_image()
	var err := img.save_png(path)
	hashes["%s_%s" % [kind, tag]] = str(hash(img.get_data()))
	print("CAPTURE ", path, " ", "ok" if err == OK else "ERR %d" % err, " state=", flow.state)
	failed = failed or err != OK
	control.queue_free()
	await process_frame

## Same scripted route as the AD-138/AD-259 tests: kill every encounter, take rewards, walk each exit until the run is won.
func _play_to_win(flow) -> void:
	for guard in 120:
		if flow.state == "fighting":
			for i in 3000:
				if flow.state != "fighting":
					break
				for enemy in flow.session.enemies:
					if enemy.target.alive():
						enemy.target.receive_damage(100000, "fire", 1, 100)
				flow.step()
		if flow.state == "won" or flow.state == "dead":
			return
		if flow.state == "cleared" and not flow.reward_collected and flow.room.values["type"] != "boss":
			flow.choose_reward(0)
		var pos: Vector2 = flow.room.marker("exit")
		flow.session.sim.actor.position = pos
		flow.try_exit(pos, true)
	_fail("win route did not finish in 120 steps (state %s)" % flow.state)

func _play_to_death(flow) -> void:
	flow.session.sim.actor.receive_damage(100000, "fire", 2, 100)
	flow.step({"cast": 0})
