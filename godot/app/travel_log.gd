extends RefCounted
## 仅保留这一趟行程亲眼见过的字句。没有证物表、未选分支、回调或可再次执行的动作。
enum Kind { ALL, SPEECH, REPLY, NOTICE }
const LIMIT := 240
const CATEGORIES := ["一路见闻", "往来言语", "亲自抉择", "沿途提示"]

class Line:
	var kind: int
	var origin: String
	var speaker: String
	var text: String
	var times := 1

var _entries: Array[Line] = []


func record(origin: String, speaker: String, message: String, kind: int) -> void:
	var plain := message.strip_edges()
	if plain.is_empty():
		return
	if kind == Kind.NOTICE and not _entries.is_empty():
		var previous := _entries.back() as Line
		if previous.kind == kind and previous.origin == origin and previous.text == plain:
			previous.times += 1
			return
	var line := Line.new()
	line.origin = origin
	line.speaker = speaker
	line.text = plain
	line.kind = kind
	_entries.append(line)
	if _entries.size() > LIMIT:
		_entries.pop_front()


func rows(category: int) -> Array[Line]:
	if category == Kind.ALL:
		return _entries
	var chosen: Array[Line] = []
	for entry in _entries:
		if entry.kind == category:
			chosen.append(entry)
	return chosen
