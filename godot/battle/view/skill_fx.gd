extends RefCounted
## 招式按起手、行进、接触与余韵分段。计时取自规则层，切换倍率不会改变命中拍。
const Rules = preload("res://battle/rules.gd")
const Board = preload("res://battle/view/board.gd")
const Figure = preload("res://battle/view/battle_figure.gd")
const Field = preload("res://battle/domain/field.gd")
const Shapes = preload("res://battle/view/skill_shapes.gd")
const Strokes = preload("res://battle/view/battle_strokes.gd")
const IMPACT := Rules.WINDUP_MS * 0.001
const RECOVERY := Rules.RECOVERY_MS * 0.001
const DURATION := IMPACT + RECOVERY
const RELEASE := Figure.MISSILE_RELEASE
const PALETTE := {
	"basic_sword": "d7e9ff", "basic_blade": "ffa056", "basic_spear": "92cfff",
	"basic_needle": "81efd6", "pierce_cloud": "67cafa", "changshan_spear": "ff7771",
	"sweep_wind": "88e7c5", "qingxin_heal": "72ebb9", "acupoint_strike": "98eaff",
	"knockback_palm": "ffb167", "iron_bulwark": "ffd37a", "snow_evade": "c3f8ff",
	"mechanism_bolt": "fcbe61", "dragon_counter": "76bdfb", "mojia_aegis": "ffbb49",
	"split_mountain": "ff8a48", "baicao_needle": "96e994", "yanzhao_t_sword": "ffcc70",
	"wangyue_cross": "7fb9ff", "chunqiu_blade": "37ec9e", "enemy_talisman_slash": "ffa84c",
	"poison_talisman": "d984ff", "hidden_poison_dart": "a8ec4d", "boss_thunder_t": "ada4ff",
	"yellow_heaven_wrath": "ffdc57", "enemy_fire_oil": "fa5e26", "enemy_shield_slam": "ffc957",
	"mengde_sword": "f8dd87", "weiwu_whip": "ef8765", "youxia_gale": "85fff2",
	"polang_lunge": "63baff", "elai_shatter": "ff8735", "halberd_cyclone": "ffa452",
	"iron_guardian": "eeb861", "wuqin_vitality": "78dc81", "qingnang_upright": "8de7ce",
	"qingnang_salvation": "a1ffb5", "tiger_roar": "ffbd48", "tiger_pounce": "ff8e35",
	"puppet_cannon": "dfbe77", "dark_execution": "d54fa5", "reflect_iron_bell": "72f2dd",
	"reflect_taishan": "ecc276", "reflect_qiankun": "b6f8ff", "dispel_break_qi": "8edaff",
	"dispel_needle_wind": "df9ffa", "dispel_taixu": "f6e2b5", "buff_gallop_qi": "8cefbb",
	"buff_steady_mind": "80d6ff", "buff_war_drum": "ff8462", "buff_jiuzhou_banner": "ffcd50",
	"heifeng_cleave": "a787f5", "iron_comrade": "ef9368", "tiger_flame_blade": "ff7633",
	"jiangdong_roar": "ffc963", "shadow_sword_step": "c3f9ff", "ice_toad_snipe": "77dcfc",
	"venom_bloom": "bc60e9", "bazhen_sword": "61e7d7", "yuanzhi_stratagem": "75c4df",
	"sun_pierce_arrow": "ffde6c", "twin_volley": "75bbff", "feigong_dome": "6ed9c3",
	"duanhan_extinction": "ff5685", "xianzhen_vow": "c1cbb4", "iron_pride": "e27359",
	"xiaoyao_halberd": "58d6bd", "chitu_snow": "ff593d", "wushuang_halberd": "e94727",
	"xiliang_blade": "fc9042", "jinfan_bell": "a4d3ff", "qitan_dragon_spear": "89f0ff",
	"xianzhen_unbroken": "fdd47f", "guhong_jiuzhou": "95ffdf", "duanhan_final": "f5435e",
	"xiliang_charge": "f9b36c",
}

var elapsed := 0.0
var caption: String
var origin: Vector2:
	get: return _board.center_of(_side, _source)
var glow: Color
var _board: Board
var _side: String
var _source: Vector2i
var _source_id: String
var _aim: Vector2i
var _target_side: String
var _skill_id: String
var _motif: String
var _shape: String
var _direction: float
var _support: bool
var _personal_shield: bool
var _targets := {}
var _flight: Array[Vector2i] = []
var _landed: Array[Vector2i] = []


func _init(board: Board, caster: Dictionary, skill: Dictionary, aim: Vector2i,
		affected: Array, standing: Dictionary) -> void:
	_board = board
	_side = caster.side
	_source = Field.coord(caster)
	_source_id = caster.id
	_aim = aim
	_target_side = Field.target_side(caster, skill)
	_skill_id = skill.id
	_motif = _skill_id
	_shape = skill.shape
	if caster.spriteStyle == "beast" and _skill_id in ["basic_blade", "pierce_cloud"]:
		_motif = "wolf_bite" if _skill_id == "basic_blade" else "wolf_leap"
	caption = skill.name
	glow = Color.html(PALETTE.get(_skill_id, "ffcf72"))
	_direction = 1.0 if caster.side == "player" else -1.0
	_support = skill.targetSide == "ally"
	_personal_shield = skill.get("shieldSelfOnly", false)
	# 只记录出招时的人和阵位。闪开的人没有撞击，震退者的初次接触仍在原位。
	var direct: bool = not _support and skill.scaling.mode != "tactical_dispel"
	var focused: bool = direct and _shape != "enemy_all" and _skill_id not in ["boss_thunder_t", "yellow_heaven_wrath"]
	if focused:
		_flight.append(_aim)
	for slot: Vector2i in affected:
		var who: Variant = standing.find_key(slot)
		if who == null:
			continue
		_targets[who] = slot
		if not focused:
			_flight.append(slot)
		if not direct:
			_landed.append(slot)


func confirm(event: Dictionary) -> void:
	if event.source != _source_id or event.skill != _skill_id or not _targets.has(event.target):
		return
	var at: Vector2i = _targets[event.target]
	if at not in _landed:
		_landed.append(at)


func render(canvas: Control) -> void:
	if elapsed >= DURATION:
		return
	if elapsed < IMPACT:
		_draw_windup(canvas)
		return
	var age := elapsed - IMPACT
	var progress := age / RECOVERY
	var opacity := 1.0 - smoothstep(0.22, 0.88, progress)
	if opacity <= 0.001:
		return
	if _shape == "pierce_row" and not _landed.is_empty():
		_row_trace(canvas, progress, opacity)
	for point in _landed:
		var p := _board.center_of(_target_side, point)
		var tone := Color(glow, opacity)
		# 铁血护乡的同列队友只有护体减伤，盾量只给施术者。
		var motif := "guard_ally" if _personal_shield and point != _source else _motif
		Shapes.contact(canvas, motif, p, _direction, progress, tone)
		if _skill_id != "yuanzhi_stratagem":
			Strokes.sparks(canvas, p, age, tone, _support)
		if age < 0.125 and not _support and _skill_id != "yuanzhi_stratagem" and _board.flash_scale > 0.0:
			Strokes.spark(canvas, p, -0.35, 43 * (1 - age / 0.125), Color("fff9c6", opacity * _board.flash_scale))


func _draw_windup(canvas: Control) -> void:
	var progress := elapsed / IMPACT
	var hand := origin + Vector2(_direction * lerpf(21.0, 54.0, smoothstep(0.16, IMPACT, elapsed)), -4)
	var shine := minf(1.0, sin(progress * PI) * 1.8)
	for i in 9:
		var a := TAU * i / 9.0 + 1.5 * progress
		var radius := 53.0 * (1.0 - smoothstep(0, 0.75, progress)) + 5.0
		var tip := hand + Vector2.from_angle(a) * radius
		Strokes.streak(canvas, tip, tip.lerp(hand, 0.46), 2.3, Color(glow, shine))
	Strokes.spark(canvas, hand, progress * PI, 21 * shine, glow)
	if elapsed <= RELEASE:
		return
	var travel := smoothstep(RELEASE, IMPACT, elapsed)
	for i in _flight.size():
		# 多人招式的投射轨迹稍有长短，最终都在实际结算时命中。
		var pace := pow(travel, 1.0 + 0.17 * i)
		Shapes.approach(canvas, _motif, hand, _board.center_of(_target_side, _flight[i]), pace, glow)


## 穿行以同路首敌为入点，沿该路连接实际命中的最深一人，不重复从施招者手里发出多束。
func _row_trace(canvas: Control, t: float, opacity: float) -> void:
	if t > 0.47:
		return
	var last := _landed[-1]
	if last.x <= _aim.x:
		return
	var start := _board.center_of(_target_side, _aim)
	var finish := _board.center_of(_target_side, last)
	var luminance := opacity * (1.0 - smoothstep(0.08, 0.47, t))
	Strokes.streak(canvas, start, finish, 4.7 - t * 4.0, Color(glow, luminance * 0.63))
