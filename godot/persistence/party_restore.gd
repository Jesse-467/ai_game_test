extends RefCounted
const Limits = preload("res://core/limits.gd")
## 角色资料、立绘、气槽及羁绊效果取自本地模板。剧情可永久提升的悟性等根基入档。
## 仅恢复游玩中会变化的字段，避免存档携带重复的表现数据。

const Attributes = preload("res://core/attributes.gd")
const Fields = preload("res://persistence/fields.gd")
const MAX_SKILLS := Limits.EQUIPPED_SKILLS
const SAVED_FIELDS := [
	"id", "affinity", "attrs", "weapons", "arts", "equipment", "defaultPos",
	"meridians", "neigong", "equippedSkills",
]

var _db: Dictionary
var _fields: Fields
var _previous: Dictionary = {}


func _init(catalogue: Dictionary, fields: Fields) -> void:
	_db = catalogue
	_fields = fields
	for branch in _db.MERIDIAN_TREE:
		var previous := ""
		for point in branch.nodes:
			_previous[point.id] = previous
			previous = point.id


func read(source: Variant) -> Array:
	var party: Array = []
	var seen := {}
	for raw in _fields.array(source, _db.CHARACTER_TEMPLATES.size(), "队伍"):
		var person := _fields.record(raw, "队友")
		var id := _fields.identifier(person.get("id"), "队友")
		if not person.has_all(SAVED_FIELDS):
			_fields.reject("队友档案不完整。")
			return []
		if not _db.CHARACTER_TEMPLATES.has(id) or seen.has(id):
			_fields.reject("队伍中有重复或无法识别的侠客。")
			return []
		seen[id] = true
		party.append(_restore_member(person, _db.CHARACTER_TEMPLATES[id]))
	if not seen.has("protagonist") or not seen.has("su_qingyi"):
		_fields.reject("存档中缺少林昭或苏清漪。")
	return party


func _restore_member(source: Dictionary, template: Dictionary) -> Dictionary:
	var person: Dictionary = template.duplicate(true)
	if source.has("milestones"):
		person.milestones = _fields.ids(source.milestones, _db.TRAINING_MILESTONES, "历练")
	person.affinity = _fields.integer(source.affinity, 0, 100, "羁绊")
	_restore_training(person.attrs, source.attrs, "根基")
	_restore_training(person.weapons, source.weapons, "兵器造诣")
	_restore_training(person.arts, source.arts, "江湖奇艺")
	person.equipment = _equipment(source.equipment)
	person.defaultPos = _position(source.defaultPos)
	person.meridians = _meridians(source.meridians)
	var internal := _fields.identifier(source.neigong, "内功")
	if _db.NEIGONG.has(internal):
		person.neigong = internal
	else:
		_fields.reject("队友所练内功有误。")
	var skills := _fields.ids(source.equippedSkills, _db.SKILLS, "外功")
	if skills.is_empty() or skills.size() > MAX_SKILLS:
		_fields.reject("每位侠客须携带一至四门外功。")
	person.equippedSkills = skills
	return person


func _restore_training(target: Dictionary, source: Variant, field: String) -> void:
	var values := _fields.record(source, field)
	for key in target:
		target[key] = _fields.integer(values.get(key), 0, Limits.TRAINING, field)


func _equipment(source: Variant) -> Dictionary:
	var input := _fields.record(source, "装备")
	var result := {}
	for slot in Attributes.SLOTS:
		var item = input.get(slot)
		if item != null:
			item = _fields.identifier(item, "装备")
			if not _db.EQUIPMENT.has(item) or _db.EQUIPMENT[item].slot != slot:
				_fields.reject("队友所穿装备与部位不符。")
				return {}
		result[slot] = item
	return result


func _position(source: Variant) -> Dictionary:
	var pos := _fields.record(source, "站位")
	return {
		"row": _fields.integer(pos.get("row"), 0, 2, "九宫行位"),
		"col": _fields.integer(pos.get("col"), 0, 2, "九宫列位"),
	}


func _meridians(source: Variant) -> Array:
	var nodes := _fields.ids(source, _previous, "经脉")
	for id in nodes:
		var previous: String = _previous[id]
		if not previous.is_empty() and not nodes.has(previous):
			_fields.reject("队友经脉记录缺少前置穴位。")
	return nodes
