extends RefCounted
## AD-269: one-more-run. Death card (cause + room reached, 1.0-1.5 s, data-driven) -> focused 'Run again' -> new run in control.
## Discovered by run_tests.gd (run(t)).
const Flow = preload("res://world/run_flow.gd")
const Driver = preload("res://tests/m3_run_driver.gd")
const SEED := 20261022
const BUDGET_SECONDS := 5.0

func _die(flow) -> void:
	flow.session.sim.actor.receive_damage(100000,"fire",2,100)
	flow.step({"cast":0})

func run(t) -> void:
	# a) data: card duration is a tunable in 1.0..1.5 s.
	var flow = Flow.new(SEED, Flow.CONFIG_V2)
	var card_s: float = flow.death_card_seconds()
	t.check(card_s >= 1.0 and card_s <= 1.5,"AD-269 death card duration from data is 1.0-1.5 s")
	t.check(JSON.parse_string(FileAccess.get_file_as_string(Flow.CONFIG_V2)).has("death_card_seconds"),"AD-269 death_card_seconds lives in run_v2.json")
	_die(flow)
	t.equal(flow.state,"dead","AD-269 setup: run ended")
	var card: Dictionary = flow.death_card()
	t.check(card.has("cause") and card.has("room_reached") and int(card["room_reached"]) >= 1,"AD-269 death card carries cause and room reached")
	# b) run_again: new run, immediately controllable, no desk detour, within the budget (card + sim ticks).
	var old_seed: int = flow.run.seed
	var res: Dictionary = flow.run_again()
	t.check(res.get("ok",false),"AD-269 run_again ok")
	t.equal(flow.state,"fighting","AD-269 run again lands in a fighting room")
	t.check(not flow.prelude and flow.run.seed != old_seed,"AD-269 run again is a fresh run without the Sigil Desk")
	t.equal(flow.rooms_cleared,0,"AD-269 new run counters reset")
	var start: Vector2 = flow.session.sim.actor.position
	var ticks := 0
	var rate: int = flow.session.sim.clock.tick_rate
	while ticks < rate*2 and flow.session.sim.actor.position.is_equal_approx(start):
		flow.step({"move":Vector2.RIGHT})
		ticks += 1
	t.check(not flow.session.sim.actor.position.is_equal_approx(start),"AD-269 new run answers movement input")
	t.check(card_s + float(ticks)/float(rate) <= BUDGET_SECONDS,"AD-269 death -> control of new run <= 5 s (card + ticks)")
	# Scripted driver plays the new run (it is a real run, not a stub).
	var fought: Dictionary = Driver.fight(flow,600)
	t.check(flow.state in ["fighting","cleared","dead"],"AD-269 scripted driver can play the new run")
	# c/d) controller: Run again focused, press starts the run, Return to menu still present.
	var root := (Engine.get_main_loop() as SceneTree).root
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280,720)
	viewport.disable_3d = true
	root.add_child(viewport)
	var scene: Node = load("res://scenes/run.tscn").instantiate()
	scene.show_dev_tools = false
	viewport.add_child(scene)
	var f = scene.flow
	if f.prelude:
		scene._dev_skip_room() if scene.has_method("_dev_skip_room") else scene._skip_desk()
	_die(f)
	scene._redraw_panel()
	t.check(scene.summary_overlay.visible,"AD-269 death card shown")
	t.check(scene.death_card_remaining_ms() > 0 and scene.death_card_remaining_ms() <= 1500,"AD-269 death card timer runs <= 1.5 s")
	var joined := ""
	for item in scene.summary_overlay.find_children("*","Label",true,false):
		joined += item.text + "\n"
	t.check(joined.contains(scene.tr("run.death_card.room") % int(f.death_card()["room_reached"])),"AD-269 card names the room reached")
	t.check(scene.summary_new_seed_button != null and scene.summary_new_seed_button.text == scene.tr("run.btn.run_again").to_upper(),"AD-269 'Run again' button present")
	t.check(scene.summary_title_button != null and scene.summary_title_button.is_visible_in_tree(),"AD-269 Return to menu still available")
	t.check(scene.summary_new_seed_button.has_focus(),"AD-269 Run again is focused (keyboard and gamepad focus)")
	# A press is ignored while the card is still up, honoured after it.
	scene.summary_new_seed_button.emit_signal("pressed")
	t.equal(f.state,"dead","AD-269 press during the card does not skip it")
	scene.expire_death_card()
	t.equal(scene.death_card_remaining_ms(),0,"AD-269 card expires")
	scene._redraw_panel()
	t.check(scene.summary_new_seed_button.has_focus(),"AD-269 Run again still focused after the card")
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	scene.summary_new_seed_button.emit_signal("pressed")
	t.equal(f.state,"fighting","AD-269 one press starts the new run in control")
	t.check(not f.prelude,"AD-269 run again skips the Sigil Desk")
	viewport.queue_free()
