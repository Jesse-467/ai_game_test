extends RefCounted
## 江湖奇艺的数值投影。战斗专属的羁绊被动不提高场景检定，主修、经脉与穿戴照常生效。
## 医术和毒术分别取全队最高值，验毒器物取其中最优一件。

enum Finding { CLEAR, DOUBTFUL, REVEALED }


static func party(state: Dictionary, db: Dictionary, project: Callable) -> Dictionary:
	var rules: Dictionary = db.DINING.checks
	var crew: Array[Dictionary] = []
	var result := {"power": 0, "poison": 0, "medical": 0, "medical_points": 0,
			"tool": "", "bonus": 0, "expert": "", "expert_name": "", "doctor": "", "crew": crew}
	for hero in state.party:
		var training: Dictionary = hero.duplicate()
		training.erase("bond")
		var sheet: Dictionary = project.call(training)
		var poison: int = sheet.arts.get("poison", 0)
		var insight: int = sheet.attrs.get("int", 0)
		crew.append({"id": hero.id, "name": hero.name, "poison": poison, "insight": insight})
		if result.expert == "" or poison > result.poison:
			result.expert = hero.id
			result.expert_name = hero.name
			result.poison = poison
		var medical: int = sheet.arts.get("medical", 0)
		if medical > result.medical:
			result.medical = medical
			result.doctor = hero.name
		if rules.innateTools.has(hero.id):
			var innate: Dictionary = rules.innateTools[hero.id]
			_tool(result, innate.name, innate.bonus)
		for id in hero.get("equipment", {}).values():
			if id != null and db.EQUIPMENT.has(id):
				var gear: Dictionary = db.EQUIPMENT[id]
				_tool(result, gear.name, gear.stats.get("detectBonus", 0))
	result.medical_points = _points(result.medical, rules.medicalPct)
	result.power = result.poison + result.medical_points + result.bonus
	return result


static func _tool(result: Dictionary, label: String, bonus: int) -> void:
	if bonus > result.bonus:
		result.tool = label
		result.bonus = bonus


static func finding(power: int, threshold: int, window: int) -> Finding:
	if threshold <= 0:
		return Finding.CLEAR
	if power >= threshold:
		return Finding.REVEALED
	if power >= threshold - window:
		return Finding.DOUBTFUL
	return Finding.CLEAR


static func skill_score(actor: Dictionary, item: Dictionary, rules: Dictionary) -> int:
	return (int(item.concealment) + _points(actor.poison, rules.poisonPct)
			+ _points(actor.insight, rules.insightPct))


static func opposition(dish: Dictionary, db: Dictionary) -> int:
	if dish.has("opposition"):
		return int(dish.opposition)
	var poison := 0
	var medical := 0
	for id in dish.get("encounters", {}):
		for enemy in db.ENCOUNTERS.get(id, {}).get("enemies", []):
			var arts: Dictionary = enemy.get("arts", {})
			poison = maxi(poison, arts.get("poison", 0))
			medical = maxi(medical, arts.get("medical", 0))
	return poison + _points(medical, db.DINING.checks.medicalPct)


static func _points(value: int, percent: int) -> int:
	return floori(value * percent / 100.0)
