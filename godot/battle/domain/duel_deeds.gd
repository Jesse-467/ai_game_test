extends RefCounted
## 两场传承战的对白依据。只记录本次切磋已发生的事实，既不发放奖励也不写入存档。
const Field = preload("res://battle/domain/field.gd")
const SWORD := "t2_side_broken_sword"
const TAO := "t6_side_taiji_daoist"
var _id: String
var _sword := false
var _unsealed := false
var _in_formation := false
var _center_broken := false


func _init(encounter_id: String) -> void:
	_id = encounter_id


func stripped(skill: String, target: String) -> void:
	if _id == SWORD and target == "t2_qiyue" and skill == "dispel_break_qi":
		_sword = true
	elif _id == TAO and target == "t6_xuanzhen":
		_unsealed = true


## 施招前取快照。太虚同一击先造成伤害后才破法，不能据同一击追认先散反震再破阵。
func before_action(caster: Dictionary, field: Field) -> void:
	_in_formation = _unsealed and caster.side == "player" and not field.formations.player.is_empty() \
		and field.formations.enemy.get("id") == "sancai"


func after_action(field: Field) -> void:
	if _in_formation and field.broken.enemy:
		_center_broken = true


func tell(report: Dictionary) -> void:
	match _id:
		SWORD:
			report.brokeQiYueMirror = _sword
		TAO:
			report.brokeXuanzhenFormation = _center_broken
