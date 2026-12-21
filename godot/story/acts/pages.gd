extends RefCounted
## 每个片段都有稳定的续演编号。持久层只存该编号，选择、说话人和回调随章节重新组装。
## 一次领取、选择和下一片段共用一次落盘，重读既不会重发奖励，也不会默选答案。
const Flow = preload("res://story/story_flow.gd")
const Evidence = preload("res://story/evidence.gd")

var _flow: Flow
var _entries := {}
var _revision := 0


func _init(flow: Flow) -> void:
	_flow = flow


func dispose() -> void:
	_revision += 1
	_entries.clear()
	_flow = null


func register(code: String, scene: Dictionary, next: Variant, options: Array, substitutions: Variant) -> void:
	_insert(code, {
		"scene": scene, "next": next, "options": options, "words": substitutions,
	})


func register_proof(code: String, scene: Dictionary, cards: Array, answers: Dictionary,
		miss: String, hint: String) -> void:
	# 校验目录关系，不能按眼下是否持有删去稍后才会取得的证物。
	var seen := {}
	for id in cards:
		if seen.has(id) or not Evidence.ITEMS.has(id):
			push_error("剧情片段 %s 的证物重复或未登记：%s" % [code, id])
			return
		seen[id] = true
	for answer in answers:
		if answer not in seen:
			push_error("剧情片段 %s 的答辩证物未列入候选：%s" % [code, answer])
			return
	_insert(code, {
		"scene": scene, "cards": cards, "answers": answers, "miss": miss, "hint": hint,
	})


## 片段编号同时也是读档锚点。一幕内的对白与举证共用命名空间，不允许后卷覆盖前卷。
func _insert(code: String, entry: Dictionary) -> void:
	if code.is_empty() or code.length() > 64 or not code.is_valid_ascii_identifier():
		push_error("剧情片段编号不能存档：%s · %s" % [entry.scene.id, code])
		return
	if _entries.has(code):
		push_error("剧情片段重复登记：%s（已有 %s，拒绝覆盖为 %s）" % [
			code, _entries[code].scene.id, entry.scene.id,
		])
		return
	_entries[code] = entry


func follow(target: Variant) -> void:
	if target is Callable:
		target.call()
	elif target is String and not target.is_empty():
		if not _entries.has(target):
			push_error("找不到剧情片段 %s" % target)
			_flow.save()
			return
		_flow.save(target)
		resume()
	else:
		_flow.save()


func resume() -> bool:
	var code := _flow.pending
	if not _entries.has(code):
		return false
	_revision += 1
	var entry: Dictionary = _entries[code]
	var scene: Dictionary = entry.scene
	if entry.has("cards"):
		_present(code, entry)
		return true
	var values: Dictionary = entry.words.call() if entry.words is Callable else entry.words
	if entry.options.is_empty():
		_flow.talk(scene, _accept.bind(code, _revision, entry.next), values)
	else:
		var actions := []
		for option in entry.options:
			actions.append(_accept.bind(code, _revision, option[1]))
		_flow.offer(scene, actions, values)
	return true


func _accept(code: String, revision: int, target: Variant) -> void:
	if revision != _revision or _flow == null or _flow.pending != code:
		return
	_revision += 1
	follow(target)


func _present(code: String, entry: Dictionary) -> void:
	for id in entry.answers:
		if id in entry.cards and Evidence.owns(_flow.state, id):
			_flow.present(entry.scene, entry.cards, _exhibit.bind(code, _revision))
			return
	# 可从现场返回补证。不能用隐藏正确选项后只剩错误答案的面板阻断探索。
	_flow.save()
	_flow.toast("手中还少一件能作准的物证，回去再查一查。")


func _exhibit(card: String, code: String, revision: int) -> void:
	if revision != _revision or _flow == null or _flow.pending != code:
		return
	var entry: Dictionary = _entries[code]
	if card not in entry.cards or not Evidence.owns(_flow.state, card):
		return
	if entry.answers.has(card):
		_accept(code, revision, entry.answers[card])
		return
	if not entry.miss.is_empty():
		_flow.mark(entry.miss)
	_accept(code, revision, entry.hint)
