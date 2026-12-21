extends RefCounted
const Limits = preload("res://core/limits.gd")
## 原生存档编解码。进度与队员可成长数据参与校验，文案、立绘和派生属性不入档。
## 同一套字段规则用于准备写入和恢复读档，数值在边界处还原为明确的整数或实数。

const Rules = preload("res://core/rules.gd")
const PrivateSkills = preload("res://core/private_skills.gd")
const Fields = preload("res://persistence/fields.gd")
const PartyRestore = preload("res://persistence/party_restore.gd")
const Progress = preload("res://persistence/progress.gd")
const Possessions = preload("res://persistence/possessions.gd")
const Exploration = preload("res://persistence/exploration.gd")

var error := ""
var incompatible := false
var skill_notice := ""
var _db: Dictionary
var _formations := {}
var _required := {}


func _init(rules: Rules) -> void:
	_db = rules.db
	for formation in _db.FORMATIONS:
		if not formation.get("enemyOnly", false):
			_formations[formation.id] = true
	for branch in _db.MERIDIAN_TREE:
		for node in branch.nodes:
			if node.has("requireFlag"):
				_required[node.id] = node.requireFlag


static func pack(state: Dictionary) -> Dictionary:
	var record := state.duplicate()
	var party := []
	for actor in state.party:
		var member := {}
		for key in PartyRestore.SAVED_FIELDS:
			member[key] = actor[key]
		if actor.has("milestones"):
			member.milestones = actor.milestones
		party.append(member)
	record.party = party
	record.sha256 = JSON.stringify(record, "", true, true).sha256_text()
	return record


func unpack(record: Dictionary) -> Dictionary:
	skill_notice = ""
	var state := _read_fields(record)
	if state.is_empty():
		return {}
	var checksum = record.get("sha256")
	# v3 的探索记录与朝向分批加入。仅校验时沿用原快照的字段集合，
	# 不改写校验后的运行状态，也不容许已签名的字段被删改。
	var signed_state := state.duplicate()
	if not record.has("exploration"):
		signed_state.erase("exploration")
	if not record.playerPos.has("facing"):
		signed_state.playerPos = state.playerPos.duplicate()
		signed_state.playerPos.erase("facing")
	if not checksum is String or checksum != pack(signed_state).sha256:
		error = "存档内容不完整或已损坏。"
		return {}
	# 保留原卷的全部招位参与核对，只有通过后才调整本次恢复出的队员副本。
	return _check_ownership(state, true)


func normalize(source: Dictionary) -> Dictionary:
	return _check_ownership(_read_fields(source), false)


func _read_fields(source: Dictionary) -> Dictionary:
	error = ""
	incompatible = false
	var version = source.get("version")
	if typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT:
		error = "存档缺少有效的版本号。"
		return {}
	if version != Rules.VERSION:
		incompatible = true
		error = "此卷与当前版本不相符。"
		return {}
	var fields := Fields.new()
	var state := {"version": Rules.VERSION}
	state.exp = fields.integer(source.get("exp"), 0, Limits.QUANTITY, "修为")
	state.silver = fields.integer(source.get("silver"), 0, Limits.QUANTITY, "银钱")
	state.exploration = Exploration.read(source.get("exploration", {}), _db.MAPS, fields)
	Possessions.new(_db, fields).restore(source, state)
	state.party = PartyRestore.new(_db, fields).read(source.get("party"))
	if fields.error.is_empty():
		Progress.new(_db, fields).restore(source, state)
	if fields.error.is_empty():
		Possessions.check_stock(state, fields)
		Possessions.check_evidence(state, fields)
	if fields.error.is_empty():
		_learning(source, state, fields)
	error = fields.error
	return state if error.is_empty() else {}


## 早先的版本把专属绝技列入全队招册。只纠正误装者，保留招式重数、修为和原顺序。
## 正常存盘走严格路径，避免悄悄修正快照而在当前游戏中继续携带错误招式。
func _check_ownership(state: Dictionary, reading: bool) -> Dictionary:
	if state.is_empty():
		return {}
	var changes := PackedStringArray()
	var restored := false
	for actor in state.party:
		var kept := []
		for id in actor.equippedSkills:
			if PrivateSkills.can_carry(id, actor.id):
				kept.append(id)
			elif not reading:
				error = "队友携带了他人的独门绝技。"
				return {}
			else:
				var owner: String = _db.CHARACTER_TEMPLATES[PrivateSkills.EXCLUSIVE[id]].name
				var note := "【%s】为%s独门绝技。" % [_db.SKILLS[id].name, owner]
				if note not in changes:
					changes.append(note)
		if kept.size() == actor.equippedSkills.size():
			continue
		if kept.is_empty():
			var native := PrivateSkills.available(state, _db.CHARACTER_TEMPLATES[actor.id])
			if native.is_empty():
				error = "队友缺少可携带的外功。"
				return {}
			kept.append(native.front())
			restored = true
		actor.equippedSkills = kept
	if not changes.is_empty():
		skill_notice = "".join(changes) + "其他同伴已卸下此招，修习重数保留。"
		if restored:
			skill_notice += "没有招式的同伴已换回随身武学。"
	return state


func _learning(source: Dictionary, state: Dictionary, fields: Fields) -> void:
	state.unlockedSkills = fields.ids(source.get("unlockedSkills"), _db.SKILLS, "外功")
	state.unlockedNeigong = fields.ids(source.get("unlockedNeigong"), _db.NEIGONG, "内功")
	state.unlockedFormations = fields.ids(source.get("unlockedFormations"), _formations, "阵法")
	if state.unlockedSkills.is_empty() or state.unlockedNeigong.is_empty() or state.unlockedFormations.is_empty():
		fields.reject("所学外功、内功或阵图记录缺失。")
		return
	var ranks := fields.record(source.get("skillLevels"), "武学重数")
	state.skillLevels = {}
	for id in state.unlockedSkills:
		state.skillLevels[id] = fields.integer(ranks.get(id), 1, _db.SKILL_MAX_LEVEL, "武学重数")
	# 随身招式的精进独立于全队传授。助战者暂别后也保留修习结果。
	for origin in _db.CHARACTER_TEMPLATES.values():
		for id in origin.equippedSkills:
			if ranks.has(id) and not state.skillLevels.has(id):
				state.skillLevels[id] = fields.integer(ranks[id], 1, _db.SKILL_MAX_LEVEL, "随身武学重数")
	for actor in state.party:
		var template: Dictionary = _db.CHARACTER_TEMPLATES[actor.id]
		for node in actor.meridians:
			if _required.has(node) and not state.worldFlags.get(_required[node], false):
				fields.reject("队友的奇经修习与历练不符。")
				return
		if actor.neigong != template.neigong and actor.neigong not in state.unlockedNeigong:
			fields.reject("队友主修的内功尚未习得。")
		var personal := PrivateSkills.available(state, template)
		for id in actor.equippedSkills:
			if id not in personal and id not in state.unlockedSkills:
				fields.reject("队友携带了尚未习得的外功。")
