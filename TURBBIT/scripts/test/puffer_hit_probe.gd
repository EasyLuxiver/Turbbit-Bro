extends Node
## 河豚 / 河豚群「画 vs 判」数值对账。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/puffer_hit_probe.tscn

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	race.turtle.reset(Vector2(5000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	await get_tree().physics_frame
	_check_gang()
	_check_puffer()
	get_tree().quit(0)


## 河豚群：把三只画出来的不透明范围合成一个框，和 hazard_rect_live 比。
func _check_gang() -> void:
	var key := ""
	for g in race.hazard_groups:
		if String(g.get("kind", "")) == "PUFFER_GANG":
			key = String(g.get("group", ""))
			break
	if key == "":
		print("PUFFERPROBE gang missing")
		return
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("group", "")) == key:
			g = gg
	# 让出场动画播完、不下沉，再对账。
	race._gang_pop[String(key)] = Time.get_ticks_msec() * 0.001 - 5.0
	race._gang_sink.erase(String(key))
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	# 复刻 _draw_puffer_gang 的原点：判定框中心回退并集偏心量。
	var art: Rect2 = race._gang_art_rect
	var cx := rect.position.x + rect.size.x * 0.5 - art.get_center().x
	var base_y := rect.position.y + rect.size.y * 0.5 - art.get_center().y
	var used := Rect2(0, 0, 1, 1)
	if not race._puffer_used.is_empty():
		used = race._puffer_used[race._puffer_used.size() - 1]
	var slots := [Vector2(-25.0, -42.0), Vector2(-25.0, 42.0), Vector2(25.0, 0.0)]
	var union := Rect2()
	var first := true
	for i in slots.size():
		var s := 104.0 if i < 2 else 96.0
		var hh := s * 0.75
		var p: Vector2 = Vector2(cx, base_y) + (slots[i] as Vector2)
		var full := Rect2(p.x - s * 0.5, p.y - hh * 0.5, s, hh)
		var opaque := Rect2(full.position + used.position * full.size,
			used.size * full.size)
		union = opaque if first else union.merge(opaque)
		first = false
	print("PUFFERPROBE gang used=", used, " drawn=", union, " hit=", rect)
	var de := union.grow(3.0)
	if not de.encloses(rect):
		print("PUFFERPROBE gang HIT LARGER THAN ART by ",
			rect.size - union.size)
	if rect.size.x > union.size.x + 6.0 or rect.size.y > union.size.y + 6.0:
		print("PUFFERPROBE FAIL gang hitbox wider/taller than drawn art")


## 普通河豚：当前帧不透明范围应与判定框一致（误差 ≤ 3 px）。
func _check_puffer() -> void:
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("kind", "")) == "SURFACE_ROCK" \
				and String(gg.get("identity", "")) == "sea_rock":
			g = gg
			break
	if g.is_empty():
		print("PUFFERPROBE puffer missing")
		return
	var rect: Rect2 = race.hazard_rect_live(g, 0)
	var cx := rect.position.x + rect.size.x * 0.5
	for lead in [600.0, 500.0, 320.0, 160.0]:
		race.turtle.position.x = cx - lead + 300.0
		race.camera.position.x = cx + 300.0
		var hit: Rect2 = race._puffer_hit_rect(rect)
		var pose: Dictionary = race._puffer_pose_for_lead(cx - (race.camera.position.x - 300.0))
		var tex: Texture2D = pose.get("tex")
		var sc: Vector2 = pose.get("scale", Vector2.ONE)
		var h := rect.size.y * 1.62 * 360.0 / 220.0
		var w := h * float(tex.get_width()) / float(tex.get_height())
		var c := Vector2(cx, 0.0)
		var idx: int = race._art_puffer_frames.find(tex)
		var used: Rect2 = race._puffer_used[idx] if idx >= 0 else Rect2(0, 0, 1, 1)
		var drawn_size := Vector2(w, h) * sc * used.size
		var dw: float = absf(hit.size.x - drawn_size.x)
		var dh: float = absf(hit.size.y - drawn_size.y)
		print("PUFFERPROBE lead=", lead, " frame=", idx,
			" drawn_w=", snappedf(drawn_size.x, 0.1), " hit_w=", snappedf(hit.size.x, 0.1),
			" drawn_h=", snappedf(drawn_size.y, 0.1), " hit_h=", snappedf(hit.size.y, 0.1))
		if dw > 3.0 or dh > 3.0:
			print("PUFFERPROBE FAIL puffer hit != drawn at lead ", lead)
