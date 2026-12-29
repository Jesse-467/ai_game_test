extends RefCounted
## 只排印玩家手中的凭据。题本和可接受答案均不进入这页。

const Ink = preload("res://ui/ink.gd")
const PROOF := {
	"title": "举证", "claim": "证言", "object": "一件证物", "verb": "出示证物",
	"selection": "待呈", "help": "细听对方所言，找出破绽",
	"intro": "先择一件证物，核对来历与所见，再出示。",
}
const CONTEXTS := {
	"T4_SWITCH": {
		"title": "公车门 · 调包章表", "claim": "选章", "object": "一份章表", "verb": "换上章表",
		"selection": "待换", "help": "核对署名与印记，再决定留下哪一卷",
		"intro": "先选一份章表，核对署名和内容，再换上。",
	},
	"T5_COMPARE": {
		"title": "相府后墙 · 比对暗记", "claim": "暗记", "object": "一件凭据", "verb": "比对纹样",
		"selection": "待比", "help": "细看墙上的残纹，再与手中物件比对",
		"intro": "先选一件凭据，细看纹路，再对准墙上的暗记。",
	},
}

var words: Dictionary
var submit: Button
var compare: Button
var _title: Label
var _portrait: TextureRect
var _description: Label
var _reference: PanelContainer
var _reference_title: Label
var _reference_words: Label
var _pinned := false


func _init(view: Control, part: String, count: int) -> void:
	words = CONTEXTS.get(part, PROOF)
	_title = view.get_node("%SelectedLabel")
	_portrait = view.get_node("%DetailIcon")
	_description = view.get_node("%DescLabel")
	_description.add_theme_color_override("font_color", Ink.TEXT)
	_reference = view.get_node("%Reference")
	_reference_title = view.get_node("%ReferenceTitle")
	_reference_title.add_theme_color_override("font_color", Ink.BLUE)
	_reference_words = view.get_node("%ReferenceWords")
	_reference_words.add_theme_color_override("font_color", Ink.TEXT)
	compare = view.get_node("%Compare")
	compare.visible = count > 1
	Ink.style_button(compare, false)
	submit = view.get_node("%SubmitButton")
	Ink.style_button(submit, true)


static func caption(card: Dictionary) -> String:
	var source: String = card.get("source", "")
	return card.label if source.is_empty() else "%s　·　%s" % [card.label, source]


func set_gamepad(enabled: bool) -> void:
	var action := "撤下比照" if _pinned else "留作比照"
	compare.text = "%s    %s" % [action, "X" if enabled else "F"]
	submit.text = "%s    %s" % [words.verb, "A" if enabled else "回车"]


func show_reference(card: Dictionary, gamepad: bool) -> void:
	_pinned = not card.is_empty()
	_reference.visible = _pinned
	if _pinned:
		_reference_title.text = "比照　" + caption(card)
		_reference_words.text = card.get("desc", "")
	set_gamepad(gamepad)


func read(card: Dictionary, picture: Texture2D, selected: bool) -> void:
	_enabled(compare, _pinned or selected)
	_enabled(submit, selected)
	_portrait.texture = picture
	_portrait.visible = picture != null and not _pinned
	_title.visible = not card.is_empty()
	if card.is_empty():
		_description.text = "左侧只供比照，请另选%s。" % words.object if _pinned else words.intro
		return
	var tag: String = words.selection if selected else "翻看"
	_title.text = "%s　%s" % [tag, caption(card)]
	_title.add_theme_color_override("font_color", Ink.JADE if selected else Ink.MUTED)
	_description.text = card.get("desc", "")


func prompt() -> void:
	_description.text = "请先选中%s。" % words.object


static func _enabled(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
