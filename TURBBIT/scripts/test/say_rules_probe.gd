extends Node
## 2026-12-01（制作人）：底部台词规则取证——
## 1) 台词不满 1 s 时新台词排队，不顶掉；2) 短句至少停 2.8 s；3) 同句 6 s 去重。
const RACE := preload("res://scenes/race.tscn")
var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	var hud = race.hud
	GameManager.bro_say.emit("rabbit", "AAA")
	await get_tree().create_timer(0.4).timeout
	GameManager.bro_say.emit("turtle", "BBB")
	print("SAYDBG t=0.4 text=", hud.bro_say_label.text,
		" t_left=", snappedf(hud.bro_say_t, 0.1), " pending=", hud._say_pending)
	await get_tree().create_timer(2.0).timeout
	print("SAYDBG t=2.4 text=", hud.bro_say_label.text,
		" t_left=", snappedf(hud.bro_say_t, 0.1), " pending=", hud._say_pending)
	await get_tree().create_timer(0.6).timeout
	print("SAYDBG t=3.0 text=", hud.bro_say_label.text,
		" t_left=", snappedf(hud.bro_say_t, 0.1), " pending=", hud._say_pending)
	await get_tree().create_timer(2.6).timeout
	print("SAYDBG t=5.6 text=", hud.bro_say_label.text,
		" t_left=", snappedf(hud.bro_say_t, 0.1), " pending=", hud._say_pending)
	# 同句 6 s 去重：BBB 刚过去不到 6 s，再发一次不应该重新弹。
	GameManager.bro_say.emit("turtle", "BBB")
	await get_tree().create_timer(0.2).timeout
	print("SAYDBG dedupe text=", hud.bro_say_label.text,
		" t_left=", snappedf(hud.bro_say_t, 0.1), " pending='", hud._say_pending, "'")
	get_tree().quit(0)
