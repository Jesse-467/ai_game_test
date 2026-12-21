extends RefCounted
## 演出用临时演员。坐标为正北逻辑像素，移动、腾空与出招三条轨道可以叠加。
## 切换独立绘制的姿态帧，不拉伸原图。运动残影取同一轨迹在较早时刻的采样。

const Waiting = preload("res://art/witness_pose.gd")
const Wardrobe = preload("res://art/wardrobe.gd")
const Motion = preload("res://art/animation_library.gd")
const CastArt = preload("res://art/chapter_cast.gd")
const Grid = preload("res://world/grid.gd")
const ActorPaint = preload("res://direction/visuals/actor_paint.gd")
const Contacts = preload("res://art/foot_contacts.gd")

var id: String
var pos: Vector2
var facing := 1.0
var height := Motion.ACTOR_HEIGHT
var visible := true
var depth_layer := 0
var drawn := false
var kneeling := false
var crouching := false
var tint := Color.WHITE
var art_id: String
var _waiting: Waiting
var _idle: Texture2D
var _animal := ""
var _villager := -1
var _has_chapter_poses := false
var _stride_id := ""
var _animal_frame := 0
var _heading: int = Grid.Facing.EAST
var _motion
var _base: Texture2D
var _frames: Array = []
var _mounted: Array[Texture2D] = []
var _move := {}
var _jump := {}
var _strike := {}
var _gesture := {}
var _departure := {}
var _breath := 0.0
var _stand_pivot := Vector2(0.5, 0.975)
var _idle_pivot := Vector2(0.5, 0.975)


func _init(key: String, portrait: String, location: Vector2, tall: float, art) -> void:
	id = key
	pos = location
	height = tall
	art_id = portrait
	_motion = art.motion
	if portrait.begins_with("animal/"):
		_animal = portrait.get_slice("/", 1)
		_base = _motion.animal(_animal, 0)
		_idle = _motion.animal(_animal, 2)
	elif portrait.begins_with("prop/"):
		var path := portrait.split("/")
		_base = art.sheets.tile(path[1], int(path[2]))
	elif portrait.begins_with("extra/"):
		var slot := int(portrait.get_slice("/", 1))
		_villager = slot
		_breath = float(key.hash() % 101) * 0.061 + 0.01
		_base = _motion.villager(slot, Grid.Facing.EAST, 0, false, false)
		_idle = _motion.villager(slot, Grid.Facing.EAST, 0, false, true)
	else:
		_breath = float(key.hash() % 101) * 0.061 + 0.01
		_base = art.sprite({"id": portrait})
		_idle = art.sprite({"id": portrait}, true)
		var style := CastArt.identity({"id": portrait})
		_has_chapter_poses = not CastArt.slot(style).is_empty()
		if style in CastArt.Riders.START:
			_mounted = CastArt.Riders.gallop(art.sheets, style)
		elif style in Motion.Walk.SHEETS:
			_stride_id = style
		_stand_pivot = CastArt.pivot(style, _base, false)
		_idle_pivot = CastArt.pivot(style, _idle, true)
		for index in range(4):
			_frames.append(art.pose(portrait, index))


func wait_in_place(profile: String, sheets) -> void:
	var subject := Waiting.during(profile, id)
	if not subject.is_empty():
		_waiting = Waiting.new(sheets, subject)


func costume(first: int, sheets) -> void:
	if first < 0:
		return
	_stride_id = ""
	_base = sheets.tile(Wardrobe.SHEET, first)
	_idle = sheets.tile(Wardrobe.SHEET, first + 1)
	_stand_pivot = CastArt.pivot(art_id, _base, false)
	_idle_pivot = CastArt.pivot(art_id, _idle, true)
	_has_chapter_poses = true
	_frames.clear()
	for i in 4:
		_frames.append(sheets.tile(Wardrobe.SHEET, Wardrobe.pose(first, i)))


static func stride(axis: Vector2, tiles: float) -> Vector2:
	return axis.normalized() * Grid.TILE * tiles


static func progress(action: Dictionary, now: float) -> float:
	return clampf((now - action.start) / maxf(1, action.duration), 0, 1)


func face(target: Vector2) -> void:
	_heading = Grid.facing(target - pos, _heading)
	if absf(target.x - pos.x) > 0.01:
		facing = signf(target.x - pos.x)


func travel(to: Vector2, command: Dictionary, now: float) -> void:
	visible = true
	var origin := foot(now)
	var direction: Variant = command.get("dir", "")
	_move = {
		"from": origin, "to": to, "start": now, "duration": command.durationMs,
		"backwards": command.has("away") or (direction is String and direction == "back"),
		"dash": command.op == "actor_dash", "arc": command.get("arc", 12.0),
		"from_height": command.get("fromHeight", 0.0)
	}
	if _move.dash or command.get("turn", false):
		face(to)
	pos = to
	kneeling = false
	crouching = false


func jump(amount: float, duration: float, now: float) -> void:
	_jump = {"height": amount, "start": now, "duration": duration}


func gesture(frame: int, duration: float, now: float) -> void:
	_gesture = {"frame": frame, "start": now, "duration": duration}


func depart(now: float, ms: float) -> void:
	_departure = {"start": now, "duration": maxf(1.0, ms)}


func launch(to: Vector2, command: Dictionary, now: float) -> void:
	face(to)
	kneeling = false
	crouching = false
	drawn = true
	var aim := to - foot(now)
	if aim.length() < 1.0:
		aim = Vector2(facing, 0)
	_strike = {"start": now, "duration": command.durationMs,
		"stride": stride(aim, command.get("tiles", 0.6))}


func foot(now: float) -> Vector2:
	var p := pos
	if not _move.is_empty():
		var t := progress(_move, now)
		var weight := 1.0 - pow(1.0 - t, 2.0) if _move.dash else smoothstep(0.0, 1.0, t)
		p = _move["from"].lerp(_move.to, weight)
	if not _strike.is_empty():
		var u := progress(_strike, now)
		p += _strike.stride * smoothstep(0, 0.30, u) * (1.0 - smoothstep(0.48, 1.0, u))
	return p


func lift(now: float) -> float:
	var y := 0.0
	if not _jump.is_empty():
		var p := progress(_jump, now)
		y += _jump.height * 4 * p * (1.0 - p)
	if not _move.is_empty():
		var t := progress(_move, now)
		if _move.dash:
			y += _move.from_height * (1.0 - t * t) + _move.arc * 4 * t * (1.0 - t)
		else:
			y += absf(sin(TAU * t)) * 3.0
	return y


func _pose(now: float) -> int:
	if not _gesture.is_empty() and progress(_gesture, now) < 1.0:
		return _gesture.frame
	if crouching:
		return 2
	if kneeling:
		return 3
	if not _strike.is_empty() and progress(_strike, now) < 0.77:
		return 1
	if not _mounted.is_empty() and not _move.is_empty() and progress(_move, now) < 1.0:
		return -1
	if not _move.is_empty() and _move.dash and _mounted.is_empty():
		var t := progress(_move, now)
		if t > 0.80 and now < _move.start + _move.duration + 100:
			return 2
		if t < 0.80:
			return 1
	if not _move.is_empty() and not _move.dash and progress(_move, now) < 1.0:
		return -1
	return 0 if drawn else -1


func render(c: Control, camera, now: float) -> void:
	if not visible or _base == null:
		return
	if not _departure.is_empty():
		tint.a = 1.0 - smoothstep(0.0, 1.0, progress(_departure, now))
		if tint.a <= 0.0:
			visible = false
			return
	var spot: Vector2 = camera.project(foot(now))
	var scale: float = camera.actor_scale(foot(now))
	var shadow := height * scale * 0.65 * (1.0 - minf(0.40, lift(now) / 350))
	ActorPaint.shadow(c, spot, shadow * sqrt(tint.a))
	if not _move.is_empty() and _move.dash:
		var color := Color("ff6449") if id == "shi_a" else Color("c5f3f8")
		for i in [3, 2, 1]:
			var earlier: float = now - i * minf(42.0, _move.duration * 0.13)
			if progress(_move, earlier) > 0 and progress(_move, earlier) < 1:
				_draw_pose(c, camera, earlier, Color(color, 0.48 - i * 0.115))
	_draw_pose(c, camera, now, tint)


func _animation(now: float) -> Texture2D:
	if not _mounted.is_empty() and not _move.is_empty() and progress(_move, now) < 1.0:
		var travelled: float = _move["from"].distance_to(foot(now))
		var step := fposmod(travelled / (Grid.TILE * 2.48), 1.0)
		return _mounted[floori(step * _mounted.size())]
	if not _move.is_empty() and not _move.dash and progress(_move, now) < 1.0:
		var offset: Vector2 = _move.to - _move["from"]
		var length: float = _move["from"].distance_to(foot(now))
		var phase := fposmod(length / (Grid.TILE * 1.23), 1.0)
		_heading = Grid.facing(-offset if _move.backwards else offset, _heading)
		if _move.backwards:
			phase = fposmod(1.0 - phase, 1.0)
		if _animal != "":
			_animal_frame = [0, 1, 0, 3][floori(phase * 4)]
			return _motion.animal(_animal, _animal_frame, _heading)
		if art_id == "protagonist":
			return _motion.hero(_heading, floori(phase * 8))
		if not _stride_id.is_empty():
			return _motion.walking_figure(_stride_id, _heading, phase)
		if _villager >= 0:
			return _motion.villager(_villager, _heading, phase, true, false)
	if _animal != "":
		_animal_frame = 2 if fposmod(now * 0.001 + _breath, 4.0) < 1.15 else 0
		return _motion.animal(_animal, _animal_frame, _heading)
	if _villager >= 0:
		return _motion.villager(_villager, _heading, 0.0, false, Motion.gestures(now * 0.001, _breath))
	if art_id == "protagonist" and _heading in [Grid.Facing.NORTH, Grid.Facing.SOUTH]:
		return _motion.hero(_heading, 0)
	if not kneeling and not _stride_id.is_empty() and _heading in [Grid.Facing.NORTH, Grid.Facing.SOUTH]:
		return _motion.walking_figure(_stride_id, _heading, 0)
	if not kneeling and _idle and fposmod(now * 0.001 + _breath, 4.0) < 0.48:
		return _idle
	return _base


func _draw_pose(c: Control, camera, now: float, color: Color) -> void:
	var scale: float = camera.actor_scale(foot(now))
	var p: Vector2 = camera.project(foot(now)) - Vector2(0, lift(now) * scale)
	var frame := _pose(now)
	var has_pose: bool = frame >= 0 and frame < _frames.size() and _frames[frame] != null
	var sitting := _waiting != null and (crouching or id == "t1_luzhi")
	var texture: Texture2D = _frames[frame] if has_pose else _animation(now)
	var size_px := height * scale * (1.08 if has_pose and not _has_chapter_poses else 1.0)
	if sitting:
		texture = _waiting.picture(now * 0.001 + _breath)
		size_px = Motion.ACTOR_HEIGHT * Waiting.METRES / Motion.HERO_METRES * scale
		has_pose = true
	var extent := Vector2(size_px * texture.get_width() / maxf(1.0, texture.get_height()), size_px)
	var support := _idle_pivot if texture == _idle else _stand_pivot
	var flip := facing < 0
	if art_id in CastArt.BEASTS or has_pose or not _mounted.is_empty():
		support = CastArt.pivot(art_id, texture, false)
	elif not _stride_id.is_empty() and texture != _base and texture != _idle:
		support = Motion.Walk.pivot(_stride_id, _heading, texture)
		flip = _heading == Grid.Facing.WEST
	elif _villager >= 0:
		support.y = Contacts.read(texture, support.y)
		flip = _heading == Grid.Facing.WEST
	elif _animal != "":
		support.y = Motion.animal_contact(_animal, _animal_frame, _heading)
		flip = _heading == Grid.Facing.WEST
	elif art_id == "protagonist" and texture != _base and texture != _idle:
		var pivot: Vector2 = Motion.PIVOTS[_heading]
		support = Vector2(pivot.x, Contacts.read(texture, pivot.y))
		flip = false
	var at := p - Vector2(1.0 - support.x if flip else support.x, support.y) * extent
	if kneeling and not has_pose:
		# 其他路人的行礼剪影，脚部自然藏进袍摆，头身比例不变。
		var crop := texture.get_size()
		var cloth := Rect2(p + Vector2(-size_px * 0.25, -9), Vector2(size_px * 0.56, 9))
		c.draw_rect(cloth, Color(Color("363847"), color.a))
		c.draw_set_transform((p - Vector2(0, size_px * 0.78)).round(), 0, Vector2(facing, 1))
		c.draw_texture_rect_region(texture, Rect2(-size_px * 0.5, 0, size_px, size_px * 0.77),
			Rect2(Vector2.ZERO, Vector2(crop.x, crop.y * 0.77)), color)
		c.draw_set_transform(Vector2.ZERO)
		return
	ActorPaint.draw_image(c, texture, Rect2(at, extent), flip, color)
