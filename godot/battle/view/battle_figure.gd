extends RefCounted
## 一个战斗单位持有一套姿态和脚点，换格后仍使用同一实例。所有时间均来自战斗时钟。
## 不使用独立 Tween，暂停、临时切换倍速和战报回看不会让受击与结算错开。

const Rules = preload("res://battle/rules.gd")
const Cast = preload("res://art/chapter_cast.gd")
const Contacts = preload("res://art/foot_contacts.gd")
const Readout = preload("res://battle/view/seat_readout.gd")
const PREPARE := 0
const STRIKE := 1
const DOWN := 2
const BOW := 3
const IMPACT := Rules.WINDUP_MS * 0.001
const MISSILE_RELEASE := 0.207
const RECOIL := 0.35
const VIBRATION := 0.118
const FADE_OUT := 0.83
const CAST_LABEL_END := 0.81
const STANDING := 109.0
const RIDER_SPAN := Readout.FEET.y - Readout.NAME.end.y - 6.0
enum Motion { ADVANCE, ANCHOR, DISTANT, SUPPORT, THRUST, CLEAVE }

var id: String
var sprite: Texture2D
var shake_scale := 1.0
var flash_scale := 1.0
var _gesture: Texture2D
var _poses: Array[Texture2D] = []
var _special := {}
var _active_skill := ""
var _anchors: Dictionary = {}
var _beast := false
var _mounted := false
var _chapter_sheet := false
var _pouncing := false
var _motion := Motion.ADVANCE
var _direction: float
var _size: float
var _idle: float
var _time := 0.0
var _attack := 2.0
var _hit := 2.0
var _fall := -1.0
var _fade_end := FADE_OUT
var _move := 1.0
var _from := Vector2.ZERO
var _last := Vector2i(-1, -1)
var departure := Vector2i(-1, -1)
var _cycles := 3.75
var _vibration := VIBRATION
var _entry := false


func _init(host, actor: Dictionary) -> void:
	id = actor.id
	sprite = host.sprite(actor)
	_gesture = host.gesture(actor)
	for frame in 4:
		_poses.append(host.pose(actor, frame))
	_direction = 1.0 if actor.side == "player" else -1.0
	_size = STANDING + (4.0 if actor.isBoss else 0.0)
	_idle = fposmod(float(id.hash()) * 0.037, 8.0)
	var identity := Cast.identity(actor)
	_beast = identity in Cast.BEASTS
	_mounted = identity in Cast.Riders.START or identity in Cast.Troops.MOUNTED
	_chapter_sheet = not Cast.slot(identity).is_empty()
	if _beast:
		_size = 123.0 if actor.isBoss else 95.0
	_contact(identity, sprite, false)
	_contact(identity, _gesture, true)
	for pose in _poses:
		_contact(identity, pose, false, true)
	# 可切换兵器的侠客按本次装配取帧。受创、抱拳与闲置始终取本人动作。
	for skill_id: String in actor.displaySkills:
		for phase: int in [PREPARE, STRIKE]:
			var particular: Texture2D = host.skill_pose(actor, skill_id, phase)
			if particular:
				_special.get_or_add(skill_id, {})[phase] = particular
				_contact(identity, particular, false, true)


## 缓存每一帧的实际脚点。旧姿态图比站姿留白多，脚点和缩放须分别判断。
func _contact(identity: String, texture: Texture2D, gesture: bool, pose := false) -> void:
	if not texture or _anchors.has(texture):
		return
	var anchor := Cast.pivot(identity, texture, gesture)
	var measured := texture.has_meta(Contacts.KEY)
	if pose and not measured and not _beast and not _chapter_sheet:
		anchor = Vector2(0.5, 0.923)
	if not anchor.is_finite() or anchor.y <= 0.0 or anchor.y > 1.0:
		anchor = Vector2(0.5, Contacts.read(texture, 0.923 if pose else 0.98))
	_anchors[texture] = anchor


func place(point: Vector2i, prep: bool) -> void:
	if _last.x >= 0 and _last != point and not prep:
		# 以逻辑阵位辨认震退。窗口变化只更新两座位之间的距离。
		departure = _last
		_move = 0.0
	if prep:
		_move = 1.0
		_entry = true
	_last = point
	_fall = -1.0


func in_transit() -> bool:
	return _move < RECOIL and departure.x >= 0


func realign(displacement: Vector2) -> void:
	_from = displacement


func lunge(skill: Dictionary) -> void:
	_attack = 0.0
	_active_skill = skill.id
	_entry = false
	_pouncing = _beast and skill.id != "tiger_roar"
	if _beast:
		_motion = Motion.ADVANCE
	elif skill.scaling.mode in ["reflect_stance", "dual_shield", "mech_shield"]:
		_motion = Motion.ANCHOR
	elif skill.targetSide == "ally":
		_motion = Motion.SUPPORT
	elif skill.weaponType in ["dart", "poison", "mechanism", "medical", "formation"] or skill.shape == "snipe_back":
		_motion = Motion.DISTANT
	elif skill.weaponType == "spear" or skill.shape == "pierce_row":
		_motion = Motion.THRUST
	elif skill.weaponType == "blade" or skill.shape == "sweep_col":
		_motion = Motion.CLEAVE
	else:
		_motion = Motion.ADVANCE


func recoil(speed: float) -> void:
	_hit = 0.0
	# 低帧率及双倍速时保护采样，仍只点亮一次命中高光。
	var fps := Engine.get_frames_per_second()
	_vibration = maxf(VIBRATION, 0.06 * speed)
	_cycles = 3.75 if fps <= 0 else clampf(_vibration * fps * 0.46 / maxf(1, speed), 1.0, 3.75)


func fall(remaining: float) -> void:
	if _fall < 0:
		# 轮末毒雾等结算停留短于普通出招，换人或进入战果前应已退净。
		_fade_end = minf(FADE_OUT, remaining)
		_fall = 0.0


func gone() -> bool:
	return _fall >= _fade_end


func casting() -> bool:
	return _attack < CAST_LABEL_END and _fall < 0


func advance(delta: float) -> void:
	_time += delta
	_attack += delta
	_hit += delta
	_move += delta
	if _fall >= 0.0:
		_fall += delta


func travel() -> Vector2:
	return _from * (1.0 - smoothstep(0.0, RECOIL, _move))


func _pose(index: int, fallback: Texture2D, skill_id := "") -> Texture2D:
	if _special.has(skill_id) and _special[skill_id].has(index):
		return _special[skill_id][index]
	var texture := _poses[index]
	return texture if texture else fallback


func _frame(charging: String, alert: bool) -> Texture2D:
	var lifted := _gesture if _gesture else sprite
	if _fall > 0.18 or (_hit > 0.105 and _hit < 0.263):
		return _pose(DOWN, sprite)
	if _beast:
		return _beast_frame(lifted)
	var loose := MISSILE_RELEASE if _motion == Motion.DISTANT else 0.245
	if _attack < loose:
		return _pose(PREPARE, lifted, _active_skill)
	if _attack < 0.675:
		return _pose(STRIKE, lifted, _active_skill)
	if _attack < 0.94:
		# 专门的拉弓姿态只用在发射前，收势取回本人姿态，不重拉一次弦。
		return _pose(PREPARE, lifted)
	if not charging.is_empty():
		return _pose(PREPARE, lifted, charging)
	if _entry and _time < 0.38:
		return _pose(BOW, sprite)
	var cycle := fposmod(_time + _idle, 4.15 + _idle * 0.1)
	if cycle < 0.78:
		return lifted
	if alert and cycle > 2.2 and cycle < 3.1:
		return _pose(PREPARE, sprite)
	return sprite


func _beast_frame(lifted: Texture2D) -> Texture2D:
	if _attack < 0.18:
		return _pose(DOWN if _pouncing else PREPARE, sprite)
	if _attack < 0.35 and _pouncing:
		return _pose(PREPARE, lifted)
	if _attack < 0.62:
		return _pose(STRIKE, lifted)
	if _attack < 0.89:
		return _pose(DOWN if _pouncing else PREPARE, sprite)
	var cycle := fposmod(_time + _idle, 4.5)
	return _pose(PREPARE, sprite) if cycle < 0.58 else sprite


func _stride() -> float:
	# 后蓄、上步、命中瞬间定势，再缓缓收回重心。
	if _beast and not _pouncing:
		return 4.0 * sin(PI * minf(1.0, _attack / 0.81))
	var reach := 29.0
	match _motion:
		Motion.ANCHOR:
			return 6.0 * smoothstep(0.12, 0.30, _attack) * (1 - smoothstep(0.72, 1.08, _attack))
		Motion.THRUST:
			# 长兵架定后一次前探，与行进气劲共用抵达时刻。
			var back := -5.0 * smoothstep(0.0, 0.21, _attack)
			var reach_at := lerpf(back, 32.0, smoothstep(0.252, IMPACT, _attack))
			return reach_at * (1 - smoothstep(0.63, 1.032, _attack))
		Motion.CLEAVE:
			reach = 21.0
		Motion.DISTANT:
			reach = 8.0
		Motion.SUPPORT:
			return 7.0 * sin(PI * minf(1.0, _attack / 1.03))
	if _attack < 0.21:
		return -7.0 * smoothstep(0.0, 0.21, _attack)
	if _attack < IMPACT:
		return lerpf(-7.0, reach, smoothstep(0.21, IMPACT, _attack))
	return reach * (1.0 - smoothstep(0.56, 1.03, _attack))


func _kick() -> Vector2:
	var push := smoothstep(0.0, 0.084, _hit) * (1.0 - smoothstep(0.104, RECOIL, _hit))
	var t := minf(1.0, _hit / _vibration)
	# 无震动时保留有方向的后仰与回稳，不影响击退换格。
	var tremor := cos(t * TAU * _cycles) * (1.0 - t * t) * shake_scale
	var rise := -7.0 * sin(PI * minf(1.0, _hit / 0.24))
	return Vector2(-_direction * (21.0 * push + 8.0 * tremor), rise)


func draw(canvas: Control, feet: Vector2, charging: String, alert: bool, light: Color) -> void:
	if not sprite or gone():
		return
	var texture := _frame(charging, alert)
	var posed := texture != sprite and texture != _gesture
	var anchor: Vector2 = _anchors[texture]
	var breath := sin(_time * 3.8 + _idle) + 0.32 * sin(_time * 7.6 + _idle)
	var height := _size + breath * 1.3
	if _mounted:
		# 骑装已画入人物帧。以各帧马蹄到画面上缘的距离定高，长戟横出时仍保持原比例。
		height = (RIDER_SPAN + breath * 0.56) / anchor.y
	elif posed and not _beast and not _chapter_sheet:
		height *= 1.102
	elif _chapter_sheet:
		# 新图集中有几顶帽盔紧贴帧首。按脚点到帽尖的可见高度收边，给身份行留白。
		height = minf(_size, 104.0 / maxf(anchor.y, 0.01)) + breath * 1.3
	var stride := _stride()
	var kick := _kick()
	var amplitude := 4.0 if _motion == Motion.ADVANCE else 1.0
	var hop := amplitude * sin(PI * smoothstep(0.19, 0.64, _attack))
	if _pouncing:
		var flight := clampf((_attack - 0.18) / 0.44, 0.0, 1.0)
		hop = 16.0 * 4.0 * flight * (1.0 - flight)
	var pivot := feet + Vector2(_direction * stride, -hop) + kick
	var opacity := 1.0 - smoothstep(_fade_end * 0.48, _fade_end, _fall)
	var tilt := -_direction * 0.15 * sin(PI * minf(1.0, _hit / RECOIL))
	match _motion:
		Motion.DISTANT:
			tilt += _direction * 0.055 * sin(TAU * minf(1.0, _attack / 0.74))
		Motion.CLEAVE:
			tilt -= _direction * 0.092 * sin(TAU * minf(1.0, _attack / 0.813))
		Motion.THRUST:
			tilt += _direction * 0.052 * sin(PI * smoothstep(0.212, 0.719, _attack))
	if _fall > 0.17:
		tilt -= _direction * smoothstep(0.18, 0.54, _fall) * (0.10 if _poses[DOWN] else 0.69)
	if _mounted:
		# 受击帧已有仰身勒马。只保留短促的微倾，不把前蹄旋到脚下的气血行。
		tilt = clampf(tilt * 0.15, -0.023, 0.023)
	var width := height * texture.get_width() / maxf(1.0, texture.get_height())
	var extent := Vector2(width, height)
	var rect := Rect2(-extent * anchor, extent)
	pivot = _contained_pivot(feet, pivot, rect, tilt)
	canvas.draw_set_transform(Vector2(pivot.x, feet.y + (0.0 if _mounted else 2.0)), 0,
		Vector2(1, 0.109 if _mounted else 0.165))
	var shadow := (51.0 if _mounted else (50.0 if _beast else 45.0)) - hop * 0.4
	canvas.draw_circle(Vector2.ZERO, shadow, Color("040808", 0.43 * opacity))
	canvas.draw_circle(Vector2.ZERO, shadow * 0.67, Color("040808", 0.54 * opacity))
	if not _mounted and _motion in [Motion.ADVANCE, Motion.THRUST] and _attack > 0.245 and _attack < 0.52:
		for i in [2, 1]:
			var echo := pivot - Vector2(i * _direction * 13, 0)
			canvas.draw_set_transform(echo.round(), tilt, Vector2(_direction, 1))
			canvas.draw_texture_rect(texture, rect, false, Color(1.4, 1.15, 0.9, 0.17 / i))
	canvas.draw_set_transform(pivot if _hit < RECOIL else pivot.round(), tilt, Vector2(_direction, 1))
	if light.a > 0.0 and _fall < 0:
		var shift := 2.7 + 0.65 * sin(_time * 6.0)
		var tint_edge := Color(light.r * 3.7, light.g * 3.7, light.b * 3.7, light.a * 0.78)
		for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			canvas.draw_texture_rect(texture, Rect2(rect.position + axis * shift, rect.size), false, tint_edge)
	var tint := Color.WHITE.lerp(Color(2.1, 1.47, 1.19), flash_scale * (1.0 - smoothstep(0, 0.15, _hit)))
	canvas.draw_texture_rect(texture, rect, false, Color(tint, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


## 各帧鞋底与长兵刃的横向重心不同。仅收短会越出本阵位的位移，保持原图比例与站姿脚点。
func _contained_pivot(feet: Vector2, pivot: Vector2, rect: Rect2, tilt: float) -> Vector2:
	var frame := Transform2D(tilt, Vector2(_direction, 1.0), 0.0, Vector2.ZERO) * rect
	var span := Readout.EXTENT.x * 0.5 - 3.5
	var left := minf(0.0, -span - frame.position.x)
	var right := maxf(0.0, span - frame.end.x)
	pivot.x = feet.x + clampf(pivot.x - feet.x, left, right)
	if _mounted:
		var top := Readout.NAME.end.y + 2.0 - Readout.FEET.y - frame.position.y
		var toe := maxf(absf(rect.position.x), absf(rect.end.x)) * absf(sin(tilt))
		var bottom := -1.0 - toe
		pivot.y = feet.y + clampf(pivot.y - feet.y, minf(top, bottom), bottom)
	else:
		var highest := minf(0.0, -Readout.FEET.y + 5.0 - frame.position.y)
		pivot.y = maxf(pivot.y, feet.y + highest)
	return pivot
