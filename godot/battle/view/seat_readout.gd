extends RefCounted
## 阵位的排字、点选和特效避让共用一个局部平面。仅画人物读数，不参与招式判定。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Speech = preload("res://ui/speech.gd")
const EXTENT := Vector2(188, 164)
const FEET := Vector2(94, 128)
const NAME := Rect2(1, 0, 186, 22)
const STATUS_WIDTH := 43.0
const PER_EDGE := 4
const STATUS := {
	"stun": ["封招", Ink.BLUE], "reflect": ["反震", Ink.JADE], "evade": ["闪避", Ink.BLUE],
	"attr_buff": ["振奋", Ink.GOLD], "break": ["破甲", Ink.RED], "slow": ["迟缓", Ink.BLUE],
	"severe_poison": ["剧毒", Paint.PURPLE], "ice_toad": ["冰毒", Ink.BLUE],
	"poison": ["毒", Paint.PURPLE], "burn": ["灼", Ink.RED], "anti_poison": ["抗毒", Ink.JADE],
	"exposed": ["失防", Ink.RED], "drowsy_poison": ["迷神", Paint.PURPLE], "reckless": ["轻敌", Ink.RED],
	"sleepy": ["昏沉", Paint.PURPLE], "qi_loss": ["散气", Paint.PURPLE], "poison_guard": ["百草", Ink.JADE],
}

var _name := ""
var _name_px := 18
var _tags: Array = []
var _allied := false
var _rank := 0
var hp_preview := Vector2i.ZERO


static func offset(size: Vector2) -> Vector2:
	return ((size - EXTENT) * 0.5).round()


func bind(unit: Dictionary, identity: String, font: Font) -> void:
	_rank = unit.get("openingRank", 0)
	if _name != identity:
		_name = identity
		_name_px = 18
		while _name_px > 13 and font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, _name_px).x > NAME.size.x - 2:
			_name_px -= 1
	_tags.clear()
	if unit.is_empty() or unit.hp <= 0:
		return
	_allied = unit.side == "player"
	if unit.charging:
		_tags.append(["蓄力", Ink.RED])
	if unit.statuses.get("frenzy", false):
		_tags.append(["狂暴", Ink.RED])
	if unit.critBonus > 0 and unit.id == "z_boss":
		_tags.append(["怒火", Ink.RED])
	# 剩余护盾量和可驱散的护体并非同一状态，可同时存在，也可各自消失。
	if unit.shieldHp > 0:
		_tags.append(["盾%d" % unit.shieldHp, Ink.GOLD])
	if unit.statuses.get("shield", 0):
		_tags.append(["护体%d" % unit.statuses.shield, Ink.GOLD])
	for key in STATUS:
		var turns: int = unit.statuses.get(key, 0)
		if turns > 0:
			_tags.append(["%s%d" % [STATUS[key][0], turns], STATUS[key][1]])
	if unit.immuneKnockback:
		_tags.append(["不动", Ink.GOLD])
	if unit.immuneStun:
		_tags.append(["免封", Ink.BLUE])


## 同列上、下排的浮字只借本人的肩部。左右有状态时，缩进到各自状态列之内。
func floating_box() -> Rect2:
	var both := _tags.size() > PER_EDGE
	var left := STATUS_WIDTH + 3.0 if both or (_allied and not _tags.is_empty()) else 4.0
	var right := STATUS_WIDTH + 3.0 if both or (not _allied and not _tags.is_empty()) else 4.0
	return Rect2(left, 30, EXTENT.x - left - right, 89)


func marker_at() -> Vector2:
	return Vector2(14 if _allied else EXTENT.x - 14, 115)


func _rank_at() -> Vector2:
	return Vector2(EXTENT.x - 14 if _allied else 14, 115)


func contains(local: Vector2, marked: bool) -> bool:
	if not Rect2(Vector2.ZERO, EXTENT).has_point(local):
		return false
	if local.y <= NAME.end.y or local.y >= FEET.y or absf(local.x - FEET.x) <= 67.0:
		return true
	if marked and local.distance_squared_to(marker_at()) <= 22.0 * 22.0:
		return true
	if _rank > 0 and local.distance_squared_to(_rank_at()) <= 22.0 * 22.0:
		return true
	for i in mini(PER_EDGE * 2, _tags.size()):
		if _tag_box(i).has_point(local):
			return true
	return false


func paint(c: Control, unit: Dictionary, name_color: Color, clock: float, casting: bool) -> void:
	if not casting:
		Speech.letter(c, c.get_theme_default_font(), _name, NAME, _name_px, name_color)
	_health(c, unit)
	_status_strip(c, clock)
	if _rank > 0:
		_opening_rank(c)


func _opening_rank(c: Control) -> void:
	var at := _rank_at()
	var ink := Ink.GOLD if _rank == 1 else (Ink.JADE if _allied else Ink.RED)
	c.draw_circle(at, 11, Color("0b1820d9"))
	c.draw_arc(at, 10, 0, TAU, 24, ink, 1.8 if _rank == 1 else 1.0, true)
	Paint.line(c, str(_rank), Rect2(at - Vector2(10, 10), Vector2(20, 20)), 15, ink)


func _health(c: Control, unit: Dictionary) -> void:
	var hp := clampf(float(unit.hp) / maxf(1, unit.maxHp), 0, 1)
	var tone := Ink.JADE if _allied else Color("ff7767")
	var left := Vector2(16, 138)
	var right := Vector2(110, 138)
	c.draw_line(left, right, Color("171413ea"), 8)
	c.draw_line(left, right, Color("4c3934"), 5)
	var end := left.lerp(right, hp)
	c.draw_line(left, end, tone, 5)
	c.draw_line(left - Vector2(0, 2), end - Vector2(0, 2), tone.lightened(0.5), 1)
	if hp_preview != Vector2i.ZERO:
		_preview_health(c, unit, left, right, end)
	Paint.diamond(c, left, 5, Color("241d1a"))
	Paint.diamond(c, left, 3, tone)
	var value := "%d/%d" % [unit.hp, unit.maxHp]
	Paint.line(c, value, Rect2(112, 128, 73, 19), 15,
		Color("ff9173") if hp < 0.25 else Ink.TEXT, HORIZONTAL_ALIGNMENT_CENTER, null, true)
	var steps := maxi(1, unit.maxQi)
	var spacing := 91.0 / maxf(1, steps - 1)
	var gem := minf(4.0, spacing * 0.36)
	for i in steps:
		var p := Vector2(18 + i * spacing, 154).round()
		Paint.diamond(c, p, gem + 1.5, Color("091219f5"))
		Paint.diamond(c, p, gem, Ink.BLUE if i < unit.qi else Color("565650"))
		if i < unit.qi:
			Paint.diamond(c, p + Vector2.UP, minf(gem * 0.45, 1.5), Color("f5f9ff"))
	Paint.line(c, "气 %d/%d" % [unit.qi, unit.maxQi], Rect2(112, 145, 73, 18), 14,
		Color("a2d9ff"), HORIZONTAL_ALIGNMENT_CENTER, null, true)


## 增减只叠在原血线上，数值仍显示当前生命。短竖线为平击或回春的预计区间。
func _preview_health(c: Control, unit: Dictionary, left: Vector2, right: Vector2, end: Vector2) -> void:
	var capacity := maxf(unit.maxHp, 1.0)
	var near := left.lerp(right, clampf((unit.hp + hp_preview.x) / capacity, 0.0, 1.0))
	var far := left.lerp(right, clampf((unit.hp + hp_preview.y) / capacity, 0.0, 1.0))
	var tint := Color("9fffcb") if hp_preview.y > 0 else Color("ffdb88")
	if near != end:
		c.draw_line(end, near, tint, 5)
	if near != far:
		c.draw_line(near, far, Color(tint, 0.55), 5)
	_tick(c, far.round(), tint)
	if absf(near.x - far.x) >= 3.0:
		_tick(c, near.round(), tint)


static func _tick(c: Control, at: Vector2, tint: Color) -> void:
	c.draw_line(at + Vector2.UP * 5, at + Vector2.DOWN * 5, Color("0d1717"), 3)
	c.draw_line(at + Vector2.UP * 4, at + Vector2.DOWN * 4, tint, 1)


func _tag_box(index: int) -> Rect2:
	var left := (index < PER_EDGE) == _allied
	return Rect2(0 if left else EXTENT.x - STATUS_WIDTH, 25 + (index % PER_EDGE) * 19, STATUS_WIDTH, 18)


func _status_strip(c: Control, clock: float) -> void:
	var limit := PER_EDGE * 2
	for i in mini(limit, _tags.size()):
		var tag: Array = _tags[i]
		var color: Color = tag[1]
		if tag[0] == "蓄力":
			color = color.lerp(Ink.GOLD, 0.5 + 0.5 * cos(clock * 7.5))
		var hidden := _tags.size() - limit + 1
		var label: String = "+%d" % hidden if hidden > 1 and i == limit - 1 else tag[0]
		Paint.line(c, label, _tag_box(i), 15, color, HORIZONTAL_ALIGNMENT_CENTER, null, true)
