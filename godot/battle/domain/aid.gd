extends RefCounted
## 本方技只按棋盘提供的存活目标结算。整队出招后的余效与命中人数无关，每招只发一次。

const Field = preload("res://battle/domain/field.gd")
const Events = preload("res://battle/domain/events.gd")
const Benefits = preload("res://core/benefits.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const STANCES := ["evade_stance", "spear_counter"]
const SHIELDS := ["dual_shield", "mech_shield"]

var _field: Field
var _events: Events


func _init(field: Field, events: Events) -> void:
	_field = field
	_events = events


func resolve(actor: Dictionary, skill: Dictionary, level: int, points: Array, rolled: int) -> void:
	if skill.scaling.mode in STANCES:
		_stance(actor, skill, level)
		return
	var messages := PackedStringArray()
	for point in points:
		var target := _field.occupant(actor.side, point)
		if target.is_empty():
			continue
		var detail := String(target.name)
		if skill.scaling.mode == "medical":
			var heal := Benefits.heal(actor, rolled, _field.tuning, skill.scaling.get("secondary", "nei"))
			detail += " +%d" % _restore_hp(target, heal)
			if Conditions.can_relieve(target, skill, false):
				Conditions.cleanse(target, skill.get("cleanseKind", "common"), _field.tuning)
				_events.reaction(target, "cleanse")
				_events.float_text(target, "净化", "jade")
				_events.message("log", "%s 为%s化去异常。" % [actor.name, target.name], "jade")
		if skill.scaling.mode in SHIELDS and (not skill.get("shieldSelfOnly", false) or target == actor):
			var shield := Benefits.shield_amount(skill, actor, rolled)
			_give_shield(target, shield)
			detail += " 盾+%d" % shield
		if skill.has("applyBuff"):
			_guard(target, skill.applyBuff)
		if skill.has("reflect"):
			_mirror(target, skill.reflect, level)
		if skill.has("attrBuff"):
			empower(target, skill.attrBuff)
		Conditions.rebuild(target, _field.tuning)
		messages.append(detail)
	var body := "%s【%s】· %s" % [actor.name, skill.name, "、".join(messages)]
	if skill.get("applyBuff", {}).get("type") == "shield":
		body += " · 护体 " + Benefits.percent(skill.applyBuff.get("reduction", _field.tuning.damage.shieldReduction))
	_events.message("log", body, "jade" if skill.scaling.mode == "medical" else "gold")


func _stance(actor: Dictionary, skill: Dictionary, level: int) -> void:
	var turns: int = _field.tuning.counter.stanceTurns
	actor.evadeCounterType = "spear" if skill.scaling.mode == "spear_counter" else "sword"
	Conditions.assign(actor, "evade", turns, {"label": skill.name, "skill": skill, "level": level})
	if skill.has("applyBuff"):
		_guard(actor, skill.applyBuff)
	Conditions.rebuild(actor, _field.tuning)
	var chance := roundi(actor.evadeStanceRate * 100)
	_events.float_text(actor, "反击 %d%%" % chance, "blue")
	_events.message("log", "%s 运起【%s】，%d 回合内闪避反击率 %d%%" % [actor.name, skill.name, turns, chance], "blue")


func _guard(target: Dictionary, buff: Dictionary) -> void:
	var key := "poison_guard" if buff.type == "anti_poison" else "shield"
	Conditions.assign(target, key, buff.turns, buff)


func _mirror(target: Dictionary, effect: Dictionary, level: int) -> void:
	var shield: int = effect.get("flatShield", 0) + roundi(target.attrs.con * effect.get("conShield", 0))
	if shield > 0:
		_give_shield(target, shield)
	var mirror := effect.duplicate()
	mirror.level = level
	Conditions.assign(target, "reflect", effect.turns, mirror)
	_events.float_text(target, "反震", "blue")
	_events.message("mirror", target.id)


func _give_shield(target: Dictionary, shield: int) -> void:
	target.shieldHp += shield
	_events.recovery(target, "shield", shield)
	_events.float_text(target, "盾 +%d" % shield, "gold")


static func recoverable_hp(target: Dictionary, amount: int) -> int:
	return mini(target.maxHp - target.hp, floori(amount * target.healMultiplier))


func _restore_hp(target: Dictionary, amount: int) -> int:
	var actual := recoverable_hp(target, amount)
	target.hp += actual
	_events.recovery(target, "hp", actual)
	_events.float_text(target, "+%d" % actual if actual else "气血已满", "jade")
	return actual


func empower(target: Dictionary, buff: Dictionary) -> void:
	if target.hp <= 0:
		return
	Conditions.assign(target, "attr_buff", buff.turns, buff)
	Conditions.rebuild(target, _field.tuning)
	_events.float_text(target, buff.label, "gold")


func after(actor: Dictionary, skill: Dictionary, level: int, hit: bool) -> void:
	var buff: Dictionary = skill.get("attrBuff", {})
	var scope: String = buff.get("scope", "")
	if not hit and buff.get("onHit", false):
		scope = ""
	if scope == "self":
		empower(actor, buff)
	if actor.hp > 0 and skill.has("selfHealPct"):
		_restore_hp(actor, floori(actor.maxHp * skill.selfHealPct))
	if actor.hp > 0 and skill.has("followStance"):
		_stance(actor, _field.skills[skill.followStance], level)
		if skill.followStance == "dragon_counter":
			_events.reaction(actor, "spear_ready")
	var amount: int = skill.get("teamQi", 0) + (skill.get("teamQiOnHit", 0) if hit else 0)
	var restore: float = skill.get("teamHealOnHit", 0.0) if hit else 0.0
	if amount == 0 and restore == 0.0 and scope != "team":
		return
	for ally in _field.units[actor.side]:
		if ally.hp <= 0:
			continue
		if scope == "team":
			empower(ally, buff)
		if restore > 0.0:
			_restore_hp(ally, floori(ally.maxHp * restore))
		if amount > 0:
			restore_qi(ally, amount)


func restore_qi(unit: Dictionary, amount: int) -> void:
	if unit.hp <= 0:
		return
	var gain := mini(unit.maxQi - unit.qi, Field.recovery(unit, amount))
	if gain > 0:
		unit.qi += gain
		_events.recovery(unit, "qi", gain)
		_events.float_text(unit, "气 +%d" % gain, "blue")
