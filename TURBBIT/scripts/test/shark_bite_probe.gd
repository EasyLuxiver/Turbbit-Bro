extends Node
## 鲨群“咬两下”取证：一次攻击只允许响一次 shark_hit。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/shark_bite_probe.tscn

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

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
	race._init_shark_pack()
	race.turtle.reset(Vector2(5000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()

	# 1) 出手那一下：只响一次。
	_sfx.clear()
	var leader: Dictionary = race._pack_actor("leader")
	leader["target"] = "turtle"
	race._begin_pack_attack(leader)
	await get_tree().physics_frame
	var n_begin := _count("shark_hit")
	print("BITEPROBE begin shark_hit=", n_begin)
	if n_begin != 1:
		print("BITEPROBE FAIL begin expected 1")

	# 2) 咬合命中（乌龟）：不再补音。
	_sfx.clear()
	race._turtle_contact("pack_leader", "SHARK", true)
	await get_tree().physics_frame
	var n_turtle := _count("shark_hit")
	print("BITEPROBE contact turtle shark_hit=", n_turtle)
	if n_turtle != 0:
		print("BITEPROBE FAIL turtle contact repeated bite sound")

	# 3) 胖鲨咬兔子：命中本身也不再补音。
	GameManager.accident_state = "NONE"
	race.rabbit.state = "RIDING"
	race.rabbit.position = race.turtle.get_mount_point()
	var fat: Dictionary = race._pack_actor("fat")
	fat["phase"] = "HOLD"
	fat["t"] = 0.0
	fat["target"] = "rabbit"
	fat["bite_checked"] = false
	fat["hit_logged"] = false
	fat["skipped_reason"] = ""
	fat["tx"] = race.rabbit.position.x
	fat["rect"] = Rect2(race.rabbit.position.x - 60.0, 220.0, 120.0, 140.0)
	race._shark_attacks.clear()
	race._shark_attacks.append(fat)
	_sfx.clear()
	race._check_shark_attacks(0.0)
	await get_tree().physics_frame
	var n_fat := _count("shark_hit")
	var bitten: bool = String(race.rabbit.state) == "FALLING_WATER"
	print("BITEPROBE fat shark_hit=", n_fat, " rabbit_state=", race.rabbit.state,
		" bite_checked=", fat.get("bite_checked", false))
	if n_fat != 0:
		print("BITEPROBE FAIL fat contact repeated bite sound")
	if not bitten:
		print("BITEPROBE FAIL fat shark did not bite the rabbit")
	if race.rabbit.state == "FALLING_WATER":
		race.rabbit.state = "RIDING"
	get_tree().quit(0)


func _count(id: String) -> int:
	var n := 0
	for s in _sfx:
		if s == id:
			n += 1
	return n
