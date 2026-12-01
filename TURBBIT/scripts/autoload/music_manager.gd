extends Node
signal music_started(slot: String)
## 音乐/环境声槽位：只在音频调试模式下生效。
## 文件放在 ~/Documents/TURBBIT-Audio/music/<slot>.ogg|wav|mp3，
## 放进对应文件名后重启游戏即可在真实关卡里听到。

var debug_mode := false
var base_dir := ""
var _bus := -1
var _music: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_is_a := true
## 2026-11-30（制作人）：音乐用“尾部交叉淡入”循环——她的剪辑尾巴带淡出，
## 直接 loop 会每 60 多秒断一次；这里在结尾前 1.2 s 起第二条，叠进去。
var _loop_active := false
const LOOP_XFADE := 1.2
var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _current_music := ""
var _current_amb: Array[String] = []
var _paused := false
var _preview_player: AudioStreamPlayer


const EMBED_DIR := "res://assets/audio/music/"
const EXTS := [".ogg", ".wav", ".mp3"]


func _process(_delta: float) -> void:
	if not _loop_active or _paused:
		return
	var cur: AudioStreamPlayer = _music if _active_is_a else _music_b
	if cur.stream == null or not cur.playing:
		return
	var left := cur.stream.get_length() - cur.get_playback_position()
	if left <= LOOP_XFADE and left > 0.05:
		var nxt: AudioStreamPlayer = _music_b if _active_is_a else _music
		nxt.stream = cur.stream
		nxt.volume_db = -40.0
		nxt.play()
		if _paused:
			nxt.stream_paused = true
		var tw := create_tween()
		tw.tween_property(nxt, "volume_db", 0.0, LOOP_XFADE)
		var tw2 := create_tween()
		tw2.tween_property(cur, "volume_db", -40.0, LOOP_XFADE)
		tw2.tween_callback(cur.stop)
		_active_is_a = not _active_is_a


func _ready() -> void:
	# 音乐总线与播放器始终存在：包内音乐（制作人 2026-11-25 起）不用调试开关，
	# 设置页的音量条也一直能控制它。
	_ensure_bus()
	if Locale != null:
		set_music_volume(Locale.music_volume)
	_build_players()
	if bool(ProjectSettings.get_setting("turbbit/audio_debug", false)) 			or OS.get_cmdline_user_args().has("--audio-debug"):
		enable_debug()


func _build_players() -> void:
	if _music != null:
		return
	_music = _player("Music")
	_music_b = _player("Music")
	_music_b.volume_db = -40.0
	_amb_a = _player("Music")
	_amb_b = _player("Music")
	_amb_a.volume_db = -18.0
	_amb_b.volume_db = -18.0
	_preview_player = _player("Music")
	_preview_player.volume_db = -8.0


func enable_debug() -> void:
	if debug_mode:
		return
	debug_mode = true
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		docs = ProjectSettings.globalize_path("user://")
	base_dir = docs.path_join("TURBBIT-Audio")
	DirAccess.make_dir_recursive_absolute(base_dir.path_join("music"))


func _ensure_bus() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Music":
			_bus = i
			return
	AudioServer.add_bus()
	_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_bus, "Music")
	AudioServer.set_bus_send(_bus, "Master")
	AudioServer.set_bus_volume_db(_bus, -4.0)


func _player(bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p


func _find(slot: String) -> String:
	# 调试时外部文件优先（她改完 reload 就能听），否则用包内音乐。
	if debug_mode and base_dir != "":
		for ext in EXTS:
			var p: String = base_dir.path_join("music").path_join(slot + ext)
			if FileAccess.file_exists(p):
				return p
	for ext in EXTS:
		var r: String = EMBED_DIR + slot + ext
		# 导出包里的 ogg 是被导入的资源，FileAccess 不一定看得见，
		# 所以 ResourceLoader.exists 也要认。
		if FileAccess.file_exists(r) or ResourceLoader.exists(r):
			return r
	return ""


func _load(path: String, loop: bool) -> AudioStream:
	var st: AudioStream = null
	if path.begins_with("res://") and ResourceLoader.exists(path):
		st = load(path) as AudioStream
	if st == null:
		match path.get_extension().to_lower():
			"ogg":
				st = AudioStreamOggVorbis.load_from_file(path)
				if st != null:
					st.loop = loop
			"wav":
				st = AudioStreamWAV.load_from_file(path)
				if st != null and loop:
					st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			"mp3":
				st = AudioStreamMP3.load_from_file(path)
				if st != null:
					st.loop = loop
	if st != null:
		# 包内导入资源也要按调用方要求设置循环。
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = loop
		elif st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD \
				if loop else AudioStreamWAV.LOOP_DISABLED
		elif st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = loop
	return st


func slot_status(slot: String) -> String:
	if not debug_mode:
		return ""
	return _find(slot)


## 2026-11-29（制作人）：包内 BGM 不能只在调试模式响——外面放好文件就该播。
## 换曲子用 0.6 s 交叉淡入，换区不断档。
func play(slot: String, fade: float = 0.6) -> void:
	if _music == null:
		return
	# 2026-11-30（制作人）：缺的槽先找替身——intro/tutorial 用 comic，
	# 分区用正赛主曲，避免“进场景突然没音乐”。
	var resolved := slot
	var path := _find(slot)
	if path == "":
		var alt := ""
		match slot:
			"intro", "tutorial":
				alt = "comic"
			"zone1", "zone2", "zone3":
				alt = "race"
		if alt != "":
			path = _find(alt)
			if path != "":
				resolved = alt
	# 2026-12-01（制作人）：去重必须用“解析后的槽”。原来拿原始槽名比较，
	# intro/tutorial 回退到 comic 时会把同一条曲子从 0 重开——听感就是
	# “突然停下、又放了一下”。
	if _current_music == resolved and (_music.playing or _music_b.playing):
		return
	if path == "":
		# 这个槽还没给音乐：把当前曲子淡出，别留一个空播放器。
		_fade_out_current(fade)
		return
	# 音乐不做内置 loop，改由 _process 在结尾前交叉淡入。
	var st := _load(path, false)
	if st == null:
		_fade_out_current(fade)
		return
	var next: AudioStreamPlayer = _music_b if _active_is_a else _music
	var cur: AudioStreamPlayer = _music if _active_is_a else _music_b
	next.stream = st
	next.volume_db = -40.0
	next.play()
	if _paused:
		next.stream_paused = true
	var tw := create_tween()
	tw.tween_property(next, "volume_db", 0.0, fade)
	if cur.playing:
		var tw2 := create_tween()
		tw2.tween_property(cur, "volume_db", -40.0, fade)
		tw2.tween_callback(cur.stop)
	_active_is_a = not _active_is_a
	_current_music = resolved
	_loop_active = true
	music_started.emit(slot)


## 慢慢收掉当前音乐（没有对应槽位时用）。
func _fade_out_current(fade: float) -> void:
	if _current_music == "":
		return
	_current_music = ""
	for pl in [_music, _music_b]:
		if pl != null and pl.playing:
			var tw := create_tween()
			tw.tween_property(pl, "volume_db", -40.0, fade)
			tw.tween_callback(pl.stop)


func play_zone(zid: int) -> void:
	# 没有分区变奏时，用正赛主曲兜底。
	var slot := "zone%d" % zid
	if _find(slot) == "" and _find("race") != "":
		slot = "race"
	play(slot)
	var amb: Array[String] = []
	match zid:
		1:
			amb = ["amb_ocean", "amb_wind"]
		2:
			amb = ["amb_dock"]
		_:
			amb = ["amb_ocean", "amb_wind"]
	play_ambience(amb)


## 调试面板试听：独立播放器，暂停时也能响，不改变游戏当前音乐。
func preview(slot: String) -> void:
	if not debug_mode or _preview_player == null:
		return
	var path := _find(slot)
	if path == "":
		_preview_player.stop()
		return
	var st := _load(path, false)
	if st == null:
		return
	_preview_player.stream = st
	_preview_player.play()
	music_started.emit(slot)


func play_ambience(slots: Array[String]) -> void:
	if _amb_a == null:
		return
	if slots == _current_amb:
		return
	_current_amb.clear()
	for s in slots:
		_current_amb.append(s)
	_amb_a.stop()
	_amb_b.stop()
	var paths: Array[String] = []
	for s in slots:
		var p := _find(s)
		if p != "":
			paths.append(p)
	if paths.is_empty():
		return
	var st0 := _load(paths[0], true)
	if st0 != null:
		_amb_a.stream = st0
		_amb_a.play()
		if _paused:
			_amb_a.stream_paused = true
	if paths.size() > 1:
		var st1 := _load(paths[1], true)
		if st1 != null:
			_amb_b.stream = st1
			_amb_b.play()
			if _paused:
				_amb_b.stream_paused = true


func stop_all() -> void:
	_current_music = ""
	_current_amb.clear()
	if _music != null:
		_music.stop()
	if _music_b != null:
		_music_b.stop()
	if _amb_a != null:
		_amb_a.stop()
	if _amb_b != null:
		_amb_b.stop()


func set_paused(p: bool) -> void:
	_paused = p
	for pl in [_music, _music_b, _amb_a, _amb_b]:
		if pl != null and pl.stream != null:
			pl.stream_paused = p


func set_music_volume(v: float) -> void:
	if _bus >= 0:
		# 2026-12-02（制作人）：播放器不再额外压 -8 dB，音量统一交给总线；
		# 总线满格改到 0 dB 防止削波（原来 +4）。
		AudioServer.set_bus_volume_db(_bus,
			lerpf(-30.0, 0.0, clampf(v, 0.0, 1.0)))


## 调试面板用：立即重载文件（她改完音乐后不用重启）。
func reload() -> void:
	var cur_music := _current_music
	var cur_amb: Array[String] = []
	for s in _current_amb:
		cur_amb.append(s)
	_current_music = ""
	_current_amb.clear()
	if cur_music != "":
		play(cur_music)
	if not cur_amb.is_empty():
		play_ambience(cur_amb)
