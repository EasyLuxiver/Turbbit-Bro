extends Node
## 主菜单专项交互探针（2026-11-21）。
## 只验证菜单布局/焦点/文字映射/设置与退出确认，不改玩法。

var _fail := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var menu = preload("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	for i in 3:
		await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	var opts: Array = menu._focusables
	_check(opts.size() == 3, "three options (got %d)" % opts.size())
	var texts: Array[String] = []
	for b in opts:
		texts.append(String(b.text).replace("▶  ", ""))
	_check(texts == [Locale.t("menu.recover_bro"), Locale.t("menu.tune_state"),
		Locale.t("menu.leave_it")], "labels/order %s" % str(texts))
	var focus = get_viewport().gui_get_focus_owner()
	_check(focus == opts[0], "default focus is first option")
	_check(String(opts[0].text).begins_with("▶"), "first option has indicator")

	await _key(KEY_DOWN)
	_check(get_viewport().gui_get_focus_owner() == opts[1], "keyboard down -> second")
	_check(String(opts[1].text).begins_with("▶"), "second option indicator")
	_check(not String(opts[0].text).begins_with("▶"), "first option indicator cleared")
	await _key(KEY_UP)
	_check(get_viewport().gui_get_focus_owner() == opts[0], "keyboard up -> first")

	var tune: Button = opts[1]
	var pos: Vector2 = tune.get_global_rect().get_center()
	await _mouse_move(pos)
	_check(tune.has_focus(), "mouse hover focuses second")
	await _mouse_click(pos)
	_check(bool(menu._settings_open), "mouse click opens settings")
	_check(menu._focusables.size() == 3, "settings has three focusables")
	var back: Button = menu._focusables[2]
	back.pressed.emit()
	await get_tree().process_frame
	_check(not bool(menu._settings_open), "settings back returns to menu")

	menu._open_quit_confirm()
	await get_tree().process_frame
	_check(bool(menu._quit_confirm_open), "quit confirm opens")
	_check(menu._focusables.size() == 2, "quit confirm has cancel+confirm")
	menu._focusables[0].pressed.emit()
	await get_tree().process_frame
	_check(not bool(menu._quit_confirm_open), "quit cancel returns to menu")

	print("MENU V2 PROBE failures=", _fail)
	get_tree().quit(0 if _fail == 0 else 1)


func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		_fail += 1


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	ev = InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame


func _mouse_move(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame


func _mouse_click(pos: Vector2) -> void:
	await _mouse_move(pos)
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	ev = InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
