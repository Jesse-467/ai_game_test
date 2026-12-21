extends Control
## 纸上显字与底部正文使用同一时间轴。残纸只显示上一拍确实读到的文字。
const Ink = preload("res://ui/ink.gd")
const LETTER := preload("res://art/letter.png")
const TALLY := preload("res://art/tally.png")
const LETTERS := ["T2_LAST_LETTER", "T2_COMMAND", "T3_ADVICE", "T5_LU"]
const HEAT := "SFX_HEAT_LETTER"
const JOIN := "SFX_TOKEN_CLICK"
const INK_DRY := 1.68
const MEET := 0.56
const DURATION := {"hand": 1.24, HEAT: INK_DRY, JOIN: 1.16, "scrap": 0.69, "fold": 0.49}
const PAPER := preload("res://ui/scenes/Keepsake.tscn")
var _page: MarginContainer
var _detail: MarginContainer
var _clock := 0.0
var _event := ""
var _line: Label
var _sound: Callable
var _snapped := false
var _scrap := ""


func setup(sound: Callable) -> void:
	_sound = sound
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	var holder: Control = PAPER.instantiate()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page = holder.get_node("%Letter")
	_detail = holder.get_node("%Scrap")
	for label: Label in [holder.get_node("%LetterText"), holder.get_node("%ScrapText")]:
		label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		label.hide()
	_line = holder.get_node("%LetterText")
	hide()
	set_process(false)


func stage(step: Dictionary) -> void:
	_clock = 0.0
	_event = step.get("cue", "")
	_snapped = false
	_line.hide()
	if step.get("id", "") == "narrator" and step.get("scene_part", "") in LETTERS:
		_event = "hand"
	if step.get("scene_part") == "CHEST":
		match int(step.get("beat", 0)):
			1: _event = "scrap"
			2: _event = "fold"
	if _event == "scrap":
		_scrap = step.text
	elif _event != "fold":
		_scrap = ""
	if _event in [HEAT, "hand", "scrap", "fold"]:
		var is_letter := _event in [HEAT, "hand"]
		_line = _page.get_node("%LetterText") if is_letter else _detail.get_node("%ScrapText")
		_line.text = _scrap if _event == "fold" else step.text
		_line.visible_ratio = 1.0 if _event == "fold" else 0.0
		_line.modulate.a = 1.0
		_line.show()
	visible = DURATION.has(_event)
	set_process(visible)
	queue_redraw()


func close() -> void:
	set_process(false)
	hide()
	_event = ""
	_scrap = ""


func busy() -> bool:
	return visible and _clock < float(DURATION.get(_event, 0.0))


func silent_intro() -> float:
	return MEET if _event == JOIN else 0.0


func readable(total: int) -> int:
	if _event in [HEAT, "hand", "scrap"]:
		return floori(_line.visible_ratio * total)
	return total


func _process(delta: float) -> void:
	_clock += delta
	if _event == JOIN and _clock >= MEET and not _snapped:
		_snapped = true
		_sound.call(JOIN)
	if _event == HEAT:
		_line.visible_ratio = smoothstep(0.18, INK_DRY, _clock)
	elif _event == "hand":
		_line.visible_ratio = smoothstep(0.07, DURATION.hand, _clock)
	elif _event == "scrap":
		_line.visible_ratio = smoothstep(0.0, 0.48, _clock)
	elif _event == "fold":
		_line.modulate.a = 1.0 - smoothstep(0.0, 0.25, _clock)
	if not busy():
		set_process(false)
		if _event == "fold":
			close()
	queue_redraw()


func _paper_area(node: Control) -> Rect2:
	return Rect2(get_global_transform().affine_inverse() * node.global_position, node.size)


func _draw() -> void:
	match _event:
		JOIN:
			_tally()
		HEAT, "hand", "scrap", "fold":
			_parchment()


func _parchment() -> void:
	var t := smoothstep(0.0, 0.49, _clock) if _event == "fold" else 0.0
	var page := _paper_area(_page if _event in [HEAT, "hand"] else _detail)
	var center := page.get_center() + page.size * Vector2(-0.16, 0.86) * t
	var extent := page.size * Vector2(1.0 - t * 0.84, 1.0 - t * 0.72)
	var rect := Rect2(center - extent * 0.5, extent)
	draw_texture_rect(LETTER, rect, false, Color(1.0, 1.0, 1.0, 1.0 - t))
	if _event != HEAT:
		return
	var tip := smoothstep(0.0, INK_DRY, _clock)
	for i in 52:
		var pace := fposmod(_clock * 1.7 + i * 0.421, 1.0)
		var pos := rect.position + rect.size * Vector2(0.11 + tip * 0.77 + cos(i * 9.17) * 0.08, 0.90 - pace * 0.28)
		var color := Color(1.0, 0.43 + pace * 0.42, 0.05, (1.0 - pace) * (1.0 - tip))
		draw_rect(Rect2(pos.round(), Vector2(4, 6)), color)


func _tally() -> void:
	var part := TALLY.get_size() * Vector2(0.5, 1.0)
	var detail := _paper_area(_detail)
	var center := detail.get_center()
	var half := Vector2(0.5, 1.0) * detail.size.x * 0.66
	var gap := 88.0 * (1.0 - smoothstep(0.06, MEET, _clock))
	for i in 2:
		var x := center.x - half.x - gap if i == 0 else center.x + gap
		var from := Rect2(Vector2(i * part.x, 0), part)
		draw_texture_rect_region(TALLY, Rect2(Vector2(x, center.y - half.y * 0.5), half), from)
	_burst(center, _clock - MEET)


func _burst(at: Vector2, age: float) -> void:
	if age < 0 or age > 0.6:
		return
	var t := age / 0.6
	for i in 28:
		var axis := Vector2.from_angle(i * TAU / 28.0)
		var p := at + axis * (36 + 154 * (1.0 - pow(1.0 - t, 3.0)))
		draw_line(p.round(), p.round() + axis * (36 - t * 30), Color(1, 0.86, 0.50, 1.0 - t), 3)
	draw_rect(Rect2(at - Vector2(2, 146), Vector2(4, 292)), Color(1, 0.96, 0.70, (1 - t) * 0.75))
