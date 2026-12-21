extends RefCounted
## 将同一拍的真实命中、恢复和战局变化整理成两句短报。完整原始事件仍交给战报与各自的浮字。
var _hits := 0
var _loss := 0
var _absorbed := 0
var _recovered := {"hp": 0, "shield": 0, "qi": 0}
var _beneficiary := ""
var _last: Dictionary = {}
var _headline: Dictionary = {}


func add(event: Dictionary) -> void:
	match event.kind:
		"impact":
			_hits += 1
			_loss += event.loss
			_absorbed += event.absorbed
		"recovery":
			if _beneficiary.is_empty():
				_beneficiary = event.side
			elif _beneficiary != event.side:
				_beneficiary = "both"
			_recovered[event.resource] += event.amount
		"float":
			_last = event
		"break":
			_headline = event
		"charge", "log":
			if not event.brief.is_empty():
				_headline = {"text": event.brief, "tone": event.tone}


func lines() -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	if _hits:
		var effect := "损血 %d" % _loss if _loss > 0 else "护盾尽抵"
		notes.append({"text": "命中 %d 人 · %s" % [_hits, effect], "tone": "text"})
		if _loss > 0 and _absorbed > 0:
			notes.append({"text": "耗盾 %d" % _absorbed, "tone": "gold"})
	var recovery := PackedStringArray()
	if _recovered.hp:
		recovery.append("回血 %d" % _recovered.hp)
	if _recovered.shield:
		recovery.append("添盾 %d" % _recovered.shield)
	if _recovered.qi:
		recovery.append("回气 %d" % _recovered.qi)
	# 反震回气与命中回气可能落在不同阵营。此时各自显示浮字，不把敌我恢复量相加。
	if not recovery.is_empty() and _beneficiary != "both" and notes.size() < 2:
		var camp := "我方" if _beneficiary == "player" else "对方"
		notes.append({"text": camp + "  " + "  ".join(recovery), "tone": "jade"})
	if notes.is_empty() and not _last.is_empty() and _headline.is_empty():
		var who: String = _last.unit_name.get_slice("（", 0)
		if who.contains("·"):
			who = who.get_slice("·", 1)
		notes.append({"text": "%s  %s" % [who, _last.text], "tone": _last.tone})
	if not _headline.is_empty():
		if notes.size() > 1:
			notes.resize(1)
		notes.append({"text": _headline.text, "tone": _headline.tone})
	return notes
