extends Button
## 数字键和鼠标始终对应同一张牌。悬停只改笔色和说明，不调整牌位。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Trim = preload("res://battle/view/command_trim.gd")
const Style = preload("res://battle/view/command_style.gd")
const Readout = preload("res://battle/view/skill_readout.gd")
const Rules = preload("res://battle/rules.gd")
const RANKS := ["一重", "二重", "三重", "四重", "五重"]
const GAMEPAD := ["LB", "RB", "LT", "RT"]

signal skimmed(index: int, entered: bool)

@onready var _emblem: Control = %Emblem
@onready var _shortcut: Label = %Shortcut
@onready var _pips: Control = %Pips
@onready var _caption: Label = %Name
@onready var _scope: HBoxContainer = %Scope
var data: Readout
var selected := false
var _index := -1
var _hotkey := false
var _gamepad := false
var _poor := false
var _tint := Ink.TEXT
var _scope_color := Ink.TEXT


func setup(index: int) -> void:
	_index = index
	Trim.button(self)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	_emblem.draw.connect(_draw_icon)
	_pips.draw.connect(_draw_pips)
	_shortcut.draw.connect(_draw_key)
	_scope.draw.connect(_draw_scope)
	_caption.resized.connect(Style.fit_line.bind(_caption, 24, 16))
	%Effect.resized.connect(Style.fit_line.bind(%Effect, 17, 14))


func refresh(host, rules: Rules, unit: Dictionary, skill: Dictionary) -> void:
	data = Readout.new(host, rules, unit, skill)
	_hotkey = unit.side == "player" and rules.phase == "player"
	selected = rules.phase != "prep" and (rules.selected == skill.id or
			(unit.charging and unit.chargeSkill == skill.id))
	_poor = _hotkey and data.shortfall > 0
	set_reading(false)
	_tint = data.rarity.lerp(Color("aab1b0"), 0.88) if _poor else data.rarity
	var ally: bool = skill.targetSide == "ally"
	_scope_color = Ink.JADE if ally else Ink.RED
	_caption.text = skill.name
	Style.headline(_caption, host.heading_font, _tint)
	Style.fit_line(_caption, 24, 16)
	_show_key()
	_shortcut.add_theme_color_override("font_color", Ink.TEXT if selected else _tint)
	%Missing.visible = _poor
	%Missing.text = "差 %d 气" % data.shortfall
	%Missing.add_theme_color_override("font_color", Ink.RED)
	%Cost.text = data.cost_text
	%Cost.add_theme_color_override("font_color", Ink.RED if _poor else data.cost_color)
	%Effect.text = data.range_text
	Style.fit_line(%Effect, 17, 14)
	%RankText.text = RANKS[clampi(data.level, 1, 5) - 1]
	%RankText.add_theme_color_override("font_color", Ink.MUTED)
	var action := "援护" if ally else "攻击"
	if skill.has("dispel"):
		action = "破法"
	elif skill.has("reflect"):
		action = "反震"
	%State.text = "已选" if selected and _hotkey else action
	%State.add_theme_color_override("font_color", Ink.GOLD if selected else _scope_color)
	%Shape.text = data.shape
	for decoration in [_emblem, _pips, _shortcut, _scope]:
		decoration.queue_redraw()
	queue_redraw()


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if data:
		_show_key()


func _show_key() -> void:
	var key: String = GAMEPAD[_index] if _gamepad else str(_index + 1)
	_shortcut.text = key if _hotkey else data.grade.left(1)
	_shortcut.add_theme_font_size_override("font_size", 14 if _gamepad and _hotkey else 17)


func set_reading(reading: bool) -> void:
	disabled = reading or not _hotkey or _poor
	mouse_default_cursor_shape = CURSOR_HELP if disabled else CURSOR_POINTING_HAND
	if reading:
		mouse_default_cursor_shape = CURSOR_ARROW
	tooltip_text = "先收起人物札记，再选择招式。" if reading else ""


func _on_hover(entered: bool) -> void:
	if data and is_visible_in_tree():
		skimmed.emit(_index, entered)
	queue_redraw()


func _draw() -> void:
	if not data:
		return
	var frame := Trim.COPPER if is_hovered() else Trim.BRONZE
	var fill := Trim.BASE.lerp(_tint, 0.045)
	if selected:
		frame = Ink.GOLD
		fill = Color("453819dd")
	elif _poor:
		fill = Color("121a21c9")
	elif is_hovered():
		frame = _tint
		fill = fill.lightened(0.055)
	Trim.frame(self, Rect2(Vector2.ZERO, size), frame, fill, selected)
	draw_line(Vector2(38, 5), Vector2(size.x - 38, 5), Color(_tint, 0.76))
	Paint.diamond(self, Vector2(size.x * 0.5, 5), 4, Ink.GOLD if selected else _tint)


func _draw_key() -> void:
	var edge := Ink.GOLD if selected else Trim.COPPER
	var color := edge if _hotkey and not _poor else Trim.BRONZE
	_shortcut.draw_arc(_shortcut.size * 0.5, 12, 0, TAU, 16, color, 1.5)


func _draw_icon() -> void:
	if data:
		var box := Rect2(Vector2.ZERO, _emblem.size)
		Trim.icon(_emblem, data.icon, box, _tint)
		if _poor:
			_emblem.draw_rect(box, Color("07101594"))


func _draw_pips() -> void:
	if not data:
		return
	var step := minf(15.0, _pips.size.x / 5.0)
	for i in 5:
		var point := Vector2((i + 0.5) * step, _pips.size.y * 0.5)
		Paint.diamond(_pips, point, 5, _tint.darkened(0.3) if i < data.level else Color("49504b"))
		Paint.diamond(_pips, point, 3.0, _tint if i < data.level else Trim.SHADE)


func _draw_scope() -> void:
	var line := Vector2.UP * 3
	_scope.draw_line(line, line + Vector2.RIGHT * _scope.size.x, Color(_scope_color, 0.34))
	var x: float = %State.size.x + 4
	_scope.draw_line(Vector2(x, 4), Vector2(x, _scope.size.y - 4), Color(_scope_color, 0.55))
