extends RefCounted
## 只保存本机操作与显示偏好。换周目、回溯或读取存档不会改变这些选项。
const FILE := "user://preferences.cfg"
const Traveler = preload("res://world/traveler.gd")
const PACES := [84.0, Traveler.DEFAULT_SPEED, 132.0]
const LABELS := ["徐行", "常步", "快步"]
const LIMITS := [120, 144, 165, 240]
const SHAKE_LEVELS := [1.0, 0.45, 0.0]
const SHAKE_LABELS := ["强", "弱", "关"]

var pace := 1
var limit := 165
var sync := false
var impact := 0
var quest_open := true


func restore() -> void:
	var config := ConfigFile.new()
	if not FileAccess.file_exists(FILE) or config.load(FILE) != OK:
		return
	var speed = config.get_value("control", "pace")
	var cap = config.get_value("video", "limit")
	var locked = config.get_value("video", "sync")
	var pulse = config.get_value("video", "impact", 0)
	var expanded = config.get_value("hud", "quest_open", true)
	if expanded is bool:
		quest_open = expanded
	if pulse is int and pulse >= 0 and pulse < SHAKE_LEVELS.size():
		impact = pulse
	if speed is int and speed >= 0 and speed < PACES.size():
		pace = speed
	if cap is int and cap in LIMITS:
		limit = cap
	if locked is bool:
		sync = locked
	_apply_video()


func change(key: String) -> void:
	match key:
		"pace": pace = (pace + 1) % PACES.size()
		"frames": limit = LIMITS[(LIMITS.find(limit) + 1) % LIMITS.size()]
		"vsync": sync = not sync
		"impact": impact = (impact + 1) % SHAKE_LEVELS.size()
		"quest": quest_open = not quest_open
		_: return
	if key in ["vsync", "frames"]:
		_apply_video()
	var config := ConfigFile.new()
	config.set_value("control", "pace", pace)
	config.set_value("video", "limit", limit)
	config.set_value("video", "sync", sync)
	config.set_value("video", "impact", impact)
	config.set_value("hud", "quest_open", quest_open)
	if config.save(FILE) != OK:
		push_warning("无法保存显示与操作偏好。")


func speed() -> float:
	return PACES[pace]


func shake() -> float:
	return SHAKE_LEVELS[impact]


func _apply_video() -> void:
	Engine.max_fps = limit
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if sync else DisplayServer.VSYNC_DISABLED)
