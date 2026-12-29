extends RefCounted
## 按发生顺序保留原文。统计只取交锋已经发出的直击事件，不从中文战报倒推伤害。
class Totals:
	var hits := 0
	var loss := 0
	var shield := 0

	func add(impact: Dictionary) -> void:
		hits += 1
		loss += impact.loss
		shield += impact.absorbed

	func describe(side: String, damage_label: String) -> String:
		if hits == 0:
			return side + "   ·   尚未命中"
		return "%s   ·   命中 %d 人次    %s %d    耗盾 %d" % [side, hits, damage_label, loss, shield]


var number: int
var rows: Array[Dictionary] = []
var player := Totals.new()
var enemy := Totals.new()


func _init(round_no: int) -> void:
	number = round_no


func title() -> String:
	if number < 0:
		return "全卷"
	return "战前" if number == 0 else "第 %d 回合" % number


func count_impact(side: String, event: Dictionary) -> void:
	if side == "player":
		player.add(event)
	elif side == "enemy":
		enemy.add(event)
