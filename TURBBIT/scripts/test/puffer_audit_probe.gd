extends Node
## 2026-12-01（制作人）：普通河豚逐个过一遍——一次只测一个，避免上一个案子的
## 事故/重生逻辑污染下一个。用法：-- --key rock2 [--jump]
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race
var key := ""
var early_jump := false
var jump_at := 200.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--key="):
			key = a.substr(6)
		if a == "--jump":
			early_jump = true
		if a.begins_with("--jump-at="):
			early_jump = true
			jump_at = float(a.substr(10))
	if key == "":
		key = "rock2"
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race._cameo_done = true
	race._wizard_beat_done = true
	race._rice_hint_done = true
	race.load_level(LevelDataScript.groups(), [])
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == key:
			g = gg
			break
	if g.is_empty():
		print("PUFFAUDIT ", key, " MISSING")
		get_tree().quit(0)
		return
	var gx: float = (g["rects"][0] as Rect2).position.x
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	race._puffer_bounce_cd = 0.0
	race._puffer_air_t = 0.0
	race.turtle.reset(Vector2(gx - 450.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var jumped := false
	var since_jump := 999
	var hit_frame := -1
	var info := ""
	for i in 300:
		await get_tree().physics_frame
		var rect: Rect2 = race.hazard_rect_live(g, 0)
		var cx: float = rect.position.x + rect.size.x * 0.5
		var lead: float = cx - race.turtle.position.x
		since_jump += 1
		if early_jump and not jumped and lead <= jump_at:
			jumped = true
			since_jump = 0
			race.rabbit.launch(race.turtle.get_mount_point(), race.turtle.speed,
				0.0, 1.0)
			race.mount.mark_airborne()
			print("EARLYJUMP ", key, " jump at lead=", int(lead))
		var pc: Dictionary = race._puffer_circle(rect)
		var drawn := _drawn_rect(rect, lead)
		var rr: Rect2 = race.rabbit.get_body_rect()
		var tr: Rect2 = race.turtle.get_body_rect().merge(race._turtle_head_rect())
		var hit_now: bool = race.hit_groups.has(key)
		var bounced: bool = race.rabbit.state == "JUMPING" \
			and race.rabbit.velocity.y <= -700.0 and lead < 360.0 \
			and since_jump > 6 and jumped
		if (hit_now or bounced) and hit_frame < 0:
			hit_frame = i
			var c: Vector2 = pc.get("center", Vector2.ZERO)
			var rad: float = float(pc.get("r", 0.0))
			info = ("lead=%.0f since_jump=%d drawn=%s circle_c=%s r=%.1f rr=%s tr=%s "
				+ "drawn_hits_rr=%s drawn_hits_tr=%s circ_hits_rr=%s "
				+ "circ_hits_tr=%s bounced=%s") % [
				lead, since_jump, str(drawn), str(c), rad, str(rr), str(tr),
				str(drawn.intersects(rr)), str(drawn.intersects(tr)),
				str(race._hit_circle_rect(c, rad, rr.grow(14.0))),
				str(race._hit_circle_rect(c, rad, tr.grow(12.0))),
				str(bounced)]
			break
		if lead < -260.0:
			break
	if hit_frame < 0:
		print("PUFFAUDIT ", key, " gx=", int(gx), " NO-HIT jumped=", jumped,
		" kind=", g.get("kind"), " identity=", g.get("identity"),
		" rects=", g.get("rects"))
	else:
		print("PUFFAUDIT ", key, " gx=", int(gx), " ", info)
	get_tree().quit(0)


func _drawn_rect(rect: Rect2, lead: float) -> Rect2:
	var pose: Dictionary = race._puffer_pose_for_lead(lead)
	var tex: Texture2D = pose.get("tex")
	if tex == null:
		return Rect2()
	var sc: Vector2 = pose.get("scale", Vector2.ONE)
	var h: float = rect.size.y * 1.62 * 360.0 / 220.0
	var w: float = h * float(tex.get_width()) / float(tex.get_height())
	var cx: float = rect.position.x + rect.size.x * 0.5
	var cam_x: float = race.camera.position.x if race.camera != null else cx
	var wave_y: float = race.WATER_DRAW_Y - race._wave_offset(cx, cam_x)
	var body_bottom: float = wave_y + 14.0
	var c := Vector2(cx, body_bottom
		- (race.PUFFER_BODY_BOTTOM_FRAC - 0.5) * h * sc.y)
	var full := Rect2(c - Vector2(w, h) * 0.5 * sc, Vector2(w, h) * sc)
	var used := Rect2(0, 0, 1, 1)
	var idx: int = race._art_puffer_frames.find(tex)
	if idx >= 0 and idx < race._puffer_used.size():
		used = race._puffer_used[idx]
	return Rect2(full.position + used.position * full.size, used.size * full.size)
