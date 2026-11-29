extends Node
## 起跳音取证：兔子起跳、乌龟跃起都必须响 turtle_leap（制作人口中的“嘿”）。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/jump_sfx_probe.tscn

const RACE := preload("res://scenes/race.tscn")

var race
var _sfx: Array = []


func _ready() -> void:
	await get_tree().process_frame
	AudioManager.sound_played.connect(func(id: String) -> void: _sfx.append(id))
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	race.turtle.reset(Vector2(3000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	await _frames(30)

	# 1) 兔子从壳上起跳。
	_sfx.clear()
	GameManager.set_control("rabbit")
	await _frames(2)
	Input.action_press("up")
	await _frames(4)
	Input.action_release("up")
	await _frames(6)
	print("JUMPSFX rabbit hey=", _count("turtle_leap"),
		" qbounce=", _count("rabbit_jump_01"),
		" rabbit_state=", race.rabbit.state)
	if _count("turtle_leap") < 1 or _count("rabbit_jump_01") < 1:
		print("JUMPSFX FAIL rabbit jump missing a layer")

	# 2) 乌龟跃起：先等兔子落回壳上，再切到乌龟按 ↑。
	for i in 240:
		await get_tree().physics_frame
		if race.mount.state == "RIDING" and race.rabbit.state != "JUMPING":
			break
	GameManager.set_control("turtle")
	await _frames(4)
	_sfx.clear()
	Input.action_press("up")
	await _frames(6)
	Input.action_release("up")
	await _frames(10)
	print("JUMPSFX turtle hey=", _count("turtle_leap"),
		" qbounce=", _count("rabbit_jump_01"),
		" leap_active=", race.turtle.leap_active,
		" turtle_state=", race.turtle.state)
	if _count("turtle_leap") < 1 or _count("rabbit_jump_01") < 1:
		print("JUMPSFX FAIL turtle leap missing a layer")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _count(id: String) -> int:
	var n := 0
	for s in _sfx:
		if s == id:
			n += 1
	return n
