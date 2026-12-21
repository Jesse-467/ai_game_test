extends RefCounted
## 所有图形以实际施术者和受到影响的人为锚点。招式之间共用弧线、光芯和粒子，
## 每类动作分别决定飞行方向、出手节拍、接触轮廓和收势，绝不在图上铺设格子。
const Strokes = preload("res://battle/view/battle_strokes.gd")
const Arts = preload("res://battle/view/high_arts.gd")
const Guard = preload("res://battle/view/guard_fx.gd")
const Weapon = preload("res://battle/view/weapon_fx.gd")
const WHITE := Strokes.WHITE
const GOLD := Color("ffda73")


static func approach(c: CanvasItem, id: String, src: Vector2, dst: Vector2, t: float, tone: Color) -> void:
	var at := src.lerp(dst, t)
	var trail_start := src.lerp(dst, maxf(0, t - 0.22))
	var direction := src.direction_to(dst)
	var normal := direction.orthogonal()
	match id:
		"basic_sword", "basic_blade", "youxia_gale", "dispel_break_qi":
			Strokes.streak(c, trail_start, at, 3.1, tone)
			Weapon.sword(c, at, direction, t, tone, id == "basic_blade")
		"basic_spear", "chitu_snow", "xiaoyao_halberd", "xiliang_charge":
			Strokes.streak(c, trail_start, at, 3.8, tone)
			Weapon.pole(c, at, direction, t, tone, id in ["chitu_snow", "xiaoyao_halberd"])
		"elai_shatter", "halberd_cyclone":
			Weapon.pair(c, at, direction, t, tone, id == "halberd_cyclone")
		"wolf_bite", "wolf_leap", "tiger_pounce":
			for i: int in [-1, 0, 1]:
				Strokes.streak(c, trail_start + normal * i * 14, at + normal * i * 8, 2.8, tone)
		"knockback_palm", "basic_needle", "acupoint_strike":
			var gap := 10.0 if id == "knockback_palm" else 3.0
			for sign_y: float in [-1, 1]:
				Strokes.streak(c, trail_start + normal * sign_y * gap, at + normal * sign_y * 2, 3.4, tone)
			Strokes.ring(c, at, 8 + t * (22 if id == "knockback_palm" else 6), tone)
		"enemy_fire_oil":
			_lob(c, src, dst, t, tone)
		"poison_talisman", "enemy_talisman_slash":
			_seal(c, at, t, tone)
			Strokes.streak(c, trail_start, at, 4, tone)
		"boss_thunder_t", "yellow_heaven_wrath":
			var high := Vector2(dst.x + 10, maxf(3, dst.y - 196))
			_bolt(c, high, high.lerp(dst, t), t, tone)
		"mojia_aegis", "feigong_dome":
			Strokes.gear(c, dst, 13 + 19 * t, 1.3 * t, tone)
		"iron_bulwark", "iron_guardian", "iron_comrade", "xianzhen_vow", "xianzhen_unbroken":
			Strokes.crescent(c, dst, 19 + 21 * t, PI * 0.5, 2.25, 4.3, tone)
		"enemy_shield_slam":
			Strokes.ring(c, at, 24, tone, 14)
			Strokes.spark(c, at, t * TAU, 18, GOLD)
		"snow_evade", "dragon_counter", "shadow_sword_step":
			Strokes.crescent(c, dst, 41 - 9 * t, t * TAU, PI * 0.84, 5, tone)
		"qingxin_heal", "baicao_needle", "wuqin_vitality", "qingnang_upright", "qingnang_salvation":
			var drift := at - Vector2(0, sin(t * PI) * 38)
			Strokes.leaf(c, drift, -t * TAU - 0.5, 11, tone)
			Strokes.spark(c, drift, t, 12, tone)
		"hidden_poison_dart":
			Weapon.dart(c, at, direction, t, tone)
		"ice_toad_snipe", "dispel_needle_wind":
			Weapon.needle(c, at, direction, t, tone, id == "dispel_needle_wind")
		"dark_execution":
			Strokes.streak(c, trail_start, at, 3.7, tone)
			Weapon.sword(c, at, direction, t, tone, false)
		"mechanism_bolt", "puppet_cannon", "twin_volley", "sun_pierce_arrow":
			Weapon.volley(c, at, direction, t, tone, id)
		"changshan_spear", "qitan_dragon_spear":
			for i in 7:
				var off := normal * (i - 3) * 9.0
				var lag := (i % 3) * 24.0 * sin(PI * t)
				Strokes.streak(c, trail_start + off, at + off - direction * lag, 2.4, tone)
			Weapon.pole(c, at, direction, t, tone, false)
		"pierce_cloud", "polang_lunge":
			Strokes.streak(c, src.lerp(dst, t * 0.30), at, 7.5, tone)
		"chunqiu_blade", "wushuang_halberd", "xiliang_blade", "tiger_flame_blade", "jinfan_bell":
			for i in 10:
				var tail := maxf(0, t - i * 0.018)
				var scale := src.lerp(dst, tail) + normal * sin(tail * TAU * 1.5) * 23
				Strokes.crescent(c, scale, 17 - i, direction.angle(), PI, 8 - 0.43 * i, tone)
		"weiwu_whip", "buff_gallop_qi", "buff_steady_mind", "buff_war_drum", "buff_jiuzhou_banner", "jiangdong_roar":
			Arts.stream(c, src, dst, t, tone)
		"reflect_iron_bell", "reflect_taishan", "reflect_qiankun":
			Strokes.ring(c, dst, 43.0 - t * 26, tone)
		"bazhen_sword", "yuanzhi_stratagem":
			Arts.sigil(c, dst, t, tone)
		_:
			Strokes.streak(c, trail_start, at, 5.5, tone)
			Strokes.crescent(c, at, 20, direction.angle(), 1.7, 4, tone)


static func contact(c: CanvasItem, id: String, p: Vector2, direction: float, t: float, color: Color) -> void:
	var arc := 0.0 if direction > 0 else PI
	var sweep := smoothstep(0.0, 0.42, t)
	match id:
		"basic_sword":
			_cut(c, p, -0.79 * direction, sweep, 54, color)
		"basic_blade":
			Strokes.crescent(c, p, 44 + t * 19, arc - 0.5 + sweep, 2.7, 12, color)
		"basic_spear":
			_lance(c, p, direction, 0, 52, 6, color)
			Strokes.spark(c, p, 0.6, 33 * (1 - t), color)
		"basic_needle":
			Strokes.spark(c, p, PI * 0.25, 34, color)
			Strokes.ring(c, p, 10 + 30 * sweep, color)
		"pierce_cloud", "polang_lunge", "xiaoyao_halberd", "sun_pierce_arrow":
			_lance(c, p, direction, 0, 87, 8, color)
			for i in [-1, 1]:
				_lance(c, p, direction, i * 12.0, 65, 2.5, color)
			if id == "sun_pierce_arrow":
				Strokes.ring(c, p, 10 + sweep * 36, color)
				Strokes.spark(c, p, t, 57 * (1.0 - t), color)
			elif id != "pierce_cloud":
				Arts.stream(c, p - Vector2(direction * 72, 0), p + Vector2(direction * 60, 0), sweep, color)
		"changshan_spear", "qitan_dragon_spear":
			for i in 7:
				var angle := (i - 3) * 0.145
				_cut(c, p, angle, sweep, 66 - absi(i - 3) * 3, color)
			if id == "qitan_dragon_spear":
				_dragon(c, p, t, arc, color)
		"mechanism_bolt", "puppet_cannon", "twin_volley":
			if id != "twin_volley":
				Strokes.gear(c, p, 18 + 21 * sweep, t * PI, color)
				for i in [-1, 0, 1]:
					_lance(c, p, direction, i * 9, 58, 3, color)
			else:
				for i in [-1, 1]:
					_lance(c, p, direction, i * 9, 69, 3, color)
		"sweep_wind", "split_mountain", "mengde_sword", "heifeng_cleave", "iron_pride", "halberd_cyclone", "jinfan_bell":
			_wheel(c, p, t, arc, id in ["split_mountain", "heifeng_cleave", "iron_pride"], color)
			if id in ["halberd_cyclone", "mengde_sword", "jinfan_bell"]:
				_wheel(c, p, t, arc + PI, false, color)
			if id == "jinfan_bell":
				Arts.echo(c, p, t, color)
		"dispel_needle_wind":
			for i: int in [-1, 0, 1]:
				var ray := Vector2.from_angle(-PI * 0.5 + 0.44 * i)
				Strokes.streak(c, p + ray * 56, p - ray * 17, 2.8, color)
				Strokes.spark(c, p + ray * (39 + sweep * 12), t, 7.5, color)
		"acupoint_strike", "ice_toad_snipe":
			_ice(c, p, t, color)
			if id == "ice_toad_snipe":
				_poison(c, p, t, color, true)
		"knockback_palm", "enemy_shield_slam":
			for i in 3:
				Strokes.crescent(c, p - Vector2(direction * 29, 0), 19 + i * 14 + sweep * 25,
					arc, 2.34, 6 - i, color)
			if id == "enemy_shield_slam":
				_shield(c, p, 29 + 6 * sweep, color)
			else:
				Weapon.palm(c, p, direction, t, color)
		"yanzhao_t_sword", "youxia_gale", "dispel_break_qi", "dark_execution":
			for i in [-1, 0, 1]:
				_cut(c, p + Vector2(i * 13, 0), direction * (0.8 + i * 0.16), sweep, 59, color)
		"wangyue_cross", "dispel_taixu", "bazhen_sword", "guhong_jiuzhou", "duanhan_extinction", "duanhan_final":
			_cut(c, p, 0.7, sweep, 64, color)
			_cut(c, p, -0.7, sweep, 64, color)
			Strokes.crescent(c, p, 39 + 13 * t, arc + PI, 2.5, 4.6, color)
			if id in ["bazhen_sword", "guhong_jiuzhou", "duanhan_extinction", "duanhan_final"]:
				Arts.sigil(c, p, t, color)
			if id in ["guhong_jiuzhou", "duanhan_final"]:
				Arts.wings(c, p, t, color, id == "duanhan_final")
		"chunqiu_blade":
			_dragon(c, p, t, arc, color)
		"enemy_talisman_slash":
			_cut(c, p, direction * 0.28, sweep, 75, color)
			_seal(c, p, 0.4 + t, color)
		"poison_talisman", "hidden_poison_dart", "venom_bloom":
			_poison(c, p, t, color, id == "hidden_poison_dart")
			if id == "venom_bloom":
				_petals(c, p, t, color, false)
		"boss_thunder_t", "yellow_heaven_wrath":
			var crown := id == "yellow_heaven_wrath"
			if t < 0.52:
				var high := Vector2(p.x + sin(t * 60) * 13, maxf(3, p.y - 238))
				_bolt(c, high, p, t * 3.0, color)
			if crown:
				Strokes.gear(c, p, 29 + sweep * 24, PI * t, Color(GOLD, color.a))
			else:
				Strokes.ring(c, p, 18 + 34 * sweep, color, 5)
		"enemy_fire_oil":
			_blaze(c, p, t, color)
		"feigong_dome":
			Guard.dome(c, p, t, color)
		"guard_ally":
			for side: float in [-1, 1]:
				Strokes.crescent(c, p, 37.0 + 8.0 * sweep, arc + side * 0.58, 0.93, 4.7, color)
		"iron_bulwark", "mojia_aegis", "iron_guardian", "iron_comrade", "xianzhen_vow", "xianzhen_unbroken":
			_shield(c, p, 22 + 11 * sweep, color)
			if id == "mojia_aegis":
				Strokes.gear(c, p, 41 + sweep * 8, t * 1.8, color)
			elif id in ["xianzhen_vow", "xianzhen_unbroken"]:
				Arts.wall(c, p, t, color)
		"qingxin_heal", "baicao_needle", "wuqin_vitality", "qingnang_upright", "qingnang_salvation":
			_petals(c, p, t, color, id in ["baicao_needle", "qingnang_upright"])
			if id == "qingnang_salvation":
				Arts.wings(c, p, t, color, false)
		"snow_evade", "dragon_counter", "shadow_sword_step":
			var blades := 3 if id == "dragon_counter" else 2
			for i in blades:
				var at := t * PI * 1.6 + i * TAU / blades
				Strokes.crescent(c, p, 37 + 15 * t, at, 1.57, 7, color)
				if blades == 2:
					Strokes.spark(c, p + Vector2.from_angle(at) * 44, t, 10, Color(WHITE, color.a))
		"tiger_roar", "jiangdong_roar":
			Arts.echo(c, p, t, color)
		"wolf_bite":
			Weapon.jaws(c, p, direction, t, color)
		"wolf_leap", "tiger_pounce", "elai_shatter":
			Arts.claws(c, p, direction, t, color, id == "elai_shatter")
		"reflect_iron_bell", "reflect_taishan", "reflect_qiankun":
			Guard.mirror(c, id, p, t, color)
		"yuanzhi_stratagem":
			Arts.sigil(c, p, t, color)
		"buff_jiuzhou_banner":
			Guard.banner(c, p, t, color)
		"buff_war_drum":
			Guard.drum(c, p, t, color)
		"weiwu_whip", "buff_gallop_qi", "buff_steady_mind":
			Arts.command(c, p, t, color)
		"chitu_snow", "wushuang_halberd", "xiliang_blade", "xiliang_charge":
			Arts.cavalry(c, p, t, direction, color, id == "wushuang_halberd")
		"tiger_flame_blade":
			_wheel(c, p, t, arc, false, color)
			_blaze(c, p, t, color)
		_:
			Strokes.spark(c, p, t, 35, color)


static func _cut(c: CanvasItem, p: Vector2, angle: float, t: float, length: float, color: Color) -> void:
	var dir := Vector2.from_angle(angle) * length
	Strokes.streak(c, p - dir * (1.0 - t * 0.38), p + dir * (0.49 + 0.51 * t), 7.7, color)


static func _lance(c: CanvasItem, p: Vector2, dir: float, y: float, length: float, width: float, color: Color) -> void:
	Strokes.streak(c, p + Vector2(-dir * length, y), p + Vector2(dir * length, y), width, color)


static func _wheel(c: CanvasItem, p: Vector2, t: float, arc: float, heavy: bool, color: Color) -> void:
	var side := arc + (smoothstep(0, 0.48, t) - 0.5) * 1.55
	Strokes.crescent(c, p, 45 + 15 * t, side, 2.7, 16 if heavy else 8, color)
	if heavy:
		_cut(c, p, PI * 0.46, t, 61, color)
		for i in [-1, 1]:
			Strokes.streak(c, p + Vector2(0, 47), p + Vector2(i * t * 88, 26), 5, color)
	else:
		Strokes.crescent(c, p, 35 + 18 * t, side + 0.36, 2.5, 3, color)


static func _ice(c: CanvasItem, p: Vector2, t: float, color: Color) -> void:
	for i in 6:
		var axis := Vector2.from_angle(i * TAU / 6 + t * 0.46)
		var q := p + axis * (31 + t * 14)
		Strokes.streak(c, p, q, 3, color)
		for j in [-1, 1]:
			c.draw_line(q - axis * 12, q - axis * 9 + axis.orthogonal() * 8 * j, color, 2)
	Strokes.ring(c, p, 19 + 18 * t, color, 6)


static func _dragon(c: CanvasItem, p: Vector2, t: float, arc: float, color: Color) -> void:
	var a := arc - 1.1 + t * PI
	Strokes.crescent(c, p, 44, a, 3.9, 18, color)
	Strokes.crescent(c, p, 55, a, 3.7, 4, Color(GOLD, color.a))
	for i in 11:
		var angle := a - 1.38 + i * 0.28
		var scale := p + Vector2.from_angle(angle) * 42
		Strokes.leaf(c, scale, angle + 0.6, 6, Color(GOLD, 0.9 * color.a))


static func _seal(c: CanvasItem, at: Vector2, t: float, color: Color) -> void:
	var axis := Vector2.from_angle(t * TAU + 0.6)
	var normal := axis.orthogonal()
	var points := PackedVector2Array()
	for offset: Vector2 in [Vector2(-15, -6), Vector2(15, -6), Vector2(15, 6), Vector2(-15, 6)]:
		points.append(at + offset.x * axis + offset.y * normal)
	c.draw_colored_polygon(points, color)
	for i in 3:
		var mark := at + axis * (i - 1) * 8
		c.draw_line(mark - normal * 4, mark + normal * 4, Color("8a2017", color.a), 2)


static func _poison(c: CanvasItem, p: Vector2, t: float, color: Color, dart: bool) -> void:
	if dart:
		for i in [-1, 0, 1]:
			_cut(c, p + Vector2(i * 8, 0), -0.9 + i * 0.25, t, 35, color)
	for i in 9:
		var a := t * 3 + i * 2.37
		var at := p + Vector2.from_angle(a) * (11 + t * 33) - Vector2(0, t * 27)
		c.draw_circle(at, 7.0 + i % 3 * 4, Strokes.fade(color, 0.29))
		c.draw_arc(at, 6 + i % 3 * 4, a, a + 1.1, 10, Strokes.fade(color, 0.81), 2)


static func _bolt(c: CanvasItem, first: Vector2, last: Vector2, t: float, color: Color) -> void:
	if first.distance_squared_to(last) < 9:
		return
	var pts := PackedVector2Array([first])
	for i in range(1, 10):
		var turn := sin(4.2 * i + floorf(t * 11.0) * 17.0) * 13
		pts.append((first.lerp(last, i * 0.1) + Vector2(turn, 0)).round())
	pts.append(last)
	c.draw_polyline(pts, Strokes.fade(color, 0.22), 16)
	c.draw_polyline(pts, color, 7)
	c.draw_polyline(pts, Color(WHITE, color.a), 2)


static func _lob(c: CanvasItem, start: Vector2, end: Vector2, t: float, color: Color) -> void:
	var at := start.lerp(end, t) - Vector2(0, sin(PI * t) * 78)
	c.draw_circle(at, 12, Color("542a21"))
	c.draw_arc(at, 11, -1.3, 1.7, 12, color, 3)
	c.draw_line(at - Vector2(6, 10), at + Vector2(6, -10), Color("b75e31"), 4)
	Strokes.spark(c, at + Vector2(0, -14), t, 8, GOLD)


static func _blaze(c: CanvasItem, at: Vector2, t: float, color: Color) -> void:
	for i in 12:
		var wave := 0.5 + 0.5 * sin(t * 17 + i * 3.7)
		var r := (0.55 + wave * 0.45) * (1.0 - t * 0.27)
		var p := at + Vector2((i - 5.5) * 7.0, 39.0)
		var tip := p + Vector2(9 * sin(t * 23 + i), -98 * r)
		Strokes.streak(c, p, tip, 11, color)
		Strokes.streak(c, p, p.lerp(tip, 0.67), 6, Color(GOLD, color.a))


static func _shield(c: CanvasItem, p: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -1.17), Vector2(0.97, -0.75), Vector2(0.84, 0.47),
			Vector2(0, 1.21), Vector2(-0.84, 0.47), Vector2(-0.97, -0.75)]:
		points.append(p + v * radius)
	c.draw_colored_polygon(points, Strokes.fade(color, 0.24))
	points.append(points[0])
	c.draw_polyline(points, color, 3.6)
	Strokes.streak(c, p + Vector2.UP * radius, p + Vector2.DOWN * radius, 7, color)


static func _petals(c: CanvasItem, p: Vector2, t: float, color: Color, needles: bool) -> void:
	var center := p + Vector2(0, 17 - 30 * t)
	for i in 8:
		var angle := i * PI / 4 + t * 1.2
		var tip := center + Vector2.from_angle(angle) * (21 + 24 * t)
		Strokes.leaf(c, tip, angle + 0.5, 9, color)
		if needles:
			Strokes.streak(c, tip, center.lerp(tip, 0.27), 2.2, Color(WHITE, color.a))
	Strokes.spark(c, center, 0, 24, Color(WHITE, color.a))
