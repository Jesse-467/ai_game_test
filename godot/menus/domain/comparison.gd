extends RefCounted
## 以主规则重算试穿、主修与贯通后的变化。只复制即将替换的一层，预览不改存档。

const Benefits = preload("res://core/benefits.gd")
const COLUMNS := {
	"气血": "hp", "外防": "def", "轻功": "spd", "会心": "critRate", "闪避": "dodgeRate",
	"起手真气": "startQi", "真气上限": "maxQi", "行动前回气": "qiRegen", "行动前回血": "regenPct",
	"前阵减伤": "frontDmgReduce", "会心回气": "critQi", "验毒器物": "detectBonus",
	"驱散率": "dispelRate"
}
const GROUPS := {
	"attrs": {"臂力": "str", "体质": "con", "身法": "agi", "内力": "nei", "悟性": "int"},
	"weapons": {"剑法": "sword", "刀法": "blade", "枪戟": "spear", "拳掌": "fist", "暗器": "dart"},
	"arts": {"医术": "medical", "毒术": "poison", "机关": "mechanism", "阵法": "formation"}
}
const PERCENT := ["critRate", "dodgeRate", "regenPct", "frontDmgReduce", "dispelRate"]

var _stats: Callable


func _init(project: Callable) -> void:
	_stats = project


func wear(hero: Dictionary, slot: String, id: Variant) -> String:
	var candidate := hero.duplicate()
	candidate.equipment = hero.equipment.duplicate()
	candidate.equipment[slot] = id
	return _summary(hero, candidate)


func manual(hero: Dictionary, id: String) -> String:
	var candidate := hero.duplicate()
	candidate.neigong = id
	return _summary(hero, candidate)


func point(hero: Dictionary, id: String) -> String:
	var candidate := hero.duplicate()
	candidate.meridians = hero.meridians.duplicate()
	candidate.meridians.append(id)
	return _summary(hero, candidate)


func _summary(hero: Dictionary, candidate: Dictionary) -> String:
	var before: Dictionary = _stats.call(hero)
	var after: Dictionary = _stats.call(candidate)
	var lines := PackedStringArray()
	_changes(lines, COLUMNS, before, after)
	for key in GROUPS:
		_changes(lines, GROUPS[key], before[key], after[key])
	if lines.is_empty():
		return "现有属性不变"
	return "\n".join(lines)


static func _changes(lines: PackedStringArray, names: Dictionary, before: Dictionary, after: Dictionary) -> void:
	for label in names:
		var key: String = names[label]
		var old: float = before.get(key, 0)
		var next: float = after.get(key, 0)
		if is_equal_approx(old, next):
			continue
		var from := _number(key, old)
		var to := _number(key, next)
		lines.append("%s　%s  →  %s" % [label, from, to])


static func _number(key: String, value: float) -> String:
	if key in PERCENT:
		return Benefits.percent(value)
	return String.num(value, 2)
