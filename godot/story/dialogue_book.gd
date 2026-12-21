extends RefCounted
## 只组装台本与人物资料。每次生成独立的步骤数组，绝不把界面回调放入存档或人物模板。

const ScriptCues = preload("res://direction/metadata.gd")
const Evidence = preload("res://story/evidence.gd")

const TITLES := {
	"ambush_scout": "太平道眼线",
	"e_scout_2": "被裹挟的冀州农夫",
	"xuanfu_boss": "太平道毒术暗使",
	"t1_zhangliang": "太平道三公",
	"gy_1": "涿郡豪杰",
	"zf_1": "涿郡豪杰",
	"c_3": "黄巾先遣",
	"t1_injured_elder": "真定村长",
	"t1_atie": "被迫扛粮的乡民",
	"t1_liubei": "涿郡义勇",
	"t1_priest": "奇门阵中枢",
}
const NAMES := {
	"ambush_scout": "黄巾暗桩头目",
	"young_peasant": "年轻流民兵",
	"e_scout_2": "王二牛",
	"c_3": "黄巾先锋校尉",
	"t1_injured_elder": "周伯",
	"t1_atie": "阿铁",
	"t1_priest": "太平道大祭酒",
	"t1_liubei": "刘备（玄德）",
	"dark_envoy": "暗司密使",
}
const EXTRAS := {
	"narrator": {"name": "旁白", "title": ""},
	"academy_tutor": {"name": "学舍先生", "title": "燕台学舍"},
	"yellow_gate_clerk": {"name": "黄门小吏", "title": "左丰亲随"},
	"cs_farmer": {"name": "常山农夫", "title": "种麦人"},
	"young_soldier": {"name": "狗剩", "title": "北军伤兵"},
	"report_scout": {"name": "传令兵", "title": "北军斥候"},
	"eunuch_guard": {"name": "王校尉", "title": "北军老将"},
	"zhang_mazi": {"name": "张麻子", "title": "常山地痞"},
	"road_scout": {"name": "黄巾斥候", "title": "开路探子"},
	"team": {"name": "林昭一行", "title": "燕赵游侠"},
}
const ALIASES := {"young_peasant": "e_scout_2", "dark_envoy": "t1_priest"}

var _speakers: Dictionary


func _init(db: Dictionary) -> void:
	_speakers = db.CHARACTER_TEMPLATES.duplicate()
	_speakers.merge(EXTRAS)
	_speakers.merge(Evidence.speakers())
	for location in db.MAPS.values():
		for actor in location.npcs:
			_speakers[actor.id] = actor
	for encounter in db.ENCOUNTERS.values():
		for opponent in encounter.enemies:
			if not _speakers.has(opponent.id):
				_speakers[opponent.id] = opponent


func steps(scene: Dictionary, values: Dictionary = {}, first_beat: int = 0) -> Array:
	var result: Array = []
	# 同一段内全部发言人按初次发言顺序登记，以便同席赴宴或审讯。仅随对白存活。
	var company := {}
	for beat in range(first_beat, scene.lines.size()):
		var line: Array = scene.lines[beat]
		var role := String(line[0]).format(values)
		var speaker_id: String = ALIASES.get(role, role)
		var actor: Dictionary = _speakers[speaker_id]
		# 台前尚未通名、后来改任官职时，只换本场题签。分镜、立绘仍取同一实际演员。
		var caption: Dictionary = scene.get("captions", {}).get(role, {})
		var step := {
			"scene_id": scene.id,
			"scene_part": scene.part,
			"beat": beat,
			"branch": values.get("branch", ""),
			"encounter_id": scene.get("encounter", ""),
			"prelude_ms": scene.get("prelude_ms", 0) if beat == 0 else 0,
			"cue": line[3] if line.size() > 3 else "",
			"id": speaker_id,
			"name": caption.get("name", NAMES.get(role, actor.name)),
			"title": caption.get("title", TITLES.get(speaker_id, actor.get("title", ""))),
			"palette": actor.get("palette", {}),
			"spriteStyle": actor.get("spriteStyle", "swordsman"),
			"isBoss": actor.get("isBoss", false),
			"mood": String(line[1]).format(values),
			"text": String(line[2]).format(values),
			"choices": [],
		}
		if scene.id.left(2) not in ["T0", "T1"] and actor.has("skin"):
			step.skin = actor.skin
		if scene.id.left(2) not in ["T0", "T1"]:
			company[speaker_id] = actor.get("skin", "")
			step.stage_cast = company
		if beat == 0 and scene.has("stage_key"):
			step.stage_key = scene.stage_key
		if line.size() > 4:
			step.director = line[4]
		ScriptCues.extract(step)
		result.append(step)
	return result


## 只有末句可以做决定。末尾省略的动作表示暂不应允，关掉对话即可离开。
func choice_steps(scene: Dictionary, actions: Array, values: Dictionary = {}, question_only: bool = false) -> Array:
	# 重问时仍用原拍号，既不重演上一题的成功特效，也不会错配本句的动作。
	var first := int(scene.lines.size()) - 1 if question_only else 0
	var result := steps(scene, values, first)
	var labels: Array = scene.choices
	var last: Dictionary = result.back()
	for index in labels.size():
		var action: Callable = actions[index] if index < actions.size() else _stay
		last.choices.append({"label": String(labels[index]).format(values), "action": action})
	return result


func _stay() -> void:
	pass
