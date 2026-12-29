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
const LAYERS := ["equipment", "meridians", "neigong", "bond", "milestones"]

var _stats: Callable


class Change:
	var label: String
	var before: String
	var after: String
	var higher: bool


class Forecast:
	var current: Dictionary
	var projected: Dictionary
	var rows: Array[Change] = []


func _init(project: Callable) -> void:
	_stats = project


func wear(hero: Dictionary, slot: String, id: Variant) -> String:
	return summary(wear_changes(hero, slot, id).rows)


func wear_changes(hero: Dictionary, slot: String, id: Variant) -> Forecast:
	var candidate := hero.duplicate()
	candidate.equipment = hero.equipment.duplicate()
	candidate.equipment[slot] = id
	return _compare(hero, candidate)


func manual(hero: Dictionary, id: String) -> String:
	return summary(manual_changes(hero, id).rows)


func manual_changes(hero: Dictionary, id: String) -> Forecast:
	var candidate := hero.duplicate()
	candidate.neigong = id
	return _compare(hero, candidate)


func point(hero: Dictionary, id: String) -> String:
	return summary(point_changes(hero, id).rows)


func point_changes(hero: Dictionary, id: String) -> Forecast:
	var candidate := hero.duplicate()
	candidate.meridians = hero.meridians.duplicate()
	candidate.meridians.append(id)
	return _compare(hero, candidate)


## 显示一项来历对面板的真实贡献。百分比和封顶都交给同一属性投影，不能把几行差值再相加。
func contribution(hero: Dictionary, layer := "") -> Forecast:
	var base := hero.duplicate()
	for key in LAYERS:
		if layer.is_empty() or layer == key:
			base.erase(key)
	return _compare(base, hero)


func _compare(hero: Dictionary, candidate: Dictionary) -> Forecast:
	var result := Forecast.new()
	result.current = _stats.call(hero)
	result.projected = _stats.call(candidate)
	_changes(result.rows, COLUMNS, result.current, result.projected)
	for key in GROUPS:
		_changes(result.rows, GROUPS[key], result.current[key], result.projected[key])
	return result


static func summary(rows: Array[Change]) -> String:
	var lines := PackedStringArray()
	for entry in rows:
		lines.append("%s　%s  →  %s" % [entry.label, entry.before, entry.after])
	if lines.is_empty():
		return "现有属性不变"
	return "\n".join(lines)


static func _changes(rows: Array[Change], names: Dictionary, before: Dictionary, after: Dictionary) -> void:
	for label in names:
		var key: String = names[label]
		var old: float = before.get(key, 0)
		var next: float = after.get(key, 0)
		if is_equal_approx(old, next):
			continue
		var entry := Change.new()
		entry.label = label
		entry.before = _number(key, old)
		entry.after = _number(key, next)
		entry.higher = next > old
		rows.append(entry)


static func _number(key: String, value: float) -> String:
	if key in PERCENT:
		return Benefits.percent(value)
	return String.num(value, 2)
