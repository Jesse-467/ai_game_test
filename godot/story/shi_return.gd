extends RefCounted
## 史阿先在涿郡助阵，五年后用独立的洛阳模板同行。
## 只记玩家在雪夜练成的穴位和羁绊增量，装备与临时面板仍随原身离队。
const Rewards = preload("res://story/rewards.gd")
const BOND := "shi_a_bond_gain"
const POINT := "shi_a_opened_"


static func remember(state: Dictionary, db: Dictionary) -> void:
	var actor := Rewards.member(state.party, "shi_a")
	if actor.is_empty():
		return
	var origin: Dictionary = db.CHARACTER_TEMPLATES.shi_a
	var data: Dictionary = state.get("storyData", {})
	var gain := int(actor.affinity) - int(origin.affinity)
	if gain > 0:
		data[BOND] = gain
	for id in actor.meridians:
		if id not in origin.meridians:
			data[POINT + id] = 1
	if not data.is_empty():
		state.storyData = data


static func restore(state: Dictionary, db: Dictionary) -> void:
	var actor := Rewards.member(state.party, "shi_a_perm")
	var data: Dictionary = state.get("storyData", {})
	if actor.is_empty() or data.is_empty():
		return
	if data.has(BOND):
		Rewards.bond(actor, clampi(int(data[BOND]), 0, Rewards.MAX_AFFINITY))
		data.erase(BOND)
	var innate: Array = db.CHARACTER_TEMPLATES.shi_a.meridians
	for branch in db.MERIDIAN_TREE:
		var previous: Array[String] = []
		for node in branch.nodes:
			if not String(node.get("requireFlag", "")).is_empty():
				break
			var id: String = node.id
			previous.append(id)
			if data.erase(POINT + id):
				# 雪夜自带命门。只有当时自行点过至阳，才一并补齐这个必要前置。
				for opened in previous:
					if opened not in actor.meridians:
						actor.meridians.append(opened)
				previous.clear()
			elif id not in innate:
				break
