extends RefCounted
## 人物列传按确实发生过的经历展开。临时助战、同行名册、出阵名册互相独立。
## 已离队角色只读剧情留下的记录，不能将模板初值误当成玩家练出的数值。
const Lineup = preload("res://menus/domain/lineup.gd")
const PrivateSkills = preload("res://core/private_skills.gd")
const ShiReturn = preload("res://story/shi_return.gd")

var _db: Dictionary


func _init(db: Dictionary) -> void:
	_db = db


func archive(state: Dictionary) -> Array[Dictionary]:
	var present := {}
	for hero in state.party:
		present[hero.id] = hero
	var visible := {}
	for record in _db.ROSTER_ARCHIVE:
		if present.has(record.actor) or _known(state.worldFlags, record):
			var key: String = record.name if record.actor.is_empty() else record.actor
			visible[key] = record
	var order := Lineup.ids(state)
	var entries: Array[Dictionary] = []
	for id in order:
		entries.append(_active(present[id], visible, order, state))
	for hero in state.party:
		if hero.id not in order:
			entries.append(_active(hero, visible, order, state))
	for record in visible.values():
		if present.has(record.actor) or visible.has(record.get("supersededBy", "")):
			continue
		entries.append(_entry(record, {}, order, state))
	return entries


func _active(hero: Dictionary, records: Dictionary, order: Array[String], state: Dictionary) -> Dictionary:
	# 只要真实加入名册，新增队友就应立即可见，即使列传资料稍后才补。
	var record: Dictionary = records.get(hero.id, {})
	if record.is_empty():
		record = {
			"actor": hero.id, "name": hero.name, "type": "同行",
			"window": hero.get("title", ""), "role": hero.role, "note": hero.get("bio", "")
		}
	return _entry(record, hero, order, state)


static func _known(flags: Dictionary, record: Dictionary) -> bool:
	for marker in record.get("flags", []):
		if flags.get(marker, false):
			return true
	return false


func _entry(source: Dictionary, hero: Dictionary, order: Array[String], state: Dictionary) -> Dictionary:
	var record := source.duplicate()
	var places := PackedStringArray([record.window])
	# 再次相逢时，履历保留走过的地方，正文只用当前已经知晓的最新说法。
	for change in source.get("memories", []):
		# 有些分支用同一个开关保存两种选择，旧档缺项时不能推断玩家选了哪一条。
		if state.worldFlags.has(change.flag) and state.worldFlags[change.flag] == change.get("value", true):
			record.merge(change, true)
			if change.has("window") and change.window not in places:
				places.append(change.window)
	var companion := not hero.is_empty()
	var status: String = record.type
	var details: String = record.role
	if companion:
		var rank := order.find(hero.id)
		status = "同行 · 出阵 %d" % (rank + 1) if rank >= 0 else "同行 · 候阵"
		details += "　·　羁绊 %d" % hero.affinity
		if hero.id == "shi_a_perm":
			details += _old_journey(state)
	elif record.actor == "shi_a":
		status = "武馆重逢" if state.worldFlags.get("FLAG_T4_WANGYUE_TAUGHT", false) else "暂别"
		details += _old_journey(state)
	elif record.actor == "zhao_yun" and state.worldFlags.get("FLAG_T6_ZHAOYUN_LEFT", false):
		var data: Dictionary = state.get("storyData", {})
		if data.has("zhao_oath_affinity"):
			details += "　·　临别羁绊 %d" % data.zhao_oath_affinity
	return {
		"person": hero if companion else {"id": record.get("face", record.actor)},
		"name": record.name, "status": status, "place": "　/　".join(places),
		"detail": details, "note": record.note, "companion": companion
	}


func _old_journey(state: Dictionary) -> String:
	var data: Dictionary = state.get("storyData", {})
	var parts := PackedStringArray()
	if data.has(ShiReturn.BOND):
		parts.append("雪夜羁绊增长 +%d" % data[ShiReturn.BOND])
	var rank := PrivateSkills.shi_early_rank(state)
	if rank > 1:
		parts.append("%s %d 重" % [_db.SKILLS[PrivateSkills.SHI_EARLY_ART].name, rank])
	var points := PackedStringArray()
	for branch in _db.MERIDIAN_TREE:
		for point in branch.nodes:
			if data.get(ShiReturn.POINT + point.id, 0) > 0:
				points.append(point.name)
	if not points.is_empty():
		parts.append("雪夜自修　" + "、".join(points))
	return "" if parts.is_empty() else "\n" + "　·　".join(parts)
