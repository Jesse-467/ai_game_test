extends RefCounted
## 只保存本机操作与显示偏好。换周目、回溯或读取存档不会改变这些选项。
const FILE := "user://preferences.cfg"
const Traveler = preload("res://world/traveler.gd")
const PACES := [84.0, Traveler.DEFAULT_SPEED, 132.0]
const LABELS := ["徐行", "常步", "快步"]
const LIMITS := [120, 144, 165, 240]
const SHAKE_LEVELS := [1.0, 0.45, 0.0]
const SHAKE_LABELS := ["强", "弱", "关"]
const FLASH_LEVELS := [1.0, 0.32, 0.0]
const FLASH_LABELS := ["原强度", "柔和", "关闭"]
const SPEECH_CPS := [36.0, 90.9, 145.0, 0.0]
const SPEECH_LABELS := ["舒缓", "常速", "快读", "整句"]
const VOLUME := [0, 20, 40, 60, 80, 100]
const CYCLES := ["music", "effects", "speech", "flash", "impact", "pace", "frames"]
const SWITCHES := ["audio", "quest", "vsync"]

signal write_failed

var pace := 1
var limit := 165
var sync := false
var impact := 0
var flash := 0
var speech := 1
var music := 100
var effects := 100
var muted := false
var quest_open := true


static func accepts(key: String) -> bool:
	return key in SWITCHES or key.trim_suffix("_prev") in CYCLES


func restore() -> void:
	var config := ConfigFile.new()
	if not FileAccess.file_exists(FILE) or config.load(FILE) != OK:
		return
	pace = _read_int(config, "control", "pace", pace, range(PACES.size()))
	speech = _read_int(config, "control", "speech", speech, range(SPEECH_CPS.size()))
	limit = _read_int(config, "video", "limit", limit, LIMITS)
	impact = _read_int(config, "video", "impact", impact, range(SHAKE_LEVELS.size()))
	flash = _read_int(config, "video", "flash", flash, range(FLASH_LEVELS.size()))
	music = _read_int(config, "audio", "music", music, VOLUME)
	effects = _read_int(config, "audio", "effects", effects, VOLUME)
	sync = _read_bool(config, "video", "sync", sync)
	quest_open = _read_bool(config, "hud", "quest_open", quest_open)
	muted = _read_bool(config, "audio", "muted", muted)
	_apply_video()


static func _read_int(config: ConfigFile, section: String, key: String, fallback: int, allowed: Array) -> int:
	var value: Variant = config.get_value(section, key, fallback)
	return value if value is int and value in allowed else fallback


static func _read_bool(config: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var value: Variant = config.get_value(section, key, fallback)
	return value if value is bool else fallback


func change(key: String) -> void:
	if not accepts(key):
		return
	var step := -1 if key.ends_with("_prev") else 1
	var option := key.trim_suffix("_prev")
	match option:
		"pace": pace = posmod(pace + step, PACES.size())
		"frames": limit = LIMITS[posmod(LIMITS.find(limit) + step, LIMITS.size())]
		"vsync": sync = not sync
		"impact": impact = posmod(impact + step, SHAKE_LEVELS.size())
		"flash": flash = posmod(flash + step, FLASH_LEVELS.size())
		"speech": speech = posmod(speech + step, SPEECH_CPS.size())
		"music": music = VOLUME[posmod(VOLUME.find(music) + step, VOLUME.size())]
		"effects": effects = VOLUME[posmod(VOLUME.find(effects) + step, VOLUME.size())]
		"audio": muted = not muted
		"quest": quest_open = not quest_open
	if option in ["vsync", "frames"]:
		_apply_video()
	_save()


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("control", "pace", pace)
	config.set_value("control", "speech", speech)
	config.set_value("video", "limit", limit)
	config.set_value("video", "sync", sync)
	config.set_value("video", "impact", impact)
	config.set_value("video", "flash", flash)
	config.set_value("hud", "quest_open", quest_open)
	config.set_value("audio", "music", music)
	config.set_value("audio", "effects", effects)
	config.set_value("audio", "muted", muted)
	if config.save(FILE) != OK:
		write_failed.emit()


func speed() -> float:
	return PACES[pace]


func shake() -> float:
	return SHAKE_LEVELS[impact]


func flash_strength() -> float:
	return FLASH_LEVELS[flash]


func read_speed() -> float:
	return SPEECH_CPS[speech]


func _apply_video() -> void:
	Engine.max_fps = limit
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if sync else DisplayServer.VSYNC_DISABLED)
