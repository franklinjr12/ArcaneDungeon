extends RefCounted
## AD-083: central reduce-flash / reduce-shake policy. Presentation only; pure static helpers.
const VfxData = preload("res://ui/vfx/vfx_data.gd")
const FLASH_EVENTS := ["hit.spark", "reaction.arc", "boss.phase"]
const MAX_TINT_HZ := 3.0
## [PROPOSED FOR PROTOTYPE] peak shake amplitude in pixels and the hit_flash value it scales against.
const SHAKE_PX := 3.0
const HIT_FLASH_REF := 10.0
const REDUCED_HURT := Color(1.0, 0.72, 0.72)
const REDUCED_FX := Color(1, 1, 1, 0.45)

static func flashes_reduced(settings, session) -> bool:
	if settings != null and settings.reduce_flashes:
		return true
	return session != null and session.reduce_flashes

static func shake_enabled(settings) -> bool:
	return settings == null or settings.screen_shake

static func shake_offset(settings, hit_flash: int, tick: int) -> Vector2:
	if not shake_enabled(settings) or hit_flash <= 0:
		return Vector2.ZERO
	var amp := SHAKE_PX * minf(float(hit_flash), HIT_FLASH_REF) / HIT_FLASH_REF
	return Vector2(amp if tick % 2 == 0 else -amp, 0.0)

static func hurt_tint(reduced: bool, hit_flash: int) -> Color:
	if hit_flash <= 0 or not reduced:
		return Color.WHITE
	return REDUCED_HURT

static func overlay_alpha(reduced: bool, hit_flash: int) -> float:
	if reduced:
		return 0.0
	return 0.055 if hit_flash > 0 and hit_flash % 3 == 0 else 0.0

## AD-088: telegraphs are never suppressed/dimmed by reduce-flash; softness and swell come from world/data/presentation_v1.json.
static func fx_draw_params(reduced: bool, event: String, age: int) -> Dictionary:
	if not reduced or event.begins_with("telegraph.") or not FLASH_EVENTS.has(event):
		return {"age": age, "modulate": Color.WHITE}
	return {"age": 0, "modulate": REDUCED_FX}

## AD-149: VFX multipliers from world/data/vfx_v1.json `reduced`; empty when full effects are on.
static func vfx_params(reduced: bool) -> Dictionary:
	if not reduced:
		return {}
	return VfxData.reduced_cfg().duplicate(true)

## AD-149: actor hit-flash strength (0..1). Always 0 when reduce-flash is on; otherwise fades over `total` ticks.
static func hit_flash_strength(reduced: bool, ticks_left: int, total: int) -> float:
	var cfg: Dictionary = VfxData.hit_flash_cfg()
	if reduced:
		return float(cfg.get("reduced_strength", 0.0))
	if ticks_left <= 0 or total <= 0:
		return 0.0
	return float(cfg.get("strength", 0.0)) * clampf(float(ticks_left) / float(total), 0.0, 1.0)

## AD-149: reduce-shake (screen_shake off) also disables positional particle jitter / kick.
static func particle_jitter_enabled(settings) -> bool:
	return shake_enabled(settings)

## AD-273: reduce motion = screen shake off OR reduce flashes; both disable hit stop and shake.
static func motion_reduced(settings, session) -> bool:
	return not shake_enabled(settings) or flashes_reduced(settings,session)

## AD-273: hit feedback request {hit_stop_ms, shake_ms} for one player hit; `hf` is combat_tuning feel.hit_feedback. Presentation only.
static func hit_feedback(hf: Dictionary, damage: float, kill: bool, settings, session) -> Dictionary:
	if motion_reduced(settings,session) or hf.is_empty():
		return {"hit_stop_ms":0,"shake_ms":0}
	var stop := int(hf.get("hit_stop_ms_kill",0)) if kill else int(hf.get("hit_stop_ms_normal",0))
	var shake := 0
	if damage >= float(hf.get("big_hit_damage",INF)):
		shake = int(hf.get("shake_ms_big",0))
	if kill:
		shake = maxi(shake,int(hf.get("shake_ms_kill",0)))
	return {"hit_stop_ms":stop,"shake_ms":shake}

## AD-273: true when another enemy flash may start at `tick`; at most flash_max_per_sec starts in the last 60 ticks.
static func flash_allowed(hf: Dictionary, start_ticks: Array, tick: int) -> bool:
	var recent := 0
	for t in start_ticks:
		if tick-int(t) < 60:
			recent += 1
	return recent < int(hf.get("flash_max_per_sec",3))

## AD-273: enemy flash length in ticks from flash_ms (60 ticks/s), never above the vfx hit_flash ticks.
static func flash_ticks(hf: Dictionary, vfx_ticks: int) -> int:
	return mini(vfx_ticks,maxi(1,ceili(float(hf.get("flash_ms",100))*60.0/1000.0)))

## AD-273: shake offset while `ticks_left` > 0; alternating-axis jitter with data amplitude.
static func hit_shake_offset(hf: Dictionary, settings, session, ticks_left: int, tick: int) -> Vector2:
	if ticks_left <= 0 or motion_reduced(settings,session):
		return Vector2.ZERO
	var amp := float(hf.get("shake_px",SHAKE_PX))
	return Vector2(amp if tick % 2 == 0 else -amp,0.0)
