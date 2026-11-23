extends Node
signal music_started(slot: String)
## 音乐/环境声槽位：只在音频调试模式下生效。
## 文件放在 ~/Documents/TURBBIT-Audio/music/<slot>.ogg|wav|mp3，
## 放进对应文件名后重启游戏即可在真实关卡里听到。

var debug_mode := false
var base_dir := ""
var _bus := -1
var _music: AudioStreamPlayer
var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _current_music := ""
var _current_amb: Array[String] = []
var _paused := false
var _preview_player: AudioStreamPlayer


func _ready() -> void:
	if not (bool(ProjectSettings.get_setting("turbbit/audio_debug", false)) 			or OS.get_cmdline_user_args().has("--audio-debug")):
		set_process(false)
		return
	enable_debug()


func enable_debug() -> void:
	if debug_mode:
		return
	debug_mode = true
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		docs = ProjectSettings.globalize_path("user://")
	base_dir = docs.path_join("TURBBIT-Audio")
	DirAccess.make_dir_recursive_absolute(base_dir.path_join("music"))
	_ensure_bus()
	_music = _player("Music")
	_amb_a = _player("Music")
	_amb_b = _player("Music")
	_amb_a.volume_db = -18.0
	_amb_b.volume_db = -18.0
	_preview_player = _player("Music")
	_preview_player.volume_db = -8.0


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
	for ext in [".ogg", ".wav", ".mp3"]:
		var p: String = base_dir.path_join("music").path_join(slot + ext)
		if FileAccess.file_exists(p):
			return p
	return ""


func _load(path: String, loop: bool) -> AudioStream:
	var st: AudioStream = null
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
	return st


func slot_status(slot: String) -> String:
	if not debug_mode:
		return ""
	return _find(slot)


func play(slot: String) -> void:
	if not debug_mode or _music == null:
		return
	if _current_music == slot and _music.playing:
		return
	_current_music = slot
	var path := _find(slot)
	if path == "":
		_music.stop()
		return
	var st := _load(path, true)
	if st == null:
		_music.stop()
		return
	_music.stream = st
	_music.volume_db = -8.0
	_music.play()
	music_started.emit(slot)
	if _paused:
		_music.stream_paused = true


func play_zone(zid: int) -> void:
	if not debug_mode:
		return
	play("zone%d" % zid)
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
	if not debug_mode or _amb_a == null:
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
	if _amb_a != null:
		_amb_a.stop()
	if _amb_b != null:
		_amb_b.stop()


func set_paused(p: bool) -> void:
	_paused = p
	for pl in [_music, _amb_a, _amb_b]:
		if pl != null and pl.stream != null:
			pl.stream_paused = p


func set_music_volume(v: float) -> void:
	if _bus >= 0:
		AudioServer.set_bus_volume_db(_bus, linear_to_db(maxf(v, 0.001)))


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
