extends RefCounted
## 只查看当前携带招式和实际可出阵的人。不窥探下一战，也不把特定配招当成必需条件。

const FormationMath = preload("res://core/formation_math.gd")
const ROLES := {
	"medical": "回春",
	"dual_shield": "护盾", "mech_shield": "护盾",
	"reflect_stance": "反震",
	"dispel_strike": "破法", "tactical_dispel": "破法",
	"ally_buff": "助威",
}


static func leader(actors: Array[Dictionary], project: Callable) -> Dictionary:
	var high := -1
	var title := ""
	for hero in actors:
		var stats: Dictionary = project.call(hero)
		var rating := int(stats.arts.formation)
		if rating > high:
			high = rating
			title = hero.name
	return {"name": title, "rating": high}


static func resonance(actors: Array[Dictionary], project: Callable, form: Dictionary, config: Dictionary) -> String:
	var captain := leader(actors, project)
	var effect := FormationMath.amplify(form, captain.rating, config)
	return "%s 阵法 %d　·　共鸣 %d%%" % [captain.name, captain.rating, effect.resonancePct]


static func roles(actors: Array[Dictionary], moves: Dictionary) -> PackedStringArray:
	var roles_in_use := {}
	for actor in actors:
		for id in actor.equippedSkills:
			var skill: Dictionary = moves[id]
			if ROLES.has(skill.scaling.mode):
				roles_in_use[ROLES[skill.scaling.mode]] = true
			# 反震可附在机关盾上，心法反震与命中补盾也能提供实体盾量。
			var mirror: Dictionary = skill.get("reflect", {})
			if not mirror.is_empty():
				roles_in_use["反震"] = true
			if mirror.get("flatShield", 0) > 0 or mirror.get("conShield", 0) > 0 or skill.get("onHitShield", 0) > 0:
				roles_in_use["护盾"] = true
			if skill.get("cleanse", false):
				roles_in_use["净化"] = true
			if skill.get("applyStatus", {}).get("type") == "stun":
				roles_in_use["封穴"] = true
			if skill.get("knockback", 0) > 0:
				roles_in_use["震退"] = true
	return PackedStringArray(roles_in_use.keys())


static func difference(current: PackedStringArray, previous: PackedStringArray) -> String:
	var changes := PackedStringArray()
	for name in current:
		if name not in previous:
			changes.append(name)
	return "、".join(changes)
