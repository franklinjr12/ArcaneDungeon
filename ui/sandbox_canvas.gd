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
## AD-282: bound interact key text shown on the interact plate above the Sigil Desk plate.
var interact_key := "F"
## AD-276: debug labels are off by default and never drawn in release builds.
var show_debug := false
var shop_open := false
var factor_frame := 0 ## AD-287 probe: last drawn factor frame index
var _last_actor_at := Vector2.INF
## AD-277: workshop environment layout (data), cached.
const WORKSHOP_LAYOUT_PATH := "res://world/data/workshop_layout.json"
static var _workshop_layout: Dictionary = {}

## AD-284: the practice targets use the engine-map key "dummy", which resolves to ad_npc_practice_idol.
static func practice_target_kind() -> String:
	return "dummy"

static func factor_tag(open: bool) -> String:
	return "talk" if open else "idle"

## AD-287: the frame index within the factor tag that _draw shows at `tick` (same index export_prop_tag picks).
static func factor_draw_index(open: bool, tick: int) -> int:
	return Art.export_prop_tag_index("ad_npc_guild_factor", factor_tag(open), tick)

static func workshop_layout() -> Dictionary:
	if _workshop_layout.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(WORKSHOP_LAYOUT_PATH))
		if parsed is Dictionary:
			_workshop_layout = parsed
	return _workshop_layout

## Resolves the merchant, exit, Sigil Desk, practice mat, factor and dressing props to
## [{id, art, at, rect, decor, layer, glow}] in view pixels (the desk also carries its interact `zone`).
## Decor items never block: they are drawn only (no collision), so tests only require them inside the view.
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
	for key in ["sigil_desk", "practice_mat", "factor"]:
		var d: Dictionary = layout.get(key, {})
		if not d.is_empty():
			entries.append(_layout_entry(key, d, view))
	for p in layout.get("props", []):
		entries.append(_layout_entry(str(p.get("id", "")), p, view))
	# AD-290: the desk rug sits on the floor above the practice mat (rug foot at the mat's top edge), clamped below the back wall rows.
	var mat_top := INF
	for e in entries:
		if e["id"] == "practice_mat":
			mat_top = (e["at"] as Vector2).y
	for e in entries:
		if e["id"] == "rug_desk" and mat_top != INF and Art.export_manifest().has(e["art"]):
			var rh: float = float(Art.export_manifest()[e["art"]]["pivot"][1]) * 2.0
			e["at"] = Vector2((e["at"] as Vector2).x, maxf(mat_top, 96.0 + rh + 2.0))
	for e in entries:
		if not Art.export_manifest().has(e["art"]):
			continue
		for k in ["decor", "glow"]:
			if not e.has(k):
				e[k] = false
		if not e.has("layer"):
			e["layer"] = ""
		if e["id"] == "practice_mat":
			e["rect"] = Rect2(e["at"], Vector2(float(e.get("tiles", 4)) * 96.0, 64.0))
		else:
			e["rect"] = Art.export_prop_rect(e["art"], e["at"])
		if e["id"] == "sigil_desk":
			e["zone"] = desk_zone(e["at"])
		out.append(e)
	return out

static func _layout_entry(id: String, d: Dictionary, view: Vector2) -> Dictionary:
	var y: float = float(d["py"]) if d.has("py") else float(d.get("y", 0)) * view.y
	return {"id": id, "art": str(d.get("art", "")), "at": Vector2(float(d.get("x", 0)) * view.x, y),
		"decor": bool(d.get("decor", false)), "layer": str(d.get("layer", "")), "glow": bool(d.get("glow", false)),
		"tiles": int(d.get("tiles", 4)), "flip": bool(d.get("flip", false))}

## AD-290: the floor tile asset: the calm variant (AD-288) when the layout selects it, else floor_asset.
static func floor_stem(layout: Dictionary) -> String:
	var v := str(layout.get("floor_variant_asset", ""))
	if str(layout.get("floor_variant", "")) == "calm" and v != "" and Art.export_manifest().has(v):
		return v
	return str(layout.get("floor_asset", ""))

const SHADOW_1T := "ad_fx_contact_shadow_1t"
const SHADOW_2T := "ad_fx_contact_shadow_2t"
const SHADOW_3T := "ad_fx_contact_shadow_3t"

## AD-290: contact shadows [{id, kind, art, at, rect}] under the idols (feet = position + FEET_DY), furniture, crates, stall and NPCs.
static func contact_shadows(layout: Dictionary, view: Vector2, idol_positions: Array) -> Array:
	var out: Array = []
	var by_kind := {"sigil_desk": ["furniture", SHADOW_3T], "merchant": ["stall", SHADOW_3T], "factor": ["npc", SHADOW_1T],
		"lamp_a": ["furniture", SHADOW_1T], "lamp_b": ["furniture", SHADOW_1T], "crate_a": ["crate", SHADOW_2T], "crate_b": ["crate", SHADOW_2T]}
	for it in resolve_layout(layout, view):
		var id := str(it["id"])
		if by_kind.has(id) and Art.export_manifest().has(str(by_kind[id][1])):
			out.append(_shadow(id, str(by_kind[id][0]), str(by_kind[id][1]), it["at"]))
	for i in idol_positions.size():
		out.append(_shadow("idol_%d" % (i + 1), "idol", SHADOW_1T, (idol_positions[i] as Vector2) + Vector2(0, FEET_DY)))
	return out

static func _shadow(id: String, kind: String, art: String, at: Vector2) -> Dictionary:
	return {"id": id, "kind": kind, "art": art, "at": at, "rect": Art.export_prop_rect(art, at)}

## AD-290: name plate rects [{id, text, rect}] for the layout's plates, nudged deterministically (nearest offset on an 8 px grid,
## up first, then left, then right) until clear of lamps, props, NPC/stall bodies, the door, idol heads and earlier plates.
static func plate_rects(layout: Dictionary, view: Vector2, door_open: bool, idols: Array = []) -> Array:
	var items := resolve_layout(layout, view)
	var by_id := {}
	var obstacles: Array = []
	for it in items:
		by_id[str(it["id"])] = it
		if str(it["layer"]) != "floor":
			obstacles.append((it["rect"] as Rect2))
	for p in idols:
		obstacles.append(Rect2((p as Vector2) + Vector2(-16, -48), Vector2(32, 36)))
	var out: Array = []
	for np in layout.get("name_plates", []):
		var id := str(np.get("for", ""))
		if not by_id.has(id):
			continue
		var key := str(np.get("text_key", ""))
		if id == "exit" and not door_open and np.has("text_key_locked"):
			key = str(np["text_key_locked"])
		var text := TranslationServer.translate(key)
		var size := Vector2(float(Art.bitmap_text_width(text) + 10), 15.0) * 2.0
		var top := 46.0 if id == "factor" else 60.0
		var anchor: Vector2 = (by_id[id]["at"] as Vector2) + Vector2(0, -top)
		var lo := 36.0 + size.x * 0.5
		var best := Rect2()
		var found := false
		for step in range(0, 40):
			for off in _plate_offsets(step):
				var cx := clampf(anchor.x + off.x, lo, maxf(lo, view.x - lo))
				var r := Rect2(Vector2(cx - size.x * 0.5, anchor.y + off.y - 4.0 - size.y).round(), size)
				if r.position.y < 34.0 or r.end.y > view.y - 34.0:
					continue
				var clear := true
				for o in obstacles:
					if r.intersects(o):
						clear = false
						break
				if clear:
					best = r
					found = true
					break
			if found:
				break
		if not found:
			best = Rect2(Vector2(clampf(anchor.x, lo, maxf(lo, view.x - lo)) - size.x * 0.5, anchor.y - 4.0 - size.y).round(), size)
		out.append({"id": id, "text": text, "rect": best})
		obstacles.append(best)
	return out

## Grid offsets at L1 distance `step`*8, up (negative y) before down, left before right.
static func _plate_offsets(step: int) -> Array:
	var out: Array = []
	for ay in range(-step, 1):
		var ax := step - absi(ay)
		out.append(Vector2(-ax * 8.0, ay * 8.0))
		if ax != 0:
			out.append(Vector2(ax * 8.0, ay * 8.0))
	return out

## The Sigil Desk interact_zone slice (pivot-relative, 2x) at foot point `at`.
static func desk_zone(at: Vector2) -> Rect2:
	var e: Dictionary = Art.export_manifest().get("ad_prp_sigil_desk", {})
	var z: Dictionary = e.get("slices", {}).get("interact_zone", {})
	if z.is_empty():
		return Rect2()
	var pv := Vector2(float(e["pivot"][0]), float(e["pivot"][1]))
	return Rect2(at + (Vector2(float(z["x"]), float(z["y"])) - pv) * 2.0, Vector2(float(z["w"]), float(z["h"])) * 2.0)

## AD-282: true while `actor` stands inside the Sigil Desk interact zone (desk plate + 'interact' tag).
static func desk_in_range(actor: Vector2, view: Vector2) -> bool:
	for it in resolve_layout(workshop_layout(), view):
		if str(it["id"]) == "sigil_desk":
			return (it.get("zone", Rect2()) as Rect2).has_point(actor)
	return false

## AD-276: mage animation for the workshop, mirrors combat's idle/walk/cast selection.
static func mage_anim(aim: Vector2, actor_pos: Vector2, tick: int, moving: bool, casting: bool) -> Dictionary:
	var facing := Art.mage_facing(aim-actor_pos)
	var dir: String = facing["dir"]
	var face: bool = facing["face_left"]
	if casting:
		var tag := "cast_"+dir
		return {"tag":tag,"elapsed":tick%maxi(1,Art.actor_tag_ticks("mage",tag)),"face_left":face}
	return {"tag":("walk_" if moving else "idle_")+dir,"elapsed":tick,"loop":true,"face_left":face}

static func mage_caption() -> String:
	return TranslationServer.translate("combat." + "mage_label")

static func debug_label_strings(release: bool, runner_target_ids: Array) -> Array:
	if release:
		return []
	var out: Array = [mage_caption()]
	for id in runner_target_ids:
		out.append("#%d" % int(id))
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
	Art.workshop_floor(self,size,floor_stem(layout))
	Art.workshop_wall(self,size,str(layout.get("wall_asset","")))
	Art.workshop_border(self,size,str(layout.get("border_asset","ad_til_workshop_border")))
	var ready: bool = runner != null and runner.initialized
	var tick: int = runner.clock.tick if ready else 0
	var items := resolve_layout(layout,size)
	var desk_at := Vector2.INF
	var at_desk: bool = ready and desk_in_range(runner.actor.position,size)
	# Floor decals first (rugs, practice mat, rune circle), then upright props by foot y.
	for it in items:
		if str(it["layer"]) == "floor" and str(it["id"]) != "practice_mat":
			Art.export_prop(self,str(it["art"]),it["at"],tick)
		if str(it["id"]) == "sigil_desk":
			desk_at = it["at"]
	if desk_at != Vector2.INF and bool(layout.get("sigil_desk",{}).get("rune_circle",false)):
		_rune_circle(desk_at+Vector2(0,8))
	# AD-290: contact shadows under furniture, crates, stall and NPCs sit on the decals, under the upright props.
	_draw_shadows(contact_shadows(layout,size,[]),"",tick)
	var upright: Array = []
	for it in items:
		if str(it["layer"]) != "floor" and str(it["id"]) not in ["exit","sigil_desk"]:
			upright.append(it)
	upright.append({"id":"sigil_desk","art":"ad_prp_sigil_desk","at":desk_at,"glow":true,"layer":""})
	upright.sort_custom(func(l,r): return l["at"].y < r["at"].y)
	for it in upright:
		if str(it["id"]) == "sigil_desk":
			if desk_at != Vector2.INF:
				Art.export_prop_tag(self,"ad_prp_sigil_desk","interact" if at_desk else "idle",desk_at,tick,true)
		else:
			if str(it["id"]) == "factor":
				factor_frame = factor_draw_index(shop_open, tick)
			var flip: bool = bool(it.get("flip",false))
			if flip: # AD-290: mirrored crate cluster (pivot x is the art centre, so mirroring about the foot point is exact)
				draw_set_transform(Vector2(it["at"].x,0),0,Vector2(-1,1))
			Art.export_prop_tag(self,str(it["art"]),factor_tag(shop_open) if str(it["id"]) == "factor" else "",Vector2(0,it["at"].y) if flip else it["at"],tick,bool(it["glow"]))
			if flip:
				draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if door_at != Vector2.INF:
		Art.export_prop(self,str(layout.get("exit",{}).get("art","")),door_at,tick)
	if not ready:
		return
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
		Art.name_plate(self,shrine_prompt_at+Vector2(0,-52),shrine_prompt,"active",size.x)
	var dummies: Array = []
	for t in runner.targets.all():
		if t.id != runner.actor.id:
			dummies.append(t)
	dummies.sort_custom(func(l,r): return l.id < r.id)
	_practice_mats(dummies,layout)
	var idol_ps: Array = []
	for t in dummies:
		idol_ps.append(t.position)
	_draw_shadows(contact_shadows(layout,size,idol_ps),"idol",tick)
	var moving: bool = _last_actor_at != Vector2.INF and runner.actor.position.distance_to(_last_actor_at) > 0.5
	_last_actor_at = runner.actor.position
	var casting: bool = (runner.active.size()>0 or runner.is_channelling()) and tick%14<5
	var anim := mage_anim(hover,runner.actor.position,tick,moving,casting)
	Art.entity(self,"mage",runner.actor.position,tick,Vector2.ZERO,casting,false,false,Color.WHITE,anim)
	for i in dummies.size():
		var t = dummies[i]
		var struck := false
		for v in runner.visuals:
			if v["kind"] == "hit" and int(v["until"]) > tick and v["position"].distance_to(t.position) <= t.radius+16.0:
				struck = true
		var idol_tag := "break" if not t.alive() else ("hit" if struck else "idle")
		Art.draw_actor(self,"ad_npc_practice_idol",t.position,{"tag": idol_tag, "elapsed": tick*1000/60, "loop": idol_tag != "break"})
		if t.id == selected_id:
			draw_arc(t.position,t.radius+10,0,TAU,36,Color("#fbd287"),2)
		var lit: bool = t.id == selected_id or struck
		var post_at: Vector2 = t.position+Vector2(0,POST_FOOT_DY)
		Art.target_post(self,post_at,i+1,lit,false)
		Art.draw_digit(self,mini(i+1,7),Art.target_post_glyph_origin(post_at),lit)
		Art.hp_bar(self,t.position+Vector2(0,-HP_BAR_DY),maxf(0.0,t.health.current/t.health.maximum))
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
	var heads: Array = []
	for t in dummies:
		heads.append(t.position)
	_name_plates(layout,at_desk,heads)
	if bool(layout.get("vignette",false)):
		Art.draw_ruins_vignette(self,size,0)

## AD-290: draws the contact shadows of `kind` ("" = every kind except idols; idols are drawn after the mats).
func _draw_shadows(shadows: Array, kind: String, tick: int) -> void:
	for s in shadows:
		if (kind == "" and str(s["kind"]) != "idol") or (kind != "" and str(s["kind"]) == kind):
			Art.export_prop(self,str(s["art"]),s["at"],tick)

## Dummy feet are ~10 px below the target position; the number post stands 12 art px below the feet.
const FEET_DY := 10.0
const POST_FOOT_DY := FEET_DY+24.0
const HP_BAR_DY := 56.0

## AD-282: rune circle (shipped ad_til_guild_workshop rune_circle 2x2 group) centred at `centre`.
func _rune_circle(centre: Vector2) -> void:
	var stem: String = str(workshop_layout().get("floor_asset",""))
	for i in 4:
		Art.export_tag_frame(self,stem,"rune_circle",i,Rect2(centre+Vector2(float(i%2)*32.0-32.0,float(i/2)*32.0-32.0),Vector2(32,32)))

## AD-282: one mat per row of stationary dummies, ring decal under each idol's feet.
func _practice_mats(dummies: Array, layout: Dictionary) -> void:
	var mat: Dictionary = layout.get("practice_mat",{})
	if mat.is_empty() or not Art.export_manifest().has(str(mat.get("art",""))):
		return
	var rows := {}
	for t in dummies:
		if t.motion.is_zero_approx():
			var key := int(round(t.position.y))
			if not rows.has(key):
				rows[key] = []
			rows[key].append(t.position.x)
	for key in rows:
		var xs: Array = rows[key]
		xs.sort()
		Art.practice_mat(self,Vector2(float(xs[0])-26.0,float(key)+FEET_DY-24.0),xs)

## AD-282/AD-290: in-world name plates from the layout (Sigil Desk, Exit, factor), placed by plate_rects so none overlaps a head, lantern or plate.
func _name_plates(layout: Dictionary, at_desk: bool, idol_positions: Array) -> void:
	for pl in plate_rects(layout,size,door_open,idol_positions):
		var id := str(pl["id"])
		if id == "exit" and door_at == Vector2.INF:
			continue
		var rect: Rect2 = pl["rect"]
		var frame := "active" if id == "sigil_desk" and at_desk else "hanging"
		Art.name_plate(self,Vector2(rect.get_center().x,rect.end.y+4.0),str(pl["text"]),frame,size.x)
		if frame == "active":
			Art.interact_key_plate(self,Vector2(rect.get_center().x,rect.position.y-2.0),interact_key)
