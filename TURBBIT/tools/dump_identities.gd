extends SceneTree


func _init() -> void:
	var seen := {}
	for g in LevelData.groups():
		var key := "%s|%s" % [String(g["kind"]), String(g.get("identity", ""))]
		if seen.has(key):
			seen[key] = int(seen[key]) + 1
		else:
			seen[key] = 1
	var keys := seen.keys()
	keys.sort()
	for k in keys:
		print("%-28s x%d" % [String(k), int(seen[k])])
	quit()
