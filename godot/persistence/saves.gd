extends RefCounted
## 原生存档服务。读档不执行写操作，只有游戏主动保存时才会换卷。
## 主档损坏时优先读取备份。后续写入保留最近一次完好的记录，绝不将坏档转存为备份。

const Legacy = preload("res://core/legacy.gd")
const Rules = preload("res://core/rules.gd")
const Schema = preload("res://persistence/schema.gd")
const SlotIO = preload("res://persistence/slot_io.gd")
const SAVE_PATH := SlotIO.MAIN
const BACKUP_PATH := SlotIO.BACKUP

## 内部细节不送至画面。只向玩家说明哪一卷未能读写，以及如何再试。
var error_detail := ""
var last_error: String:
	get:
		if error_detail.is_empty():
			return ""
		if _writing:
			return "行卷未能写入，请确认本地空间充足，稍后再存。"
		return "行卷残缺，此刻无法续读。"
var recovered := false
var skill_notice: String:
	get: return _skill_notice
var _skill_notice := ""
var _schema: Schema
var _files := SlotIO.new()
var _protected := false
var _writing := false


func _init(rules: Rules) -> void:
	_schema = Schema.new(rules)


func load_game() -> Dictionary:
	_writing = false
	error_detail = ""
	recovered = false
	_skill_notice = ""
	if FileAccess.file_exists(SAVE_PATH):
		var main := _read(SAVE_PATH)
		if not main.is_empty():
			_skill_notice = _schema.skill_notice
			return main
	if FileAccess.file_exists(BACKUP_PATH):
		var main_error := error_detail
		var backup := _read(BACKUP_PATH)
		if not backup.is_empty():
			recovered = true
			_skill_notice = _schema.skill_notice
			return backup
		if not main_error.is_empty():
			error_detail = main_error + "备份也无法读取。"
	return {}


func save_game(state: Dictionary) -> bool:
	_writing = true
	var clean := _schema.normalize(state)
	if clean.is_empty():
		error_detail = _schema.error
		return false
	if not _backup_before_write(clean):
		return false
	if not _files.replace(SAVE_PATH, Schema.pack(clean)):
		error_detail = _files.error
		return false
	error_detail = ""
	recovered = false
	return true


## 回看只核对当前这一卷的传承。独立读取，避免改变主档的回退标记和错误提示。
## JSON 的数值读入后是浮点型，预期条目也走相同的文本往返再比较全部字段。
func has_legacy(state: Dictionary) -> bool:
	var path: String = SlotIO.HEIRLOOMS.get(state.get("endingId", ""), "")
	if path.is_empty() or not FileAccess.file_exists(path):
		return false
	var record := SlotIO.new().read(path)
	if record.is_empty():
		return false
	var snapshot := _schema.normalize(state)
	if snapshot.is_empty():
		return false
	var expected := Legacy.prepare(snapshot)
	return record == JSON.parse_string(JSON.stringify(expected, "", true, true))


## 只在结局落定时写出传承。同一结局可重记，不覆盖其他终卷。
func save_legacy(state: Dictionary) -> bool:
	if state.get("endingId", "") not in SlotIO.HEIRLOOMS:
		return false
	var snapshot := _schema.normalize(state)
	if snapshot.is_empty():
		error_detail = _schema.error
		return false
	var path: String = SlotIO.HEIRLOOMS[snapshot.endingId]
	if not _files.replace(path, Legacy.prepare(snapshot)):
		error_detail = _files.error
		return false
	error_detail = ""
	return true


func _read(path: String) -> Dictionary:
	var source := _files.read(path)
	if source.is_empty():
		error_detail = _files.error
		_protected = _files.protected_file
		return {}
	var state := _schema.unpack(source)
	error_detail = _schema.error
	_protected = _schema.incompatible
	return state


func _backup_before_write(next: Dictionary) -> bool:
	var current := {}
	var backup := {}
	var has_main := FileAccess.file_exists(SAVE_PATH)
	if has_main:
		current = _read(SAVE_PATH)
		if _protected:
			return false
	if FileAccess.file_exists(BACKUP_PATH):
		backup = _read(BACKUP_PATH)
		if _protected:
			return false
	if has_main and current.is_empty() and not _files.retain_damaged_main():
		error_detail = _files.error
		return false
	# 首次存档同时创建备份。若从备份恢复或内容未变，不挤掉原有的回退点。
	if not backup.is_empty() and (current.is_empty() or current == next or current == backup):
		return true
	var snapshot := next if current.is_empty() else current
	if not _files.replace(BACKUP_PATH, Schema.pack(snapshot)):
		error_detail = _files.error
		return false
	return true
