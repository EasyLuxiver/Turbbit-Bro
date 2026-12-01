extends Node
## 2026-12-01：给制作人开一个"直接从比赛开始"的窗口（走正常 start_race 流程）。
func _ready() -> void:
	await get_tree().process_frame
	GameManager.start_race()
