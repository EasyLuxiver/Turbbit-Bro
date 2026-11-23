extends Node
## 2026-11-21：制作人第一版音效包接入。只做表现层，不新增玩法事件。
## 池化播放，避免连续触发时不断 new AudioStreamPlayer。

const DIR := "res://assets/audio/"
const POOL := 10
signal sound_played(id: String)

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_ms: Dictionary = {}
var _paused := false
var _sfx_bus := -1
var _log := false
## 音频调试：允许从 ~/Documents/TURBBIT-Audio/sfx/ 覆盖内嵌音效。
var debug_mode := false
var external_dir := ""
var _external_cache := {}
var external_seeded := false


func _ready() -> void:
	_log = OS.get_cmdline_user_args().has("--audio-log")
	_paused = false
	debug_mode = bool(ProjectSettings.get_setting("turbbit/audio_debug", false)) 		or OS.get_cmdline_user_args().has("--audio-debug")
	var d := DirAccess.open(DIR)
	if d == null:
		push_warning("AudioManager: audio dir missing")
		return
	for f in d.get_files():
		var name := String(f)
		if name.ends_with(".wav"):
			var s := AudioStreamWAV.load_from_file(
				ProjectSettings.globalize_path(DIR + name))
			if s != null:
				_streams[name.get_basename()] = s
	print("AUDIO streams=", _streams.size())
	_ensure_sfx_bus()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if _sfx_bus >= 0 else "Master"
		add_child(p)
		_pool.append(p)
	if debug_mode:
		enable_debug()


## 暂停时停止所有正在播的音效；恢复时不续播旧尾巴。
func _ensure_sfx_bus() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "SFX":
			_sfx_bus = i
			return
	AudioServer.add_bus()
	_sfx_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_sfx_bus, "SFX")
	AudioServer.set_bus_send(_sfx_bus, "Master")
	AudioServer.set_bus_volume_db(_sfx_bus, -2.0)


func set_sfx_volume(v: float) -> void:
	if _sfx_bus >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(v, 0.001)))


func set_paused(p: bool) -> void:
	_paused = p
	if p:
		stop_all()


func stop_all() -> void:
	for p in _pool:
		p.stop()


func enable_debug() -> void:
	debug_mode = true
	if external_dir == "":
		external_dir = _user_audio_dir()
	DirAccess.make_dir_recursive_absolute(external_dir.path_join("sfx"))
	DirAccess.make_dir_recursive_absolute(external_dir.path_join("music"))
	_seed_external_audio()


## 首次调试启动：把内嵌 WAV 复制到外部槽位，之后她可以删除/替换。
## 如果她删掉了某个文件，不会自动补回；想重置就删 .initialized 再启动。
func _seed_external_audio() -> void:
	var marker := external_dir.path_join(".initialized")
	external_seeded = FileAccess.file_exists(marker)
	if external_seeded:
		return
	for id in _streams.keys():
		var dst := external_dir.path_join("sfx").path_join(String(id) + ".wav")
		if FileAccess.file_exists(dst):
			continue
		var bytes := FileAccess.get_file_as_bytes("res://assets/audio/%s.wav" % id)
		if bytes.is_empty():
			continue
		var f := FileAccess.open(dst, FileAccess.WRITE)
		if f != null:
			f.store_buffer(bytes)
			f.close()
	var m := FileAccess.open(marker, FileAccess.WRITE)
	if m != null:
		m.store_string("seeded " + Time.get_datetime_string_from_system())
		m.close()
	external_seeded = true
	# 音乐槽位说明
	var readme := external_dir.path_join("music").path_join("SLOTS.txt")
	if not FileAccess.file_exists(readme):
		var rf := FileAccess.open(readme, FileAccess.WRITE)
		if rf != null:
			rf.store_string("把音乐文件放进这个目录，用这些文件名：
menu / zone1 / zone2 / zone3 / result / fail / amb_ocean / amb_wind / amb_dock / amb_underwater
支持 .ogg .wav .mp3
")
			rf.close()


func _user_audio_dir() -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		docs = ProjectSettings.globalize_path("user://")
	return docs.path_join("TURBBIT-Audio")


func _external_path(id: String) -> String:
	if not debug_mode or external_dir == "":
		return ""
	var base := external_dir.path_join("sfx").path_join(id)
	for ext in [".wav", ".ogg", ".mp3"]:
		if FileAccess.file_exists(base + ext):
			return base + ext
	return ""


func _load_external_file(path: String) -> AudioStream:
	if _external_cache.has(path):
		return _external_cache[path]
	var st: AudioStream = null
	match path.get_extension().to_lower():
		"wav":
			st = AudioStreamWAV.load_from_file(path)
		"ogg":
			st = AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			st = AudioStreamMP3.load_from_file(path)
	_external_cache[path] = st
	return st


func has_sound(id: String) -> bool:
	if debug_mode and external_seeded:
		return _external_path(id) != ""
	return _external_path(id) != "" or _streams.has(id)


## 新槽位有文件就用新槽，否则退回旧音效；两者都没有就静音。
func play_or(id: String, fallback: String, volume_db: float = -4.0) -> void:
	if has_sound(id):
		play(id, volume_db)
	elif fallback != "":
		play(fallback, volume_db)


## 调试 UI 用：当前这个事件是否有外部覆盖文件。
func external_status(id: String) -> String:
	return _external_path(id)


func reload_external() -> void:
	_external_cache.clear()


## 同一 id 50 ms 内不重复播，避免一帧多事件叠成噪声。
## 游戏内 SFX 统一再降 4 dB；UI 音保持原样。
const MASTER_DB := -4.0


func play(id: String, volume_db: float = -4.0, force := false) -> void:
	if _paused and not force and not id.begins_with("ui_"):
		return
	var s: AudioStream = null
	if debug_mode and external_seeded:
		# 已初始化：只用外部文件；删掉文件 = 该事件静音，方便她做增删。
		var ext := _external_path(id)
		if ext != "":
			s = _load_external_file(ext)
	elif debug_mode:
		var ext2 := _external_path(id)
		if ext2 != "":
			s = _load_external_file(ext2)
		if s == null:
			s = _streams.get(id, null)
	else:
		s = _streams.get(id, null)
	if s == null or _pool.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -9999)) < 50:
		return
	_last_ms[id] = now
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = volume_db + (0.0 if id.begins_with("ui_") else MASTER_DB)
	p.play()
	sound_played.emit(id)
	if _log:
		print("SFX ", id, " vol=", volume_db, " t=", Time.get_ticks_msec())
