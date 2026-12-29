extends Control
## 布阵期绘制清晰的九宫格阵位线，开战后隐藏格线；
## 阵眼改为印在地面的金光粒子篆字，破阵前常驻发光、破阵后自动熄灭。

const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Benefits = preload("res://core/benefits.gd")
const Figure = preload("res://battle/view/battle_figure.gd")
const Readout = preload("res://battle/view/seat_readout.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const DRAG_TOKEN: PackedScene = preload("res://battle/view/DragToken.tscn")
const EYE_PARTICLES := 22

signal chosen(side: String, row: int, col: int)
signal pointed(side: String, point: Vector2i, entered: bool)
signal moved(from: Vector2i, to: Vector2i, id: String)

var side: String
var point: Vector2i
var unit: Dictionary = {}
var deploying := false
var reading := false
var slot := false
var focused := false
var picked := false
var legal := false
var covered := false
var ally := false
var _hover := false
var _keyed := false
var _pressed := false
var _placing := false
var _can_dispel := false
var _body: Figure
var _readout := Readout.new()
var _time := 0.0
var _eye_font: Font
var _eye_px := 25


func setup(team: String, position_on_grid: Vector2i) -> void:
	side = team
	point = position_on_grid
	name = "Cell_%s_%d_%d" % [side, point.y, point.x]
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_eye_font = Ink.heading()
	# 字影、轮廓与椭圆留在状态列下缘至气血行上缘之间。
	while _eye_px > 19 and (_eye_font.get_height(_eye_px) * 0.5 + 7.0) * 0.65 > 13.0:
		_eye_px -= 1
	mouse_entered.connect(_hover_changed.bind(true))
	mouse_exited.connect(_hover_changed.bind(false))


func occupy(u: Dictionary, body: Figure, prep: bool, is_slot: bool, focus: bool, pick: bool,
		identity: String, exit_seconds: float) -> void:
	# 换招、取消、换回合后，不让上一次按下的鼠标在新命令下抬起并误出招。
	_pressed = false
	# 规则会先清空阵亡者的落点。留下其最后一帧姿态，直到本次倒地演完。
	if body == null and _body and not unit.is_empty() and unit.hp <= 0 and exit_seconds > 0.0:
		_body.fall(exit_seconds)
	else:
		_body = body
		unit = u
	deploying = prep
	slot = is_slot
	focused = focus
	picked = pick
	_readout.bind(unit, identity, get_theme_default_font())
	# 交锋期间只在主动查看时读人物详情，鼠标停在场上不会自动弹出面板。
	tooltip_text = _status_hint() if prep else ""
	queue_redraw()


func advance(delta: float) -> void:
	_time += delta
	if _body:
		_body.advance(delta)
		if _body.gone():
			_body = null
			unit = {}
		queue_redraw()
	elif slot or (_placing and (_hover or _keyed)):
		queue_redraw()


func set_preview(valid: bool, area: bool, supportive: bool, keyed: bool, placing: bool,
		inspectable: bool, dispel: bool) -> void:
	legal = valid
	covered = area
	ally = supportive
	_keyed = keyed
	_placing = placing
	var living: bool = not unit.is_empty() and unit.hp > 0
	_can_dispel = dispel and living and (valid or area) and Conditions.has_boon(unit)
	var actionable: bool = legal or (living and (deploying or inspectable)) or _placing
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if actionable else Control.CURSOR_ARROW
	if living and not actionable:
		mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	mouse_filter = Control.MOUSE_FILTER_STOP if living or _placing else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func pointer_active(enabled: bool) -> void:
	_hover = enabled


func preview_hp(change: Vector2i) -> void:
	_readout.hp_preview = change


func _status_hint() -> String:
	if unit.is_empty() or unit.hp <= 0:
		return ""
	var hints := PackedStringArray(["%s   气血 %d/%d   真气 %d/%d" % [unit.name, unit.hp, unit.maxHp, unit.qi, unit.maxQi]])
	if deploying:
		hints.append("%s · 开局预览，尚未计入行动前的回复" % Paint.station(unit))
		if unit.has("openingRank"):
			hints.append("首轮第 %d 位行动" % unit.openingRank)
	if unit.immuneKnockback:
		hints.append("岿然不动 · 免疫击退")
	if unit.immuneStun:
		hints.append("封穴难制 · 点穴只会令其迟缓")
	if unit.charging:
		hints.append("正在蓄力 · 可用点穴封招打断")
	for note in unit.battleNotes:
		hints.append(note.replace("，", "\n    ") if note.length() > 42 else note)
	if unit.statuses.get("frenzy", false):
		hints.append("狂暴 · 黄天雷狱阵" if unit.id == "zl_boss" else "气势突变")
	if unit.poisonScale < 1.0:
		hints.append("辟毒丹 · 毒发伤害降低 %s" % Benefits.percent(1.0 - unit.poisonScale))
	for key in Conditions.NAMES:
		if unit.statuses.get(key, 0) > 0:
			hints.append("%s · 余 %d 回合" % [Conditions.label(unit, key), unit.statuses[key]])
	if unit.shieldHp:
		hints.append("护盾余量 %d" % unit.shieldHp)
	return "\n".join(hints)


func _hover_changed(entered: bool) -> void:
	pointed.emit(side, point, entered)
	queue_redraw()


func _has_point(local: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(local):
		return false
	if _placing:
		return true
	if unit.is_empty() or unit.hp <= 0:
		return false
	# 指向标、身份、状态及血气与角色共用命中范围，空地不会代替人物响应。
	return _readout.contains(local - Readout.offset(size), _keyed or legal)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not _hover and not reading \
			and not event.relative.is_zero_approx() and _has_point(event.position):
		# 用方向键换过人，鼠标仍在原人物上。只在指针确实移动后将控制权交还给鼠标。
		_hover_changed(true)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			if not _hover and not reading:
				_hover_changed(true)
			_pressed = true
		else:
			var activate := _pressed and _has_point(event.position)
			_pressed = false
			if activate:
				chosen.emit(side, point.y, point.x)


func release_pointer() -> void:
	_pressed = false


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not _pressed or reading or not deploying or side != "player" or unit.is_empty():
		return null
	_pressed = false
	var preview := DRAG_TOKEN.instantiate() as CenterContainer
	preview.get_node("Figure").texture = _body.sprite
	set_drag_preview(preview)
	return {"from_cell": point, "unit_id": unit.id}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return not reading and deploying and side == "player" and data is Dictionary and data.get("from_cell") is Vector2i \
			and data.get("unit_id") is String and not data.unit_id.is_empty()


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(at_position, data):
		moved.emit(data.from_cell, point, data.unit_id)


func _draw() -> void:
	var feet := Readout.offset(size) + Readout.FEET
	if deploying:
		_draw_prep_grid()
	if slot:
		_draw_ground_eye(feet)
	if not _body:
		if _placing and (_hover or _keyed):
			_marker(self, feet, Ink.GOLD)
		return
	var charging: String = unit.chargeSkill if unit.charging else ""
	_body.draw(self, feet + _body.travel(), charging, focused or picked, _light())


## 出招轨迹在人物上方，读数在轨迹上方。震退时仍随同一位人物移动。
func paint_readout(canvas: Control, origin: Vector2) -> void:
	if not _body or unit.is_empty() or unit.hp <= 0:
		return
	canvas.draw_set_transform((origin + Readout.offset(size) + _body.travel()).round())
	_readout.paint(canvas, unit, _caption_color(), _time, _body.casting())
	var marked := _keyed or legal or (_placing and _hover)
	if marked:
		var tint := _light()
		_marker(canvas, _readout.marker_at(), tint if tint.a > 0.0 else Ink.GOLD, true)
	canvas.draw_set_transform(Vector2.ZERO)


func floating_box() -> Rect2:
	var rect := _readout.floating_box()
	rect.position += Readout.offset(size)
	return rect


func _draw_prep_grid() -> void:
	# 高屏多出的高度会平分给三行，人物和姓名随行居中。上沿也必须避开姓名。
	var top := Readout.offset(size).y + Readout.NAME.end.y + 2.0
	var box := Rect2(4.0, top, size.x - 8.0, size.y - top - 4.0)
	var is_ally := side == "player"
	var hot := (_placing and (_hover or _keyed)) or picked
	var base_fill := Color("091b2054") if is_ally else Color("240f124c")
	if slot:
		base_fill = Color("36280d5e")
	if hot:
		base_fill = Color("46371478")
	var edge := Color("69cfa898") if is_ally else Color("dc78688c")
	if slot:
		edge = Color("f2cb72c8")
	if hot:
		edge = Color("ffe9a6f0")
	draw_rect(box, base_fill)
	draw_rect(box.grow(-0.5), edge, false, 2.0 if hot or slot else 1.5)
	Paint.corners(self, box, edge.lightened(0.18), 11)
	# 内纹沿上缘收边，底部避开真气行。
	var inner := box.grow(-6.0)
	draw_polyline(PackedVector2Array([Vector2(inner.position.x, inner.end.y), inner.position,
		Vector2(inner.end.x, inner.position.y), inner.end]), Color(edge, 0.22), 1.0)


func _draw_ground_eye(feet: Vector2) -> void:
	var floor_c := feet + Vector2(0.0, -14.0)
	var phase := float(point.x * 3 + point.y) * 0.91
	var pulse := 0.5 + 0.5 * sin(_time * 3.2 + phase)
	var heading := _eye_font

	# 贴地透视光阵底圈（压扁成地面透视椭圆）。
	draw_set_transform(floor_c, 0.0, Vector2(1.06, 0.22))
	draw_circle(Vector2.ZERO, 54.0 + pulse * 4.0, Color(1.0, 0.78, 0.28, 0.11 + pulse * 0.06))
	draw_circle(Vector2.ZERO, 38.0 + pulse * 2.5, Color(1.0, 0.86, 0.42, 0.16 + pulse * 0.08))
	draw_arc(Vector2.ZERO, 50.0, 0.0, TAU, 48, Color(1.0, 0.82, 0.34, 0.48 + pulse * 0.24), 2.2, true)
	draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 36, Color(1.0, 0.92, 0.58, 0.36 + pulse * 0.18), 1.4, true)
	# 缓慢旋转的八方金纹刻度。
	var spin := _time * 0.55 + phase
	for k in 8:
		var ang := spin + k * (TAU / 8.0)
		var dir := Vector2.from_angle(ang)
		draw_line(dir * 44.0, dir * 53.0, Color(1.0, 0.90, 0.52, 0.62), 2.0)

	# 分印在两侧，给靴底让出位置。光圈下沿止于血条上方。
	var px := _eye_px
	var origin := Vector2(-16, 0.5 * (heading.get_ascent(px) - heading.get_descent(px)))
	for direction: float in [-1, 1]:
		var label := "阵" if direction < 0 else "眼"
		draw_set_transform(floor_c + Vector2(direction * 50, 0), 0.0, Vector2(1, 0.65))
		draw_string_outline(heading, origin, label, HORIZONTAL_ALIGNMENT_CENTER, 32, px, 7,
			Color(1.0, 0.72, 0.22, 0.46 + pulse * 0.18))
		draw_string_outline(heading, origin, label, HORIZONTAL_ALIGNMENT_CENTER, 32, px, 3, Color("5b300b"))
		draw_string(heading, origin, label, HORIZONTAL_ALIGNMENT_CENTER, 32, px,
			Color(1.0, 0.96, 0.78, 0.88 + pulse * 0.12))

	# 从地上「阵眼」字迹处持续升腾、闪烁的金色粒子灵光。
	draw_set_transform(Vector2.ZERO)
	for i in EYE_PARTICLES:
		var seed_f := float(i) * 1.6180339 + phase
		var life := fposmod(_time * (0.48 + fmod(seed_f * 0.37, 0.42)) + fmod(seed_f, 1.0), 1.0)
		var alpha := sin(life * PI)
		if alpha <= 0.04:
			continue
		var bx := sin(seed_f * 9.7) * 42.0 + cos(_time * 1.9 + seed_f) * 3.5
		var by := cos(seed_f * 7.3) * 11.0 - life * 34.0
		var pos := floor_c + Vector2(bx, by)
		var r := (1.4 + fmod(seed_f * 3.1, 1.6)) * (1.0 - life * 0.35)
		draw_circle(pos, r * 2.3, Color(1.0, 0.78, 0.24, alpha * 0.28))
		draw_circle(pos, r, Color(1.0, 0.95, 0.72, alpha * 0.92))
		if i % 4 == 0:
			var star := r * 2.8
			var glint := Color(1.0, 0.98, 0.84, alpha * 0.78)
			draw_line(pos - Vector2(star, 0), pos + Vector2(star, 0), glint, 1.0)
			draw_line(pos - Vector2(0, star), pos + Vector2(0, star), glint, 1.0)


func _light() -> Color:
	if legal or covered:
		var tint := Ink.JADE if ally else Color("ff6750")
		if _can_dispel:
			tint = Ink.GOLD
		return Color(tint, 0.96 if _hover or _keyed else (0.77 if legal else 0.43))
	if picked or _keyed or (deploying and _hover):
		return Ink.GOLD
	return Color.TRANSPARENT


func _marker(canvas: Control, at: Vector2, color: Color, tight := false) -> void:
	var pulse := sin(_time * 7.0) * 0.5 + 0.5
	if tight and legal and not (_keyed or _hover):
		Paint.diamond(canvas, at, 7, Color("21170f"))
		Paint.diamond(canvas, at, 5, color)
		Paint.diamond(canvas, at, 2.5, Color("21170f"))
		return
	var extent := 10.0 if tight else 14.0
	Paint.diamond(canvas, at, extent - 1 + 2 * pulse, Color(color, 0.24))
	Paint.diamond(canvas, at, 8, Color("21170f"))
	Paint.diamond(canvas, at, 6, color)
	Paint.diamond(canvas, at, 3, Color("fff8d4"))
	canvas.draw_line(at - Vector2(0, extent), at + Vector2(0, extent), Color("fff6c8c4"), 1)


func _caption_color() -> Color:
	var color := Ink.GOLD if focused or picked or unit.isBoss else Ink.TEXT
	if legal and (_hover or _keyed):
		color = Ink.JADE if ally else Color("ffb499")
	if _can_dispel:
		color = Ink.GOLD
	return color
