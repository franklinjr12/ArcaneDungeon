extends SceneTree
## AD-273 hit-feedback frame strips (not a test: needs a display). Run:
##   xvfb-run -a godot --path . --script res://tests/capture_ad_hit_feedback.gd -- docs/assets/captures
## Writes ad273_hit_feedback_on.png (6 frames: hit, hit, kill; shake + enemy flash) and
## ad273_hit_feedback_reduce_motion.png (same frames, reduce motion: no shake, no flash stacking).
const Flow = preload("res://world/run_flow.gd")
const Driver = preload("res://tests/m3_run_driver.gd")
const Canvas = preload("res://ui/combat_canvas.gd")
const Settings = preload("res://game/core/settings.gd")
const SEED := 20261022
const CELL := Vector2i(640, 360)
var out_dir := "res://docs/assets/captures"
var canvas
var flow

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280, 720)
	call_deferred("_run")

func _frame() -> Image:
	canvas.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	return img

func _strip(name: String, settings) -> void:
	canvas.settings = settings
	var frames: Array = []
	var target = null
	for e in flow.session.enemies:
		if e.target.alive():
			target = e.target
			break
	if target == null:
		print("CAPTURE ", name, " ERR no live enemy")
		return
	var hp: float = target.health.current
	var hf: Dictionary = flow.session.data.get("feel", {}).get("hit_feedback", {})
	for i in 6:
		# frames 0-1 normal hit, 2-3 big hit, 4-5 kill
		if i == 0 or i == 2 or i == 4:
			var dmg: float = 4.0 if i == 0 else (float(hf.get("big_hit_damage", 24.0)) if i == 2 else target.health.current)
			target.health.current = maxf(0.0, target.health.current - dmg)
			var req: Dictionary = ReduceMotionRef.hit_feedback(hf, dmg, i == 4, settings, flow.session)
			canvas.hit_shake_until_usec = Time.get_ticks_usec() + int(req["shake_ms"]) * 1000
		frames.append(await _frame())
	var strip := Image.create(CELL.x * 3, CELL.y * 2, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		strip.blit_rect(frames[i], Rect2i(Vector2i.ZERO, CELL), Vector2i((i % 3) * CELL.x, (i / 3) * CELL.y))
	var err := strip.save_png("%s/%s.png" % [out_dir, name])
	print("CAPTURE ", name, " ", "ok" if err == OK else "ERR %d" % err)
	target.health.current = hp

const ReduceMotionRef = preload("res://ui/reduce_motion.gd")

func _run() -> void:
	flow = Flow.new(SEED)
	canvas = Canvas.new()
	canvas.size = Vector2(1280, 720)
	canvas.view_rect = Rect2(0, 0, 1280, 720)
	root.add_child(canvas)
	canvas.session = flow.session
	# Fight until an enemy is alive and close, then freeze the sim for the strip.
	for i in 600:
		if flow.state != "fighting":
			break
		Driver.fight(flow, 1)
		var alive := 0
		for e in flow.session.enemies:
			if e.target.alive():
				alive += 1
		if i >= 10 and alive > 0:
			break
	canvas.session = flow.session
	var on := Settings.new()
	on.reduce_flashes = false
	on.screen_shake = true
	var off := Settings.new()
	off.reduce_flashes = true
	off.screen_shake = false
	await _strip("ad273_hit_feedback_on", on)
	await _strip("ad273_hit_feedback_reduce_motion", off)
	quit(0)
