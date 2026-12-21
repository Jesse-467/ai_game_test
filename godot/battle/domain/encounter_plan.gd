extends RefCounted
## 进入布阵前，按本场旗标生成一份只属于本次交锋的计划。
## 分档处理累计进度，独立路线处理哪一处已完成。战后不改写遭遇模板。

const OVERRIDES := ["subtitle", "enemyFormation", "enemySlots", "bonusOverride", "reinforcementRounds",
	"holdRounds", "hazard", "reinforcement"]


static func prepare(source: Dictionary, flags: Dictionary, tuning: Dictionary) -> Dictionary:
	var result := source.duplicate()
	result.rewards = source.get("rewards", {}).duplicate()
	result.fieldEffects = []
	result.dispatches = []
	# 提前接敌只改变本场指引。未开囚门时，战果不能越过石门说出室内情形。
	var early: Dictionary = source.get("earlyQuestNote", {})
	if not early.is_empty() and not flags.get(early.beforeFlag, false):
		result.questNote = early.text
	# 当季丹药在后续支线仍有效，不参与本场破局计数或分档叠加。
	var chapter: String = source.id.get_slice("_", 0).to_upper()
	for grant in tuning.get("chapterEffects", {}).get(chapter, []):
		if flags.get(grant.flag, false):
			_apply(result, grant)
	var recon: Dictionary = source.get("recon", {})
	if recon.is_empty():
		return result
	var keys: Array = []
	var needs: Dictionary = recon.get("requires", {})
	var count := 0
	for key in recon.get("flags", []):
		# 未救徐庶时没有徐庶上城布阵这一条。计数、实际生效和败退提示用同一组可行方案。
		if needs.has(key) and not flags.get(needs[key], false):
			continue
		keys.append(key)
		if flags.get(key, false):
			count += 1
	result.reconOptions = keys
	result.reconCount = count
	result.reconTotal = keys.size()
	result.reconTitle = "%s %d/%d" % [recon.label, count, keys.size()]
	if source.tier == "RECON_CHECK":
		if count == 0:
			var pressure: Dictionary = tuning.unprepared.duplicate()
			pressure.merge(recon.get("unprepared", {}), true)
			result.fieldEffects.append(pressure)
		elif count == 1 and result.reconTotal >= 3:
			# 半档独立取值，不继承零项专属的先手、气、初盾或单场覆盖。
			result.fieldEffects.append(tuning.partialUnprepared.duplicate())
	var levels: Array = recon.get("levels", [])
	if count < levels.size():
		_apply(result, levels[count])
	for branch in recon.get("routes", []):
		if branch.flag not in keys:
			continue
		var key := "done" if flags.get(branch.flag, false) else "missed"
		_apply(result, branch.get(key, {}))
	return result


static func _apply(plan: Dictionary, branch: Dictionary) -> void:
	for field in OVERRIDES:
		if branch.has(field):
			plan[field] = branch[field]
	plan.fieldEffects.append_array(branch.get("effects", []))
	if branch.has("dispatch"):
		plan.dispatches.append(branch.dispatch)
	if branch.has("replace"):
		var changed: Array = []
		for unit in plan.enemies:
			changed.append(branch.replace.get(unit.id, unit))
		plan.enemies = changed
