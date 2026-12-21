extends RefCounted
## 命中附效。反震只从主动攻击进入一次，反震、碰撞、持续损血均直接交给濒死结算。

const Field = preload("res://battle/domain/field.gd")
const Events = preload("res://battle/domain/events.gd")
const Tactics = preload("res://battle/domain/tactics.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const Benefits = preload("res://core/benefits.gd")
const Aid = preload("res://battle/domain/aid.gd")

var _field: Field
var _events: Events
var _tactics: Tactics
var _aid: Aid
var _dice: RandomNumberGenerator


func _init(field: Field, events: Events, tactics: Tactics, aid: Aid, dice: RandomNumberGenerator) -> void:
	_field = field
	_events = events
	_tactics = tactics
	_aid = aid
	_dice = dice


func reflect(caster: Dictionary, target: Dictionary, full: int) -> void:
	if target.reflectRate <= 0.0 or caster.hp <= 0 or full <= 0:
		return
	var config: Dictionary = _field.tuning.reflect
	var amount := maxi(config.minDamage, floori(full * minf(config.cap, target.reflectRate)))
	var loss := _tactics.damage(caster, amount)
	_events.message("reflect", target.id)
	_events.float_text(caster, "反震 -%d" % loss, "blue", true)
	_events.message("log", "%s 借力反震，%s 损血 %d" % [target.name, caster.name, loss], "blue")
	_aid.restore_qi(target, target.refundOnReflect)


func dispel(caster: Dictionary, target: Dictionary, skill: Dictionary, level: int) -> int:
	if not skill.has("dispel") or target.hp <= 0:
		return 0
	if not Conditions.has_boon(target):
		if skill.scaling.mode == "dispel_strike":
			_events.message("log", "%s 没有可驱散的护身气劲。" % target.name)
		return 0
	var effect: Dictionary = skill.dispel
	if not effect.get("certain", false):
		if _dice.randf() >= Benefits.dispel_chance(effect, caster, level, _field.tuning):
			_events.float_text(target, "破法未成", "text")
			_events.message("log", "%s 破法未成，%s 的护身气劲尚在。" % [caster.name, target.name])
			return 0
	var count: int = effect.count
	if effect.has("minCount"):
		count = _dice.randi_range(effect.minCount, count)
	var had_mirror := Conditions.dispellable(target, "reflect")
	var lifted := Conditions.strip(target, count, _field.tuning)
	if lifted.is_empty():
		return 0
	if caster.side == "player" and had_mirror and not Conditions.active(target, "reflect"):
		_tactics.deeds.stripped(skill.id, target.id)
	_events.message("dispel", target.id)
	_events.message("sound", "arrayBreak")
	var banner := "破法 · " + lifted[0] if lifted.size() == 1 else "破法 · 驱散 %d 项" % lifted.size()
	_events.float_text(target, banner, "gold")
	_events.message("log", "破法！驱散了%s的「%s」" % [target.name, "、".join(lifted)], "gold")
	return lifted.size()


func inflict(caster: Dictionary, target: Dictionary, status: Dictionary) -> void:
	if target.hp <= 0:
		return
	var key: String = status.type
	if key == "stun" and target.immuneStun:
		var slow: Dictionary = _field.tuning.turns.stunFallback
		Conditions.assign(target, "slow", slow.turns, slow)
		Conditions.rebuild(target, _field.tuning)
		_events.float_text(target, "迟缓", "blue")
		_events.message("log", "%s 经脉强韧，点穴只能使其放缓脚步。" % target.name, "gold")
		return
	if key == "poison" or key == "severe_poison":
		var tick := Benefits.poison_tick(caster.arts.get("poison", 0), target, _field.tuning)
		if key == "poison":
			target.poisonDmg = maxi(target.poisonDmg, tick)
		else:
			status = status.duplicate()
			status.tickDamage = floori(tick * status.get("power", 1.0))
	Conditions.assign(target, key, status.turns, status)
	Conditions.rebuild(target, _field.tuning)
	match key:
		"stun":
			if target.charging:
				target.charging = false
				_events.reaction(target, "interrupted")
				_events.message("log", "%s 点中穴位，打断 %s 的蓄力！" % [caster.name, target.name], "blue")
		"break":
			_events.reaction(target, "armor_crack")
		"poison", "severe_poison":
			var damage := Tactics.poison_damage(target, key)
			_events.message("log", "%s 身中%s，每次毒发损血 %d" % [target.name, status.label, damage], "purple")
		"burn":
			target.burnDmg = status.damage
			_events.message("log", "%s 受灼烧，持续 %d 回合，每轮损失 %d 点气血" % [target.name, status.turns, target.burnDmg], "red")


func knockback(target: Dictionary, full: int) -> void:
	if target.immuneKnockback:
		_events.float_text(target, "岿然不动", "gold")
		_events.message("log", "%s 岿然不动，免疫击退" % target.name, "gold")
		return
	var blocker := _field.occupant(target.side, Field.coord(target) + Vector2i.RIGHT)
	if blocker.is_empty():
		target.col += 1
		_events.reaction(target, "pushed")
		_events.message("log", "%s 被震退一步！" % target.name, "gold")
		return
	var collision := roundi(full * _field.tuning.damage.collisionRatio)
	var first := _tactics.damage(target, collision)
	_events.reaction(target, "collision")
	_events.float_text(target, "撞 -%d" % first, "red", true)
	if blocker.immuneKnockback:
		_events.float_text(blocker, "岿然不动", "gold")
		_events.message("log", "%s 撞上 %s，额外受损 %d。后者岿然不动，免于受损。" % [target.name, blocker.name, first], "gold")
		return
	var second := _tactics.damage(blocker, collision)
	_events.reaction(blocker, "collision")
	_events.float_text(blocker, "撞 -%d" % second, "red", true)
	_events.message("log", "碰撞 · %s 损血 %d，%s 损血 %d" % [target.name, first, blocker.name, second], "gold")
