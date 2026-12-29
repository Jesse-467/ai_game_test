extends RefCounted
## 一次指向的只读结果。可选人物、作用范围、键盘确认和阵间说明共用同一份结果。
## 遇到不合法的鼠标落点只说明原因，不能替玩家改点另一人出招。
const Field = preload("res://battle/domain/field.gd")
const NONE := Vector2i(-1, -1)

var skill: Dictionary
var side: String
var all: bool
var legal: Array
var point := NONE
var target: Dictionary = {}
var blocked: Dictionary = {}
var spread: Array = []
var people: Array[Dictionary] = []


func _init(field: Field, actor: Dictionary, source: Dictionary, team: String, seat: Vector2i,
		rehearsal := false) -> void:
	skill = source
	side = Field.target_side(actor, skill)
	all = skill.shape in ["ally_all", "enemy_all"]
	legal = field.available_targets(actor, skill)
	if legal.is_empty():
		return
	legal.sort_custom(_comes_first)
	if side == team and seat in legal:
		point = seat
	else:
		if not team.is_empty():
			blocked = field.occupant(team, seat)
		# 唯一落点与全体招可直接预览。未决定的多选招式只标明合法主目标。
		if legal.size() == 1 or all or rehearsal:
			point = legal[0]
	if point == NONE:
		return
	target = field.occupant(side, point)
	spread = Field.affected(skill, point)
	for cell in spread:
		var person := field.occupant(side, cell)
		if not person.is_empty():
			people.append(person)


func _comes_first(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x > b.x if side == "player" else a.x < b.x


func ready() -> bool:
	return not target.is_empty() and blocked.is_empty()


func restriction() -> String:
	if legal.is_empty():
		return "眼下没有可选的人物"
	if blocked.is_empty():
		return ""
	if blocked.side != side:
		return "此招须选我方同伴" if skill.targetSide == "ally" else "此招须选对方人物"
	if skill.shape == "ally_self" or skill.get("targetPolicy") == "caster":
		return "此招须由自己起势"
	if Field.coord(blocked) in spread:
		return "可被波及，不能主攻"
	match skill.get("targetPolicy"):
		"rearmost": return "只可指定最后一排"
		"lowest_hp": return "只可指定气血最低者"
	return "只可主攻本路首敌" if blocked.row == target.get("row", -1) else "优先迎击正对来敌"
