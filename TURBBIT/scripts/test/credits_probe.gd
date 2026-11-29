extends Node
## 谢幕滚动探针：打开制作人员名单，确认整列建出来、能滚到底。

func _ready() -> void:
	await get_tree().process_frame
	var menu = load("res://scenes/menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	menu._on_credits()
	await get_tree().process_frame
	await get_tree().process_frame
	var col = menu._credits_col
	if col == null:
		print("CREDITS PROBE: FAIL (no column)")
		get_tree().quit(1)
		return
	var col_h: float = col.size.y
	var y0: float = col.position.y
	menu._tick_credits_roll(13.0)
	var y_mid: float = col.position.y
	menu._tick_credits_roll(13.0)
	var y_end: float = col.position.y
	print("CREDITSDBG h=%.0f y0=%.0f mid=%.0f end=%.0f view=%.0f" % [
		col_h, y0, y_mid, y_end, menu._credits_view.size.y])
	var ok: bool = col_h > 400.0 and y0 > 0.0 and y_mid < y0 and y_end < y_mid
	print("CREDITS PROBE: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
