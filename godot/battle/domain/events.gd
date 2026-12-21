extends RefCounted
## 一次命令的表现事件批次。消费后立即清空；演出层不会引用可变的战斗对象。

var pending: Array[Dictionary] = []


func take() -> Array[Dictionary]:
	var batch := pending
	pending = []
	return batch


func message(kind: String, text: String, tone := "text", brief := "") -> void:
	pending.append({"kind": kind, "text": text, "tone": tone, "brief": brief})


func float_text(unit: Dictionary, text: String, tone: String, flash := false) -> void:
	pending.append({
		"kind": "float", "text": text, "tone": tone, "flash": flash,
		"unit_id": unit.id, "unit_name": unit.name, "side": unit.side, "point": Vector2i(unit.col, unit.row)
	})


func remember(unit: Dictionary) -> void:
	pending.append({"kind": "placement", "id": unit.id, "row": unit.row, "col": unit.col})


func cast(skill: Dictionary, aim: Vector2i, points: Array) -> void:
	pending.append({"kind": "cast", "skill": skill, "aim": aim, "points": points})


## 被动反应以已发生的动作和实际人物为准，演出层无需解析战报文字。
func reaction(unit: Dictionary, effect: String) -> void:
	pending.append({"kind": "reaction", "target": unit.id, "effect": effect})


func impact(caster: Dictionary, target: Dictionary, skill: Dictionary, loss: int, absorbed: int) -> void:
	pending.append({"kind": "impact", "source": caster.id, "target": target.id,
		"skill": skill.id, "loss": loss, "absorbed": absorbed})


func recovery(target: Dictionary, resource: String, amount: int) -> void:
	if amount > 0:
		pending.append({"kind": "recovery", "target": target.id,
			"side": target.side, "resource": resource, "amount": amount})


func formation_loss(side: String, previous_id: String) -> void:
	pending.append({"kind": "formation_loss", "side": side, "form": previous_id})
