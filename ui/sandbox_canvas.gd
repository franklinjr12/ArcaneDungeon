extends Control
## M1 spell sandbox with reference-guided pixel sprites; gameplay is untouched.
signal world_click(point: Vector2, button: int)
const Art = preload("res://ui/pixel_art_renderer.gd")
var runner
var hover := Vector2(420,340)
var selected_id := -1
## Optional exit door (Sigil Desk); Vector2.INF hides it.
var door_at := Vector2.INF
var door_open := true
## AD-259: in-world shrine objects [{art_key, position}] and the interact prompt above the nearest one.
var shrine_objects: Array = []
## AD-263: the shrine room's art key (data room_art_key), drawn as the floor medallion under the objects.
var shrine_room_key := ""
var shrine_prompt := ""
var shrine_prompt_at := Vector2.INF
## AD-276: debug labels are off by default and never drawn in release builds.
var show_debug := false
var _last_actor_at := Vector2.INF
## AD-277: workshop environment layout (data), cached.
const WORKSHOP_LAYOUT_PATH := "res://world/data/workshop_layout.json"
static var _workshop_layout: Dictionary = {}

static func workshop_layout() -> Dictionary:
	if _workshop_layout.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(WORKSHOP_LAYOUT_PATH))
		if parsed is Dictionary:
			_workshop_layout = parsed
	return _workshop_layout

## Resolves the merchant, exit and dressing props to [{id, art, at, rect}] in view pixels.
static func resolve_layout(layout: Dictionary, view: Vector2) -> Array:
	var out: Array = []
	var entries: Array = []
	var m: Dictionary = layout.get("merchant", {})
	if not m.is_empty():
		entries.append({"id": "merchant", "art": str(m.get("art", "")), "at": Vector2(float(m.get("x", 0)) * view.x, float(m.get("y", 0)) * view.y)})
	var ex: Dictionary = layout.get("exit", {})
	if not ex.is_empty():
		# Matches ui/run_controller.gd desk_door_position().
		entries.append({"id": "exit", "art": str(ex.get("art", "")), "at": Vector2(view.x - 44.0, view.y * 0.5)})
	for p in layout.get("props", []):
		entries.append({"id": str(p.get("id", "")), "art": str(p.get("art", "")), "at": Vector2(float(p.get("x", 0)) * view.x, float(p.get("y", 0)) * view.y)})
	for e in entries:
		if Art.export_manifest().has(e["art"]):
			e["rect"] = Art.export_prop_rect(e["art"], e["at"])
			out.append(e)
	return out

## AD-276: mage animation for the workshop, mirrors combat's idle/walk/cast selection.
static func mage_anim(aim: Vector2, actor_pos: Vector2, tick: int, moving: bool, casting: bool) -> Dictionary:
	var facing := Art.mage_facing(aim-actor_pos)
	var dir: String = facing["dir"]
	var face: bool = facing["face_left"]
	if casting:
		var tag := "cast_"+dir
		return {"tag":tag,"elapsed":tick%maxi(1,Art.actor_tag_ticks("mage",tag)),"face_left":face}
	return {"tag":("walk_" if moving else "idle_")+dir,"elapsed":tick,"loop":true,"face_left":face}

static func tr_mage_label() -> String:
	return TranslationServer.translate("combat." + "mage_label")

static func debug_label_strings(release: bool, runner_target_ids: Array) -> Array:
	if release:
		return []
	var out: Array = [tr_mage_label()]
	for id in runner_target_ids:
		out.append("#"+str(id))
	return out

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
		world_click.emit(event.position,event.button_index)
		accept_event()

func _draw() -> void:
	var layout := workshop_layout()
	Art.workshop_floor(self,size,str(layout.get("floor_asset","")))
	Art.workshop_wall(self,size,str(layout.get("wall_asset","")))
	var pa: Dictionary = layout.get("practice_area",{})
	if not pa.is_empty():
		Art.workshop_rug(self,Rect2(float(pa["x"])*size.x,float(pa["y"])*size.y,float(pa["w"])*size.x,float(pa["h"])*size.y),str(layout.get("floor_asset","")))
	if runner == null or not runner.initialized:
		return
	var tick: int = runner.clock.tick
	for it in resolve_layout(layout,size):
		if str(it["id"]) != "exit":
			Art.export_prop(self,str(it["art"]),it["at"],tick)
	if door_at != Vector2.INF:
		Art.export_prop(self,str(layout.get("exit",{}).get("art","")),door_at,tick)
		_label(door_at+Vector2(-30,-39),tr("hud.exit_door") if door_open else tr("hud.exit_locked"),Color.WHITE,14)
	if shrine_room_key != "" and not shrine_objects.is_empty():
		var centre := Vector2.ZERO
		for obj in shrine_objects:
			centre += obj["position"]
		Art.shrine_room(self,shrine_room_key,centre/float(shrine_objects.size()))
	for obj in shrine_objects:
		# AD-263: 'interact' while the mage is in range (the prompt object), 'hit' while a damage visual lands on the idol.
		var state := "interact" if shrine_prompt_at != Vector2.INF and obj["position"] == shrine_prompt_at else "idle"
		var age := 0
		for v in runner.visuals:
			if str(obj["id"]) == "idol" and v["kind"] == "hit" and int(v["until"]) > tick and v["position"].distance_to(obj["position"]) <= 40.0:
				state = "hit"
				age = tick-(int(v["until"])-Art.SHRINE_HIT_TICKS)
		Art.shrine_object(self,str(obj["art_key"]),obj["position"],tick,state,age)
	if shrine_prompt != "" and shrine_prompt_at != Vector2.INF:
		var width := ThemeDB.fallback_font.get_string_size(shrine_prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		var at := shrine_prompt_at+Vector2(-width*0.5,-58)
		draw_rect(Rect2(at+Vector2(-6,-14),Vector2(width+12,19)),Color("#0d1823",0.85))
		_label(at,shrine_prompt,Color("#fbe1a9"),13)
	var moving: bool = _last_actor_at != Vector2.INF and runner.actor.position.distance_to(_last_actor_at) > 0.5
	_last_actor_at = runner.actor.position
	var casting: bool = (runner.active.size()>0 or runner.is_channelling()) and tick%14<5
	var anim := mage_anim(hover,runner.actor.position,tick,moving,casting)
	Art.entity(self,"mage",runner.actor.position,tick,Vector2.ZERO,casting,false,false,Color.WHITE,anim)
	var debug_on: bool = show_debug and not OS.has_feature("release")
	var target_ids: Array = []
	for t in runner.targets.all():
		if t.id != runner.actor.id:
			target_ids.append(t.id)
	var debug_texts: Array = debug_label_strings(not debug_on,target_ids)
	if debug_on and not debug_texts.is_empty():
		_label(runner.actor.position+Vector2(-19,-46),str(debug_texts[0]),Color("#fbe1a9"),11)
	var debug_i := 1
	for t in runner.targets.all():
		if t.id == runner.actor.id:
			continue
		Art.entity(self,"dummy",t.position,tick,t.motion, false,false,not t.alive())
		if t.id == selected_id:
			draw_arc(t.position,t.radius+10,0,TAU,36,Color("#fbd287"),2)
		if t.alive() and not t.motion.is_zero_approx():
			draw_line(t.position,t.position+t.motion.normalized()*21,Color("#f9c579"),2)
		if debug_on and debug_i < debug_texts.size():
			_label(t.position+Vector2(-15,-41),str(debug_texts[debug_i]),Color("#ffecbb"),12)
		debug_i += 1
		draw_rect(Rect2(t.position+Vector2(-23,t.radius+7),Vector2(46,6)),Color("#13232a"))
		draw_rect(Rect2(t.position+Vector2(-22,t.radius+8),Vector2(44*maxf(0,t.health.current/t.health.maximum),4)),Color("#bf5448"))
		Art.status_icons(self,t,tick,t.position+Vector2(-15,t.radius+21))
	Art.draw_form_visuals(self,runner.visuals)
	for entry in runner.active:
		if entry["kind"] in ["beam","field"]:
			continue
		var effect = entry["effect"]
		var kind := "fire"
		match str(effect.root["essence"]["id"]):
			"essence.water": kind = "water"
			"essence.lightning": kind = "lightning"
		if entry["kind"] == "orb":
			kind = "orb"
		Art.effect(self,kind,effect.position,tick,Vector2(40,40) if kind=="orb" else Vector2(33,33))
	for v in runner.visuals:
		if v["kind"] in ["beam","field"]:
			continue # drawn by Art.draw_form_visuals
		var fade := clampf(float(int(v["until"])-tick)/20.0,0,1)
		if v["kind"] == "arc":
			draw_line(v["from"],v["to"],Color("#d4fdff",fade),3)
			Art.effect(self,"arc",(v["from"]+v["to"])/2.0,tick,Vector2(35,35),fade)
		else:
			# Reaction visuals carry no radius; fall back to a small impact.
			var d := clampf(float(v.get("radius",20.0))*2,32,105)
			Art.effect(self,"impact",v["position"],tick,Vector2(d,d),fade)
	if bool(layout.get("vignette",false)):
		Art.draw_ruins_vignette(self,size,0)

func _label(at: Vector2, content: String, color: Color, font_size: int) -> void:
	draw_string(ThemeDB.fallback_font,at,content,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
