extends RefCounted
## A stat projection. Only the character's base record is saved. Equipment,
## activated bonds and training bonuses are re-derived on every query.

const BASE := ["str", "con", "agi", "nei", "int"]
const WEAPONS := ["sword", "blade", "spear", "fist", "dart"]
const ARTS := ["medical", "poison", "mechanism", "formation"]
const SLOTS := ["weapon", "armor", "accessory"]

var _db: Dictionary


func _init(catalog: Dictionary) -> void:
	_db = catalog


func project(ch: Dictionary) -> Dictionary:
	var qi: Dictionary = ch.get("baseQi", {})
	var bond: Dictionary = ch.get("bond", {})
	var sheet := {
		"attrs": ch.attrs.duplicate(), "weapons": ch.weapons.duplicate(),
		"arts": ch.arts.duplicate(),
		"bondActive": not bond.is_empty() and ch.get("affinity", 0) >= bond.get("threshold", 0),
		"hp": 0, "hpPct": 0.0, "maxQi": qi.get("maxQi", 5), "startQi": qi.get("startQi", 1),
		"critRate": 0.0, "dodgeRate": 0.0, "qiRegen": 0, "regenPct": 0.0,
		"frontDmgReduce": 0.0, "critQi": 0, "dispelRate": 0.0
	}
	_add(sheet, ch.get("innate", {}))
	var acquired: Array = ch.get("milestones", [])
	var grants: Dictionary = _db.get("TRAINING_MILESTONES", {})
	for key in grants:
		if key in acquired:
			_add(sheet, grants[key].stats)
	var learned: Array = ch.get("meridians", [])
	for branch in _db.MERIDIAN_TREE:
		for point in branch.nodes:
			if point.id in learned:
				_add(sheet, point.stats)
	_add(sheet, _db.NEIGONG.get(ch.get("neigong", ""), {}).get("stats", {}))
	for slot in SLOTS:
		var item_id = ch.get("equipment", {}).get(slot)
		if item_id and _db.EQUIPMENT.has(item_id):
			_add(sheet, _db.EQUIPMENT[item_id].stats)
	if sheet.bondActive:
		_add(sheet, bond.stats)
	_derive(sheet)
	return sheet


static func _add(sheet: Dictionary, modifiers: Dictionary) -> void:
	for key in modifiers:
		var group: Dictionary = sheet
		if key in BASE:
			group = sheet.attrs
		elif key in WEAPONS:
			group = sheet.weapons
		elif key in ARTS:
			group = sheet.arts
		group[key] = group.get(key, 0) + modifiers[key]


func _derive(sheet: Dictionary) -> void:
	var config: Dictionary = _db.BATTLE_TUNING.attributes
	sheet.hp = floori((config.hpBase + sheet.attrs.con * config.hpPerCon + sheet.hp) * (1.0 + sheet.hpPct))
	sheet.erase("hpPct")
	derive_combat(sheet, config)


## 敌方的气血由遭遇表单列，外防、轻功和会心与我方共用同一计算路径。
static func derive_combat(sheet: Dictionary, config: Dictionary) -> void:
	var a: Dictionary = sheet.attrs
	sheet.def = a.con * config.defPerCon + a.nei * config.defPerNei + sheet.get("def", 0)
	sheet.spd = config.speedBase + a.agi + sheet.get("spd", 0)
	var crit: float = config.critBase + a.agi * config.critPerAgi + a["int"] * config.critPerInt
	sheet.critRate = clampf(crit + sheet.get("critRate", 0), config.critMin, config.critMax)
	sheet.dodgeRate = config.dodgeBase + a.agi * config.dodgePerAgi + sheet.get("dodgeRate", 0)


## 角色或战斗副本只按字段归属取值。阵法造诣和悟性分别来自不同资料组。
static func rating(sheet: Dictionary, key: String) -> int:
	if key in BASE:
		return int(sheet.attrs.get(key, 0))
	if key in WEAPONS:
		return int(sheet.weapons.get(key, 0))
	if key in ARTS:
		return int(sheet.arts.get(key, 0))
	return 0


## 战中临时根基只更新战斗派生量。按自然面板取差量重算，驱散时没有四舍五入残差。
static func project_temporary(unit: Dictionary, additions: Dictionary, config: Dictionary) -> void:
	var source: Dictionary = unit.foundation
	unit.attrs = source.attrs.duplicate()
	unit.arts = source.arts.duplicate()
	for key in additions:
		if key in BASE:
			unit.attrs[key] += additions[key]
		elif key in ARTS:
			unit.arts[key] = source.arts.get(key, 0) + additions[key]
	var agility: int = unit.attrs.agi - source.attrs.agi
	var mind: int = unit.attrs["int"] - source.attrs["int"]
	var stamina: int = unit.attrs.con - source.attrs.con
	var force: int = unit.attrs.nei - source.attrs.nei
	unit.def = source.def + stamina * config.defPerCon + force * config.defPerNei
	unit.spd = source.spd + agility
	unit.critRate = clampf(source.critRate + agility * config.critPerAgi + mind * config.critPerInt, config.critMin, config.critMax)
	unit.dodgeRate = source.dodgeRate + agility * config.dodgePerAgi
