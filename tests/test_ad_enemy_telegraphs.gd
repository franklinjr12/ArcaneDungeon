extends RefCounted
## AD-272: every non-boss enemy attack in maps 1-2 (ruins + cistern) has a readable wind-up:
## 0.3-0.6 s (18-36 ticks @60 Hz) with a visible telegraph (area marker via the attack intent, or a flash <= 0.1 s).
const Session = preload("res://combat/combat_session.gd")

const TUNING := "res://combat/combat_tuning_v1.json"
const ROOMS := ["res://world/data/rooms_ruins_v1.json","res://world/data/rooms_cistern_v1.json"]
const TICK_RATE := 60
const MIN_S := 0.3
const MAX_S := 0.6
const FLASH_MAX_S := 0.1
## Not attackers: pure support/utility (no damage, no attack behaviour) or contact tethers with no strike.
const NOT_ATTACKS := ["lantern_wisp","ash_censer","lamprey"]
const AREA_GEOMETRIES := ["melee","ranged","line"]

func run(t) -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING))["enemies"]
	var kinds := _map_kinds()
	t.check(kinds.size() >= 10,"AD-272 maps 1-2 enemy list is read from room data (%d kinds)" % kinds.size())
	for kind in kinds:
		if not tuning.has(kind):
			t.check(false,"AD-272 %s exists in enemy tuning" % kind)
			continue
		var e: Dictionary = tuning[kind]
		if kind in NOT_ATTACKS:
			t.check(float(e["damage"]) == 0.0,"AD-272 %s is excluded only because it deals no attack damage" % kind)
			continue
		var ticks := int(e["telegraph_ticks"])
		var seconds := float(ticks)/float(TICK_RATE)
		t.check(seconds >= MIN_S-0.0001 and seconds <= MAX_S+0.0001,
			"AD-272 %s wind-up %d ticks = %.3f s is within 0.3-0.6 s" % [kind,ticks,seconds])
		t.check(str(e["attack_kind"]) in AREA_GEOMETRIES,"AD-272 %s telegraph is an area marker (attack_kind %s)" % [kind,e["attack_kind"]])
		_live_intent(t,kind,ticks)

## Unique enemy kinds referenced by the ruins and cistern room data.
func _map_kinds() -> Array:
	var found := {}
	for path in ROOMS:
		_collect(JSON.parse_string(FileAccess.get_file_as_string(path)),found)
	var out: Array = found.keys()
	out.sort()
	return out

func _collect(node: Variant, found: Dictionary) -> void:
	var enemies := {}
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING))["enemies"]
	if typeof(node) == TYPE_DICTIONARY:
		for key in node:
			_collect(node[key],found)
	elif typeof(node) == TYPE_ARRAY:
		for item in node:
			_collect(item,found)
	elif typeof(node) == TYPE_STRING and tuning.has(node):
		found[node] = true
	enemies.clear()

## Spawns the enemy next to the player and checks the live attack intent exposed during the wind-up.
func _live_intent(t, kind: String, ticks: int) -> void:
	var s = Session.new(272,"empty",0)
	var enemy = s.spawn_enemy(kind,s.sim.actor.position+Vector2(90,0))
	if kind == "deep_eel":
		# Lurker: needs its pool; the player stands on the shore (same setup as the AD-139 lunge test).
		enemy = s.spawn_enemy(kind,Vector2(500,820))
		s.set_water([{"kind":"deep","rect":[200,770,600,100]}])
		s.sim.actor.position = Vector2(500,700)
	if enemy == null:
		t.check(false,"AD-272 %s spawns for the live telegraph check" % kind)
		return
	var snap := {}
	for i in 400:
		s.step()
		if enemy.intent != null:
			snap = enemy.intent.snapshot()
			break
	t.check(not snap.is_empty(),"AD-272 %s exposes an attack intent (telegraph) during wind-up" % kind)
	if snap.is_empty():
		return
	t.check(int(snap.get("telegraph_ticks",-1)) == ticks,"AD-272 %s intent telegraph_ticks matches data" % kind)
	t.check(str(snap.get("geometry","")) in AREA_GEOMETRIES and float(snap.get("range",0.0)) > 0.0,
		"AD-272 %s intent carries an area geometry and range" % kind)
