extends Control
## 与人物同用一个战斗时钟。先绘招式轨迹，后落笔、对白和实际战果。
const Field = preload("res://battle/domain/field.gd")
const Board = preload("res://battle/view/board.gd")
const SkillFx = preload("res://battle/view/skill_fx.gd")
const TextFx = preload("res://battle/view/battle_lettering.gd")
const Bubbles = preload("res://battle/view/battle_bubbles.gd")
const Reactions = preload("res://battle/view/reaction_fx.gd")
const Cues = preload("res://battle/view/skill_cues.gd")

signal missile_released(cue: String)

var heading_font: Font
var _board: Board
var _cast: SkillFx
var _missile := false
var _banner: Dictionary = {}
var _shouts: Dictionary = {}
var _pending := {"player": [], "enemy": []}
var _floats: Array[Dictionary] = []
var _speaker_positions := {"player": {}, "enemy": {}}
var _previous := {"player": {}, "enemy": {}}
var _bubbles := Bubbles.new()
var _reactions := Reactions.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(board: Board, font: Font) -> void:
	_board = board
	heading_font = font
	_bubbles.board = board
	_board.clashes.draw.connect(_draw_clashes)


func place_speakers(units: Dictionary) -> void:
	# 毒发、轮末环境伤害的演出短于普通浮字。阵位换人即收掉旧人的残留数字。
	for i in range(_floats.size() - 1, -1, -1):
		var note := _floats[i]
		for occupant in units[note.side]:
			if occupant.hp > 0 and occupant.id != note.unit_id and Field.coord(occupant) == note.origin:
				_floats.remove_at(i)
				break
	for side in _speaker_positions:
		_previous[side] = _speaker_positions[side]
		var positions := {}
		for unit in units[side]:
			if unit.hp > 0:
				positions[unit.id] = Field.coord(unit)
		_speaker_positions[side] = positions
		if _shouts.has(side) and not positions.has(_shouts[side].id):
			_next_speaker(side)
	queue_redraw()


func _next_speaker(side: String) -> void:
	_shouts.erase(side)
	while not _pending[side].is_empty():
		var next: Dictionary = _pending[side].pop_front()
		if _speaker_positions[side].has(next.id):
			_shouts[side] = next
			break


## 战果页冻结战斗时钟。把尚未播完的临时笔触收净，完整对白与数值仍可在战报中回看。
func finish() -> void:
	_cast = null
	_missile = false
	_reactions = Reactions.new()
	_banner.clear()
	_shouts.clear()
	for lines in _pending.values():
		lines.clear()
	_floats.clear()
	_board.clashes.queue_redraw()
	queue_redraw()


func launch(caster: Dictionary, skill: Dictionary, aim: Vector2i, points: Array) -> void:
	var target_side := Field.target_side(caster, skill)
	_cast = SkillFx.new(_board, caster, skill, aim, points, _speaker_positions[target_side])
	_missile = skill.id in Cues.MISSILES
	_board.clashes.queue_redraw()
	if skill.tier in ["epic", "high"] and not caster.shouts.is_empty():
		shout(caster, caster.shouts.pick_random())
	queue_redraw()


func confirm_impact(event: Dictionary) -> void:
	if _cast:
		_cast.confirm(event)
		_board.clashes.queue_redraw()


func announce(text: String, tone: String, broken := false) -> void:
	_banner = {"text": text, "tone": tone, "age": 0.0, "broken": broken}
	queue_redraw()


func shout(caster: Dictionary, text: String, duration := 1.3, scripted := false) -> void:
	var bubble := {
		"text": text, "id": caster.id, "name": caster.name,
		"origin": Field.coord(caster),
		"age": 0.0, "duration": duration, "scripted": scripted,
	}
	# 重要战中对白在本方排队，不能被随机喊招盖掉。
	if _shouts.has(caster.side) and _shouts[caster.side].scripted:
		if scripted:
			_pending[caster.side].append(bubble)
		return
	_shouts[caster.side] = bubble
	queue_redraw()


func float_text(event: Dictionary) -> void:
	# 驱散和补气可能发生在击退前，伤害浮字发生在击退后。整批都跟随同一人。
	var id: String = event.unit_id
	var at: Vector2i = _speaker_positions[event.side].get(id, event.point)
	var start: Vector2i = _previous[event.side].get(id, at)
	_floats.append(TextFx.floating(event, at, start))
	queue_redraw()


func reaction(kind: String, unit: Dictionary) -> void:
	if not unit.is_empty():
		var to := Field.coord(unit)
		var from: Vector2i = _previous[unit.side].get(unit.id, to)
		_reactions.add(kind, unit.side, from, to)
		_board.clashes.queue_redraw()
		queue_redraw()


func advance(delta: float) -> void:
	if not _cast and _floats.is_empty() and _banner.is_empty() and _shouts.is_empty() and not _reactions.active():
		return
	if _cast or _reactions.active():
		_board.clashes.queue_redraw()
	_reactions.advance(delta)
	if _cast:
		_cast.elapsed += delta
		if _missile and _cast.elapsed >= SkillFx.RELEASE:
			_missile = false
			missile_released.emit("SFX_ARROW")
		if _cast.elapsed >= SkillFx.DURATION:
			_cast = null
	if not _banner.is_empty():
		_banner.age += delta
		if _banner.age >= 0.86:
			_banner.clear()
	for side in _shouts.keys():
		var bubble: Dictionary = _shouts[side]
		bubble.age += delta
		if bubble.age >= bubble.duration:
			_next_speaker(side)
	for index in range(_floats.size() - 1, -1, -1):
		_floats[index].age += delta
		if _floats[index].age >= TextFx.FLOAT_DURATION:
			_floats.remove_at(index)
	queue_redraw()


## 招式和反应受战场边界裁切，文字、血气、状态和选人标记再依次覆于其上。
func _draw_clashes() -> void:
	var layer := _board.clashes
	layer.draw_set_transform(-_board.clash_origin())
	if _cast:
		_cast.render(layer)
	_reactions.paint(layer, _board)
	layer.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not _board:
		return
	_board.paint_indicators(self)
	if _cast:
		TextFx.technique(self, heading_font, _cast)
	if not _banner.is_empty():
		TextFx.burst(self, heading_font, _banner)
	for side in _shouts:
		var places := {}
		for id in _speaker_positions[side]:
			places[id] = _board.center_of(side, _speaker_positions[side][id])
		for item in _floats:
			if item.side == side:
				# 阵亡或震退时避开原位置，留足人物受击与浮字的空间。
				places[item.origin] = _board.center_of(side, item.origin)
				places[item.previous] = _board.center_of(side, item.previous)
		_bubbles.paint(self, side, _shouts[side], places)
	if not _floats.is_empty():
		_draw_floats()


func _draw_floats() -> void:
	var groups := {"player": {}, "enemy": {}}
	for item in _floats:
		groups[item.side].get_or_add(item.origin, []).append(item)
	for side in groups:
		for point in groups[side]:
			var lines: Array = groups[side][point]
			var first: Dictionary = lines[0]
			var target := _board.floating_box(side, point)
			var shift := _board.center_of(side, first.previous) - _board.center_of(side, point)
			TextFx.group(self, lines, target, shift)
