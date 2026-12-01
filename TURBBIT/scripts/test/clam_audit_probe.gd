extends Node
## 2026-12-01（制作人）：河蚌（DIVE_GATE 画成巨蚌的组）两件事：
## 1) 巡航撞上去时，是不是“贴着画出来的壳”才判（提前撞 = 坏）。
## 2) 从壳底下往上升、顶到壳时，会不会横向瞬移。
const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race
var groups_by_key := {}


func _ready() -> void:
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
	for g in race.hazard_groups:
		groups_by_key[String(g.get("group", ""))] = g
	for key in ["gate1", "gate3", "gate2", "gate6"]:
		await _case_head_on(key)
	for key in ["gate1", "gate3"]:
		await _case_rise_under(key)
	print("CLAMDBG done")
	Input.action_release("down")
	Input.action_release("up")
	get_tree().quit(0)


func _reset_at(x: float) -> void:
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.hit_groups.clear()
	if race.get("hit_roles") != null:
		race.hit_roles.clear()
	race.destroyed_groups.clear()
	race._bounce_cd = 0.0
	race._bonk_lock_t = 0.0
	# 弹回动画会每帧把 turtle.x 写回旧位置——探针必须先清掉它，否则瞬移不生效。
	race._bonk_anim_active = false
	race._bonk_anim_t = 0.0
	race._bonk_key = ""
	race._hitstop_t = 0.0
	race.turtle_hit_fx_t = 0.0
	race.turtle.reset(Vector2(x, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.turtle.base_speed = 230.0
	race.turtle.speed = 230.0


func _drawn_clam(rect: Rect2) -> Rect2:
	var cc := rect.get_center() + Vector2(0.0, 2.0)
	return Rect2(cc.x - 110.0, cc.y - 76.0, 220.0, 152.0)


func _case_head_on(key: String) -> void:
	var g: Dictionary = groups_by_key.get(key, {})
	if g.is_empty():
		return
	var rect0: Rect2 = g["rects"][0]
	var start_acc: int = GameManager.accident_count
	_reset_at(rect0.position.x - 800.0)
	var info := ""
	var hit := false
	for i in 200:
		await get_tree().physics_frame
		var rect: Rect2 = race.hazard_rect_live(g, 0)
		var dr := _drawn_clam(rect)
		var head: Rect2 = race._turtle_head_rect()
		if race.hit_groups.has(key) or GameManager.accident_count > start_acc:
			hit = true
			var front: float = race.turtle.position.x + 48.0
			info = ("head=%s clam=%s drawn=%s head_in_drawn=%s "
				+ "front_to_drawn=%.1f overlap_down=%.1f") % [
				str(head), str(rect), str(dr), str(head.intersects(dr)),
				front - dr.position.x, head.end.y - dr.position.y]
			break
		if rect.position.x < race.turtle.position.x - 400.0:
			break
	print("CLAMDBG ", key, " ", "HIT " + info if hit else "NO-HIT")
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"


func _case_rise_under(key: String) -> void:
	var g: Dictionary = groups_by_key.get(key, {})
	if g.is_empty():
		return
	var rect0: Rect2 = g["rects"][0]
	_reset_at(rect0.position.x - 700.0)
	GameManager.accident_state = "NONE"
	Input.action_press("down")
	# 潜到壳下面，走到壳中心附近再松手往上。
	var dove := false
	var rising := false
	var max_dx := 0.0
	var max_dy := 0.0
	var prev: Vector2 = race.turtle.position
	var contact_info := "no-contact"
	var rise_frames := 0
	for i in 320:
		await get_tree().physics_frame
		var rect: Rect2 = race.hazard_rect_live(g, 0)
		var cx: float = rect.position.x + rect.size.x * 0.5
		var dx: float = absf(race.turtle.position.x - prev.x)
		var dy: float = absf(race.turtle.position.y - prev.y)
		if rising:
			max_dx = maxf(max_dx, dx)
			max_dy = maxf(max_dy, dy)
		prev = race.turtle.position
		if not dove and race.turtle.diving:
			dove = true
			pass
		if not rising and race.turtle.position.x > cx - 40.0 \
				and race.turtle.position.y > rect.end.y + 10.0:
			rising = true
			rise_frames = i
			Input.action_release("down")
			Input.action_press("up")
		if rising:
			var head: Rect2 = race._turtle_head_rect()
			var body: Rect2 = race.turtle.get_body_rect()
			if head.intersects(rect) or body.intersects(rect):
				contact_info = "contact body=%s head=%s pos=%s" % [
					str(body), str(head), str(race.turtle.position)]
			if race.turtle.position.x > rect.end.x + 120.0 or i - rise_frames > 150:
				break
		if not rising and race.turtle.position.x > rect0.end.x + 240.0:
			break
	Input.action_release("up")
	Input.action_release("down")
	print("CLAMDBG ", key, " RISE dove=", dove, " max_dx=%.1f max_dy=%.1f %s"
		% [max_dx, max_dy, contact_info])
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
