extends RefCounted
## 纯存档变更。战斗给出成长报告，剧情决定何时结算与保存。
## 特别注意，招募发生在结算前，演武临时助阵者则不得写入常驻队伍。

const Attributes = preload("res://core/attributes.gd")
const PrivateSkills = preload("res://core/private_skills.gd")
const AUTO_EQUIP := {"medical": "su_qingyi", "spear": "zhao_yun"}
const SKILL_SLOTS := 4
const MAX_AFFINITY := 100


static func member(party: Array, member_id: String) -> Dictionary:
	for person in party:
		if person.id == member_id:
			return person
	return {}


static func recruit(state: Dictionary, db: Dictionary, member_id: String, skills: Array) -> void:
	var template: Dictionary = db.CHARACTER_TEMPLATES[member_id]
	# 入册跟随人物的本门内功。共修同门或重入招募时只登记一次，不改变任何人的主修。
	learn_neigong(state, template.neigong)
	if not member(state.party, member_id).is_empty():
		return
	state.party.append(template.duplicate(true))
	for skill_id in skills:
		learn(state, skill_id)


static func learn_neigong(state: Dictionary, id: String) -> void:
	if id not in state.unlockedNeigong:
		state.unlockedNeigong.append(id)


static func depart(state: Dictionary, member_id: String) -> void:
	var person := member(state.party, member_id)
	if person.is_empty():
		return
	var equipment: Dictionary = person.get("equipment", {})
	for slot in Attributes.SLOTS:
		if equipment.get(slot):
			state.inventory.append(equipment[slot])
			equipment[slot] = null
	state.party.erase(person)
	if state.has("lineup"):
		state.lineup.erase(member_id)


static func bond(person: Dictionary, amount: int) -> void:
	if not person.is_empty():
		person.affinity = mini(MAX_AFFINITY, int(person.affinity) + amount)


static func bond_all(state: Dictionary, amount: int) -> void:
	for person in state.party:
		bond(person, amount)


static func formation_all(state: Dictionary, amount: int) -> void:
	for person in state.party:
		person.arts.formation += amount


## 初次领悟才可自动装备，不覆盖玩家已精进的重数，不挤掉已携带的招式。
static func learn(state: Dictionary, skill_id: String, equip_to: String = "") -> void:
	if state.unlockedSkills.has(skill_id):
		return
	state.unlockedSkills.append(skill_id)
	# 随身招式可能已由原持有人修习。传授给全队时，保留现有重数。
	if not state.skillLevels.has(skill_id):
		state.skillLevels[skill_id] = 1
	if equip_to.is_empty():
		return
	var person := member(state.party, equip_to)
	if person.is_empty():
		person = state.party[0]
	if not PrivateSkills.can_carry(skill_id, person.id):
		return
	var equipped: Array = person.equippedSkills
	if equipped.size() < SKILL_SLOTS and not equipped.has(skill_id):
		equipped.append(skill_id)


static func victory(state: Dictionary, db: Dictionary, encounter: Dictionary, growth: Array,
		deployed: Array = []) -> void:
	grant(state, db, encounter.get("rewards", {}))
	var fighters: Array = state.party
	if not deployed.is_empty():
		fighters = state.party.filter(func(person: Dictionary) -> bool: return person.id in deployed)
	_restore_seats(fighters, encounter.get("joiningSeats", {}))
	_apply_growth(fighters, growth)


## 临时助阵者开战时用模板副本。若这一胜让其正式同行，只接回布阵时玩家手动指定的位置。
## 战中推拉、击退及未招募的来客都不得改写名册。
static func _restore_seats(fighters: Array, seats: Dictionary) -> void:
	for actor in fighters:
		if not seats.has(actor.id):
			continue
		var pos: Dictionary = seats[actor.id]
		var row := int(pos.get("row", -1))
		var col := int(pos.get("col", -1))
		if 0 <= row and row < 3 and 0 <= col and col < 3:
			actor.defaultPos = {"row": row, "col": col}


static func battle_exp(state: Dictionary, loot: Dictionary) -> int:
	var amount := int(loot.get("exp", 0))
	return roundi(amount * 1.15) if state.worldFlags.get("FLAG_T4_CLEAR_MIND", false) else amount


static func grant(state: Dictionary, db: Dictionary, loot: Dictionary) -> void:
	state.exp += int(loot.get("exp", 0))
	state.silver += int(loot.get("silver", 0))
	if loot.has("unlockSkill"):
		var skill: Dictionary = db.SKILLS[loot.unlockSkill]
		learn(state, skill.id, AUTO_EQUIP.get(skill.weaponType, "protagonist"))
	if loot.has("unlockNeigong"):
		learn_neigong(state, loot.unlockNeigong)
	if loot.has("unlockFormation") and not state.unlockedFormations.has(loot.unlockFormation):
		state.unlockedFormations.append(loot.unlockFormation)
	if loot.has("dropEquip") and db.EQUIPMENT.has(loot.dropEquip):
		state.inventory.append(loot.dropEquip)


static func _apply_growth(party: Array, growth: Array) -> void:
	for entry in growth:
		var person := member(party, entry.charId)
		if person.is_empty():
			continue
		var category: String = entry.cat
		if category in Attributes.WEAPONS:
			person.weapons[category] = int(person.weapons.get(category, 0)) + 1
		elif category in Attributes.ARTS:
			person.arts[category] = int(person.arts.get(category, 0)) + 1
	for person in party:
		bond(person, 3)
