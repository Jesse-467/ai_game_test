extends RefCounted
## 面板与人物札记共用的招式读数。威力与回气均由战斗规则提供，范围用文字说明。

const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Field = preload("res://battle/domain/field.gd")
const Rules = preload("res://battle/rules.gd")
const Benefits = preload("res://core/benefits.gd")
const SHAPES := {
	"front_row": "前方单人", "pierce_row": "整行穿透", "sweep_col": "整列横扫",
	"ally_col": "友方整列", "ally_single": "友方单人", "ally_self": "自身架势",
	"snipe_back": "指定单人", "t_shape": "丁字范围", "cross": "十字范围",
	"ally_all": "我方全体", "enemy_all": "敌方全体"
}
const TIER_NAMES := {"low": "白", "mid": "蓝", "epic": "紫", "high": "金"}

var skill: Dictionary
var level: int
var icon: Texture2D
var rarity: Color
var grade: String
var range_text: String
var cost_text: String
var cost_color: Color
var scaling: String
var preview: String
var description: String
var shape: String
var shortfall: int


func _init(host, rules: Rules, actor: Dictionary, source: Dictionary) -> void:
	skill = source
	level = rules.level(actor, skill.id)
	icon = host.icon_for(skill.id)
	rarity = Paint.TIERS.get(skill.tier, Ink.TEXT)
	grade = TIER_NAMES.get(skill.tier, "白") + "阶"
	var span: Array = host.power(skill, level)
	range_text = "%d–%d" % [span[0], span[1]]
	preview = Paint.clean(host.preview(skill, actor, level)).replace("收益 · ", " · ").replace("~", "–")
	description = Paint.clean(skill.desc).replace("（前中后3格）", "").replace("（上中下3格）", "")
	description = description.replace("（4格）", "").replace("（5格）", "").replace("震退一格", "震退一步")
	scaling = Paint.clean(skill.scalingTag)
	shape = shape_text(skill)
	_resource(actor)
	_effect(span, actor, rules.field.tuning)


static func shape_text(source: Dictionary) -> String:
	match source.get("targetPolicy"):
		"rearmost":
			return "后排单人"
		"lowest_hp":
			return "气血最低者"
		"caster":
			if source.shape == "ally_col":
				return "自身同列"
	return SHAPES.get(source.shape, Paint.clean(source.shapeLabel))


func _effect(span: Array, u: Dictionary, tuning: Dictionary) -> void:
	var mid := roundi((span[0] + span[1]) * 0.5)
	match skill.scaling.mode:
		"dual_shield", "mech_shield":
			range_text = "护盾 ≈%d" % Benefits.shield_amount(skill, u, mid)
		"medical":
			range_text = "回血 ≈%d" % Benefits.heal(u, mid, tuning, skill.scaling.get("secondary", "nei"))
		"reflect_stance":
			range_text = "反震 " + Benefits.percent(Benefits.reflection(skill.reflect, u, level, tuning))
		"evade_stance", "spear_counter":
			range_text = "反击 " + Benefits.percent(Benefits.stance_rate(skill, u, level, tuning))
		"ally_buff":
			range_text = "振奋 %d 轮" % skill.attrBuff.turns
		"tactical_dispel":
			range_text = "必定破法"
		_:
			range_text = "威力 " + range_text


func _resource(actor: Dictionary) -> void:
	shortfall = maxi(0, skill.cost - actor.qi)
	if skill.cost > 0:
		cost_text = "耗 %d 气" % skill.cost
		cost_color = Ink.BLUE
	elif skill.get("qiGain", 0) > 0:
		var gain := Field.recovery(actor, skill.qiGain)
		cost_text = "回 %d 气" % gain
		cost_color = Ink.JADE
		if gain != skill.qiGain:
			description = description.replace("回复 %d 点真气" % skill.qiGain, "此时回复 %d 点真气" % gain)
	else:
		cost_text = "定时出招" if skill.get("freeAction", false) else "蓄力"
		cost_color = Ink.GOLD
