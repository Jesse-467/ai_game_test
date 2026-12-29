extends RefCounted
## 只呈现当前一句。回顾与逐字显示共用同一份可见原文，配色不改变字数与拍点。
const Ink = preload("res://ui/ink.gd")
const ScriptCues = preload("res://direction/metadata.gd")
const PAIRS := {"【": "】", "《": "》"}
const TINTS := {"【": Ink.GOLD, "《": Ink.JADE}

var cps := 90.9
var speaker := ""
var message := ""
var length := 0
var _progress := 0.0
var _portrait: TextureRect
var _speaker: Label
var _title: Label
var _mood: Label
var _body: RichTextLabel
var _rule: ProgressBar


func bind(view: Control) -> void:
	_portrait = view.get_node("%Portrait")
	_speaker = view.get_node("%SpeakerLabel")
	_speaker.add_theme_font_override("font", Ink.heading())
	_speaker.add_theme_color_override("font_color", Ink.GOLD)
	_title = view.get_node("%TitleLabel")
	_title.add_theme_color_override("font_color", Ink.MUTED)
	_mood = view.get_node("%MoodLabel")
	_mood.add_theme_color_override("font_color", Ink.JADE)
	_body = view.get_node("%BodyLabel")
	_body.add_theme_color_override("default_color", Ink.TEXT)
	_body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_rule = view.get_node("%ReadingRule")


static func visible_words(value: String) -> String:
	if value.contains("["):
		# 保留 [C] 等按键提示。个别居民短句绕过了逐场台本的指令清理。
		return ScriptCues.extract({"text": value}).text
	return value


func present(step: Dictionary, art) -> void:
	var narrative: bool = step.get("id") == "narrator"
	_portrait.texture = art.icon_for("records") if narrative else art.portrait(step)
	_portrait.custom_minimum_size = Vector2(122, 122) if narrative else Vector2(196, 196)
	speaker = "江湖记事" if narrative else step.name
	_speaker.text = speaker
	_title.text = "" if narrative else step.get("title", "")
	_title.visible = not _title.text.is_empty() and _title.text != speaker
	_mood.text = visible_words(step.get("mood", ""))
	_mood.visible = not _mood.text.is_empty()
	message = visible_words(step.text)
	length = message.length()
	_progress = 0.0
	_rule.max_value = maxi(length, 1)
	_rule.value = 0
	_typeset()
	_body.visible_characters = 0


## 只为台本本就标出的招式、物件和书名着色。不解析富文本指令，不对题目的答案作标注。
func _typeset() -> void:
	_body.clear()
	var from := 0
	for i in length:
		if i < from or not PAIRS.has(message[i]):
			continue
		var end := message.find(PAIRS[message[i]], i + 1)
		if end < 0:
			continue
		if i > from:
			_body.add_text(message.substr(from, i - from))
		_body.push_color(TINTS[message[i]])
		_body.add_text(message.substr(i, end - i + 1))
		_body.pop()
		from = end + 1
	if from < length:
		_body.add_text(message.substr(from))


func tick(delta: float, readable: int) -> bool:
	_progress = float(length) if cps == 0.0 else _progress + delta * cps
	var visible := mini(floori(_progress), readable)
	if _body.visible_characters != visible:
		_body.visible_characters = visible
		_rule.value = visible
	return visible >= length


func reveal() -> void:
	_body.visible_characters = -1
	_rule.value = _rule.max_value
