extends RefCounted
## 武学重数由全队共享，携带的招式、主修和通脉进度则归个人。
## 每次落笔都从当前队伍和数值表重新核对条件，避免快速点击重复扣费。

const Outcome = preload("res://menus/domain/outcome.gd")
const Party = preload("res://menus/domain/party.gd")
const Limits = preload("res://core/limits.gd")
const PrivateSkills = preload("res://core/private_skills.gd")
const MAX_EQUIPPED := Limits.EQUIPPED_SKILLS

var _db: Dictionary


func _init(catalog: Dictionary) -> void:
	_db = catalog


func level(state: Dictionary, skill_id: String) -> int:
	return clampi(int(state.skillLevels.get(skill_id, 1)), 1, _db.get("SKILL_MAX_LEVEL", 5))


func next_price(state: Dictionary, skill_id: String) -> int:
	var current := level(state, skill_id)
	if current >= _db.get("SKILL_MAX_LEVEL", 5):
		return 0
	return int(_db.SKILL_LEVEL_COSTS.get(str(current), 0))


func has_recovery(hero: Dictionary) -> bool:
	return recovers_qi(hero.equippedSkills)


func recovers_qi(loadout: Array) -> bool:
	for id in loadout:
		var move: Dictionary = _db.SKILLS.get(id, {})
		if move.get("cost", 1) == 0 and move.get("qiGain", 0) > 0:
			return true
	return false


## 私藏招式来自人物模板与曾经精进的旧技。即便一度卸下，也仍可由原主人修习和装回。
func repertoire(state: Dictionary, hero_id: String) -> Array[String]:
	var result: Array[String] = []
	var native := PrivateSkills.available(state, _db.CHARACTER_TEMPLATES.get(hero_id, {}))
	for pool in [state.unlockedSkills, native]:
		for id in pool:
			if _db.SKILLS.has(id) and id not in result and PrivateSkills.can_carry(id, hero_id):
				result.append(id)
	return result


static func personal(state: Dictionary, skill_id: String) -> bool:
	return skill_id in PrivateSkills.EXCLUSIVE or skill_id not in state.unlockedSkills


## 筛选只看当前人物能修习的招式，携带页还原战场快捷键顺序。
func sections(state: Dictionary, hero: Dictionary) -> Dictionary:
	var learned := repertoire(state, hero.id)
	var groups := {"all": learned, "ready": [], "offense": [], "support": [], "gain": [], "private": [], "study": []}
	for id in hero.equippedSkills:
		if id in learned:
			groups.ready.append(id)
	for id in learned:
		var skill: Dictionary = _db.SKILLS[id]
		if skill.targetSide == "enemy":
			groups.offense.append(id)
		else:
			groups.support.append(id)
		if skill.cost == 0 and skill.qiGain > 0:
			groups.gain.append(id)
		if personal(state, id):
			groups["private"].append(id)
		var price := next_price(state, id)
		if price > 0 and state.exp >= price:
			groups.study.append(id)
	return groups


func equip_skill(state: Dictionary, hero_id: String, skill_id: String, wear: bool) -> Outcome:
	var hero := Party.find(state, hero_id)
	if hero.is_empty() or skill_id not in repertoire(state, hero_id):
		return Outcome.new()
	var loadout: Array = hero.equippedSkills
	if wear == loadout.has(skill_id):
		return Outcome.new()
	if wear:
		if loadout.size() >= MAX_EQUIPPED:
			return Outcome.new(false, "每人至多携带四门外功，请先卸下一门。")
		loadout.append(skill_id)
	else:
		if loadout.size() <= 1:
			return Outcome.new(false, "至少需保留一门外功招式。")
		loadout.erase(skill_id)
	var verb := "带上" if wear else "卸下"
	return Outcome.new(true, "%s%s【%s】。" % [hero.name, verb, _db.SKILLS[skill_id].name], "click")


## 招位下标就是战斗快捷键。移动已携带的招式时对调，满栏添新招时只改指定的一位。
static func arranged(current: Array, id: String, slot: int) -> Array:
	if slot < 0 or slot >= current.size() or current.size() > MAX_EQUIPPED or current[slot] == id:
		return []
	var source := current.find(id)
	if source < 0 and current.size() != MAX_EQUIPPED:
		return []
	var next := current.duplicate()
	if source >= 0:
		next[source] = current[slot]
	next[slot] = id
	return next


func arrange(state: Dictionary, hero_id: String, id: String, slot: int, expected: Array) -> Outcome:
	var hero := Party.find(state, hero_id)
	if hero.is_empty() or hero.equippedSkills != expected or id not in repertoire(state, hero_id):
		return Outcome.new()
	var next := arranged(hero.equippedSkills, id, slot)
	if next.is_empty():
		return Outcome.new()
	hero.equippedSkills = next
	var notice := "%s的第 %d 招已改为【%s】。" % [hero.name, slot + 1, _db.SKILLS[id].name]
	return Outcome.new(true, notice, "click")


func deepen(state: Dictionary, hero_id: String, skill_id: String, expected_level: int) -> Outcome:
	if Party.find(state, hero_id).is_empty() or skill_id not in repertoire(state, hero_id):
		return Outcome.new()
	if level(state, skill_id) != expected_level:
		return Outcome.new()
	var amount := next_price(state, skill_id)
	if amount <= 0:
		return Outcome.new()
	if state.exp < amount:
		return _lacking_exp(amount)
	state.exp -= amount
	state.skillLevels[skill_id] = expected_level + 1
	var name: String = _db.SKILLS[skill_id].name
	return Outcome.new(true, "【%s】突破至 %d 重！" % [name, expected_level + 1], "levelUp")


func cultivate(state: Dictionary, hero_id: String, id: String) -> Outcome:
	var hero := Party.find(state, hero_id)
	if not _db.NEIGONG.has(id) or id not in state.unlockedNeigong or hero.is_empty():
		return Outcome.new()
	if hero.neigong == id:
		return Outcome.new()
	hero.neigong = id
	return Outcome.new(true, "%s 已主修【%s】" % [hero.name, _db.NEIGONG[id].name], "arrayActivate")


func open_point(state: Dictionary, hero_id: String, id: String) -> Outcome:
	var hero := Party.find(state, hero_id)
	if hero.is_empty() or id in hero.meridians:
		return Outcome.new()
	for branch in _db.MERIDIAN_TREE:
		var previous := ""
		for point in branch.nodes:
			if not visible_point(state, point):
				break
			if point.id == id:
				if not previous.is_empty() and previous not in hero.meridians:
					return Outcome.new(false, "需先打通本脉前一处穴位。")
				return _unlock(state, hero, point)
			previous = point.id
	return Outcome.new()


static func visible_point(state: Dictionary, point: Dictionary) -> bool:
	var flag: String = point.get("requireFlag", "")
	return flag.is_empty() or state.worldFlags.get(flag, false)


func _unlock(state: Dictionary, hero: Dictionary, point: Dictionary) -> Outcome:
	if state.exp < point.cost:
		return _lacking_exp(point.cost)
	state.exp -= point.cost
	hero.meridians.append(point.id)
	var text := "%s 打通【%s】穴！%s" % [hero.name, point.name, point.bonusText]
	return Outcome.new(true, text, "levelUp")


func _lacking_exp(amount: int) -> Outcome:
	return Outcome.new(false, "修为不足，需 %d 点。" % amount)
