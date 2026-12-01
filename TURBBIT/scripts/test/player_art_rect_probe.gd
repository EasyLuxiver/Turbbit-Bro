extends Node
## 玩家“画出来的身体”取证：量壳和兔子的实际不透明包围盒（世界坐标）。
const RACE := preload("res://scenes/race.tscn")
var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	race.turtle.reset(Vector2(3000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 20:
		await get_tree().process_frame
	var rig = race.cutout_rig
	print("turtle pos=", race.turtle.position, " body=", race.turtle.get_body_rect())
	var union_t := Rect2()
	var first_t := true
	var union_r := Rect2()
	var first_r := true
	for id in rig.sprites.keys():
		var spr = rig.sprites[id]
		if spr == null or spr.texture == null:
			continue
		var img: Image = spr.texture.get_image()
		if img == null or img.is_empty():
			continue
		var u := img.get_used_rect()
		var tr: Rect2 = spr.get_rect()
		var f := Rect2(tr.position + Vector2(u.position) / Vector2(img.get_size()) * tr.size,
			Vector2(u.size) / Vector2(img.get_size()) * tr.size)
		var gt: Transform2D = spr.global_transform
		var c0: Vector2 = gt * f.position
		var c1: Vector2 = gt * f.end
		var wr := Rect2(c0, c1 - c0)
		if String(id).begins_with("t_"):
			union_t = wr if first_t else union_t.merge(wr)
			first_t = false
		elif String(id).begins_with("r_"):
			union_r = wr if first_r else union_r.merge(wr)
			first_r = false
	print("TURTLE_ART union=", union_t)
	print("RABBIT_ART union=", union_r)
	print("BODY_UNION t=", rig.body_union("t_"), " r=", rig.body_union("r_"))
	for id in ["t_shell", "t_head"]:
		var s = rig.sprites.get(id)
		if s == null:
			continue
		var r: Rect2 = s.get_rect()
		var gt: Transform2D = s.global_transform
		var c0: Vector2 = gt * r.position
		var c1: Vector2 = gt * r.end
		print(id, " canvas_rect_world=", Rect2(c0, c1 - c0))
	print("rabbit pos=", race.rabbit.position, " body=", race.rabbit.get_body_rect())
	for id in ["r_torso", "r_head", "r_ear_l", "r_ear_r", "r_short"]:
		var s = rig.sprites.get(id)
		if s == null:
			continue
		var r: Rect2 = s.get_rect()
		var gt: Transform2D = s.global_transform
		var c0: Vector2 = gt * r.position
		var c1: Vector2 = gt * r.end
		print(id, " canvas_rect_world=", Rect2(c0, c1 - c0))
	get_tree().quit(0)
