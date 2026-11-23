extends Node
var is_runner := false

func _ready() -> void:
	if not is_runner:
		var r := Node.new(); r.set_script(get_script()); r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r); return
	await get_tree().process_frame
	var rig = preload("res://scenes/cutout_rig.tscn").instantiate()
	rig.race = null; rig.show_turtle = true; rig.show_rabbit = true
	add_child(rig)
	for i in 3: await get_tree().process_frame
	rig.set_process(false)
	for who in ["rabbit","turtle"]:
		var mn := Vector2(1e9,1e9); var mx := Vector2(-1e9,-1e9)
		for id in rig.sprites:
			if (String(id).begins_with("t_") and who != "turtle") \
					or (String(id).begins_with("r_") and who != "rabbit"):
				continue
			var spr = rig.sprites[id]
			var rr: Rect2 = spr.get_rect()
			var xf: Transform2D = spr.get_global_transform()
			for q in [rr.position, Vector2(rr.end.x, rr.position.y), rr.end,
					Vector2(rr.position.x, rr.end.y)]:
				var p: Vector2 = xf * q - rig.global_position
				mn.x = minf(mn.x, p.x); mn.y = minf(mn.y, p.y)
				mx.x = maxf(mx.x, p.x); mx.y = maxf(mx.y, p.y)
		print("CHAR SIZE %s bounds=(%.1f,%.1f)-(%.1f,%.1f) size=%.1fx%.1f" % [
			who,mn.x,mn.y,mx.x,mx.y,mx.x-mn.x,mx.y-mn.y])
	get_tree().quit(0)
