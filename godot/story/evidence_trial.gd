extends RefCounted
## 举证共用流程。失误保留题号和提示，答对后才记录进度。
## 断档重进时，当前轮辩词和反驳均可独立恢复；无需重演追踪或战斗。

const Flow = preload("res://story/story_flow.gd")
const Trials = preload("res://story/content/trials.gd")
const Evidence = preload("res://story/evidence.gd")

var _flow: Flow
var _script: Dictionary
var _completed: Callable


func _init(flow: Flow, script: Dictionary, completed: Callable) -> void:
	_flow = flow
	_script = script
	_completed = completed


func start() -> void:
	_open(0)


func _key(index: int, reply: bool = false) -> String:
	return _script.prefix + ("answer_" if reply else "claim_") + str(index)


func _hint_key(index: int) -> String:
	return _script.prefix + "hint_" + str(index)


func _open(index: int) -> void:
	_flow.save(_key(index))
	_ask(index)


func _ask(index: int) -> void:
	var row: Dictionary = _script.rounds[index]
	var scene := {"id": _script.id, "part": "CLAIM_%d" % (index + 1), "lines": [row.claim]}
	_flow.present(scene, _script.cards, _submit.bind(index))


func _submit(evidence: String, index: int) -> void:
	if _flow.pending != _key(index):
		return
	var row: Dictionary = _script.rounds[index]
	if evidence not in row.accept:
		_flow.mark(_script.mistake)
		_flow.save(_hint_key(index))
		_hint(index)
		return
	_flow.save(_key(index, true))
	_reply(index)


func _hint(index: int) -> void:
	var row: Dictionary = _script.rounds[index]
	var retry := {"id": _script.id, "part": "HINT_%d" % (index + 1), "lines": [_script.rebuttal, row.hint]}
	_flow.talk(retry, _reopen.bind(index))


func _reopen(index: int) -> void:
	if _flow.pending == _hint_key(index):
		_open(index)


func _reply(index: int) -> void:
	var row: Dictionary = _script.rounds[index]
	var boots := Trials.BOOTS if _flow.has_flag("CLUE_GZ_BOOT") else Trials.NO_BOOTS
	var reply: Array = row.reply.duplicate()
	reply.append("SFX_EVIDENCE_BREAK")
	var scene := {
		"id": _script.id, "part": "PROOF_%d" % (index + 1), "lines": [reply],
		"stage_key": "%s.correct%d" % [_script.id, index + 1],
	}
	if _script.id == "T1_S11" and index == 0 and _flow.has_flag("CLUE_MOHENG_CRAFT_KNOWN"):
		scene.lines.append(["t1_moheng", "抚掌", "递扳手那会儿，你亲眼瞧过老子的三齿铜簧。这回可有人替我作证了！"])
	var details := {"boots": boots}
	if _script.id == "T1_S21" and index == 2:
		details.link = _priest_link()
	_flow.talk(scene, _advance.bind(index), details)


## 军情和秘笺可以择一取得。反驳只援引此时手中确有的凭据，重读本轮时也一样。
func _priest_link() -> String:
	var letter := Evidence.owns(_flow.state, "ev_gz_zuofeng_letter")
	var report := Evidence.owns(_flow.state, "ev_gz_zhoucang_intel")
	if letter and report:
		return "左丰在北军构陷卢植，你们这批从颍川派到张梁身边的大祭酒又在黄巾里放毒纵火——"
	if letter:
		return "这张秘笺上写着，左丰奏撤卢公，颍川密档便可南移。你们在广宗放毒纵火，正好替他们遮掩！"
	return "林中有人亲口说过，张梁身边督战的祭酒都是从颍川派来的生面孔。你还敢自称冀州乡人？"


func _advance(index: int) -> void:
	if _flow.pending != _key(index, true):
		return
	if index + 1 < _script.rounds.size():
		_open(index + 1)
	else:
		_completed.call(not _flow.has_flag(_script.mistake))


func resume_pending() -> bool:
	if not _flow.pending.begins_with(_script.prefix):
		return false
	for index in _script.rounds.size():
		if _flow.pending == _key(index):
			_ask(index)
			return true
		if _flow.pending == _hint_key(index):
			_hint(index)
			return true
		if _flow.pending == _key(index, true):
			_reply(index)
			return true
	return false
