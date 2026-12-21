extends RefCounted
## 只响应实际结算事件。反震在受击者身上扩开青金双波，破法成功才迸出金色碎片。
const Brush = preload("res://battle/view/battle_strokes.gd")
const Figure = preload("res://battle/view/battle_figure.gd")
const Board = preload("res://battle/view/board.gd")
const Conditions = preload("res://battle/view/condition_fx.gd")
const DURATION := 0.69
const QUICK := 0.41
const SHORT := ["breath", "burn", "mist", "toxin", "arrows", "blades", "armor_crack", "collision"]
const TEAL := Color("77ffe3")
const GOLD := Color("ffcc68")

var _marks: Array[Dictionary] = []


func add(kind: String, side: String, origin: Vector2i, destination: Vector2i) -> void:
	# 同一拍多种毒效均保留原浮字与实际损血，只绘一组毒气。
	for existing in _marks:
		if existing.age == 0 and existing.kind == kind and existing.side == side and existing.destination == destination:
			return
	_marks.append({"kind": kind, "side": side, "origin": origin, "destination": destination,
		"duration": QUICK if kind in SHORT else DURATION, "age": 0.0})


func active() -> bool:
	return not _marks.is_empty()


func advance(dt: float) -> void:
	for i in range(_marks.size() - 1, -1, -1):
		_marks[i].age += dt
		if _marks[i].age >= _marks[i].duration:
			_marks.remove_at(i)


func paint(c: Control, board: Board) -> void:
	for mark in _marks:
		var t: float = mark.age / mark.duration
		var from := board.center_of(mark.side, mark.origin)
		var to := board.center_of(mark.side, mark.destination)
		var position := from.lerp(to, smoothstep(0.0, Figure.RECOIL, mark.age))
		match mark.kind:
			"dispel":
				_shatter(c, position, t)
			"reflect":
				_wave(c, position, t)
			"mirror":
				var pulse := Color(TEAL, 0.88 * (1.0 - smoothstep(0.18, 0.94, t)))
				Brush.crescent(c, position, 43 + 11 * t, PI * 0.5, 1.94, 3, pulse)
			"ward":
				_guard(c, position, t, mark.side == "player")
			_:
				Conditions.paint(c, mark.kind, position, 1.0 if mark.side == "player" else -1.0, t)


static func _guard(c: Control, center: Vector2, t: float, player: bool) -> void:
	# 挡尽一击时只有护盾掠光，不给人物附加一次受伤抖动。
	var direction := 0.0 if player else PI
	var progress := smoothstep(0.0, 0.76, t)
	var edge := Color(GOLD, 1.0 - progress)
	Brush.crescent(c, center, 34.0 + progress * 19.0, direction, 2.30, 7.4, edge)
	Brush.crescent(c, center, 40.0 + progress * 19.0, direction, 1.82, 2.3, edge)
	Brush.spark(c, center + Vector2.from_angle(direction) * 37, PI * 0.25, 11 * edge.a, edge)


static func _wave(c: Control, anchor: Vector2, t: float) -> void:
	var alpha := 1.0 - smoothstep(0.42, 1.0, t)
	var outer := lerpf(16.0, 66.0, smoothstep(0, 0.88, t))
	var inner := 0.67 * outer
	var blue := Color(TEAL, alpha * 0.88)
	var gold := Color(GOLD, alpha)
	Brush.ring(c, anchor, outer, blue, 26)
	Brush.ring(c, anchor, inner, gold, 8)
	for i in 8:
		var angle := 0.19 + i * TAU / 8 + t * 1.27
		var axis := Vector2.from_angle(angle)
		Brush.crescent(c, anchor, outer - 5, angle, 0.41, 4.0, gold if i % 2 == 0 else blue)
		Brush.streak(c, anchor + axis * inner, anchor + axis * (outer + 12), 2.6, blue)


static func _shatter(c: Control, anchor: Vector2, t: float) -> void:
	var alpha := 1.0 - smoothstep(0.22, 0.94, t)
	var step := smoothstep(0.0, 0.68, t)
	var lamp := Color(GOLD, alpha)
	for i in 12:
		var spin := TAU * i / 12.0
		var r := 26.0 + step * (22.0 + fposmod(i * 14.7, 23.0))
		var axis := Vector2.from_angle(spin)
		var side := axis.orthogonal()
		var peak := anchor + axis * r + Vector2(0.0, 28.0 * t * t)
		var tip := peak + axis.rotated(t * 3.0) * 11
		var a := peak - side * 4.5
		var b := peak + side * 3.5
		c.draw_colored_polygon(PackedVector2Array([tip, a, b]), lamp)
		c.draw_line(tip, a, Color(Brush.WHITE, alpha), 1.3)
		Brush.streak(c, peak - axis * (18.0 * alpha), peak, 1.8, lamp)
		if i % 3 == 0:
			Brush.spark(c, peak + side * 7.0, spin, alpha * 9.0, lamp)
