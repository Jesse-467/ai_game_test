extends RefCounted
## 行动开始按回复、持续伤害、异常计时、封招顺序处理。敌方战术选择不修改行动顺序。

const Field = preload("res://battle/domain/field.gd")
const Events = preload("res://battle/domain/events.gd")
const Tactics = preload("res://battle/domain/tactics.gd")
const Enemy = preload("res://battle/domain/enemy.gd")
const Conditions = preload("res://battle/domain/conditions.gd")

var _field: Field
var _events: Events
var _tactics: Tactics
var _enemy: Enemy


func _init(field: Field, events: Events, skills: Dictionary, tactics: Tactics) -> void:
	_field = field
	_events = events
	_tactics = tactics
	_enemy = Enemy.new(field, skills)


## 返回 0 时可正常出手，否则为本次异常状态演出的毫秒数。
func tick(u: Dictionary) -> int:
	u.actedCount += 1
	_recover(u)
	if _suffer(u):
		_field.refresh_formations(true)
		return 460
	var statuses: Dictionary = u.statuses
	Conditions.tick(u, _field.tuning)
	if statuses.get("stun", 0) > 0:
		statuses.stun -= 1
		u.charging = false
		_events.float_text(u, "封招", "blue")
		_events.message("log", "%s 被封穴，本回合无法行动" % u.name, "blue")
		return 600
	return 0


func _recover(u: Dictionary) -> void:
	var regen: float = u.regenPct + u.moraleRegen + _field.bonus(u.side, "regenPct")
	if regen > 0 and u.hp < u.maxHp:
		var amount := maxi(_field.tuning.turns.minimumRegen, roundi(u.maxHp * regen))
		amount = mini(floori(amount * u.healMultiplier), u.maxHp - u.hp)
		u.hp += amount
		_events.float_text(u, "+%d" % amount, "jade")
	var extra_qi: int = u.qiRegen + _field.bonus(u.side, "qiRegen") + u.extraQi
	u.qi = mini(u.maxQi, u.qi + Field.recovery(u, extra_qi))


func _suffer(u: Dictionary) -> bool:
	for key in ["poison", "severe_poison", "ice_toad"]:
		if u.hp <= 0 or not Conditions.active(u, key):
			continue
		var damage := _tactics.damage(u, Tactics.poison_damage(u, key))
		var toxin := Conditions.label(u, key)
		if damage > 0:
			_events.reaction(u, "toxin")
		_events.float_text(u, "%s -%d" % [toxin, damage], "purple", true)
		_events.message("log", "%s %s发作，气血损失 %d" % [u.name, toxin, damage], "purple")
	if u.hp > 0 and u.statuses.get("burn", 0) > 0:
		var burn := _tactics.damage(u, u.burnDmg)
		_events.reaction(u, "burn")
		_events.float_text(u, "灼 -%d" % burn, "red", true)
		_events.message("log", "%s 灼烧，气血损失 %d" % [u.name, burn], "red")
	return u.hp <= 0


static func rest_gain(u: Dictionary) -> int:
	return clampi(u.maxQi - u.qi, 0, 2)


func rest(u: Dictionary) -> void:
	# 独立行动，无技能、目标、额外状态或熟练度。满气依然可主动结束本次行动。
	var gained := rest_gain(u)
	u.qi += gained
	_events.reaction(u, "breath")
	_events.float_text(u, "调息 +%d" % gained if gained else "气满", "blue")
	var note := "调息 · 回气 %d" % gained if gained else "调息 · 真气已满"
	_events.message("log", "%s 调息一次，真气 %d/%d（+%d）" % [u.name, u.qi, u.maxQi, gained], "blue", note)


func enemy_move(u: Dictionary, dice: RandomNumberGenerator) -> Dictionary:
	return _enemy.choose(u, dice)


func enemy_committed(u: Dictionary, id: String) -> void:
	_enemy.committed(u, id)
