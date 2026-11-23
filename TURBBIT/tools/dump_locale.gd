extends Node
## 一次性取证：把 Locale.STRINGS 全量导出为 JSON，供与 game_copy.csv 对比。
## 只读，不改任何游戏状态。

func _ready() -> void:
	var out := {}
	for k in Locale.STRINGS.keys():
		var e: Dictionary = Locale.STRINGS[k]
		out[k] = {"zh": String(e.get("zh", "")), "en": String(e.get("en", ""))}
	var f := FileAccess.open("D:/GAMESTUDIO/TURBBIT/docs/reports/locale_dump.json",
		FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("LOCALE DUMP ", out.size())
	get_tree().quit(0)
