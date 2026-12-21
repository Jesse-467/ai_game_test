extends Control
## 场景空气层在人物与界面之前绘制，不参与点选。种子为固定相位，不借用命中和掉落随机数。
const RAIN := "field_rain"
const BRIDGE := "field_bridge"
const CAMP := "field_grassfire"
const RUINS := "field_ruins"
const ARCHIVE := "field_archive"
const MOON := "field_moon"
const SNOW_ROAD := "field_snow_road"
const INN := "field_inn_dusk"
const SPRING_INN := "field_inn_spring"
const PINES := "field_night_pines"
const HERBAL := "field_herbal"
const STRAW := "field_straw"
const DUNGEON := "field_dungeon"
const COUNTS := {
	"field_pavilion": 14, "field_tribunal": 12, "field_old_shrine": 10, "field_jail_yard": 11,
	RAIN: 84, BRIDGE: 62, CAMP: 46, RUINS: 29, ARCHIVE: 21, MOON: 12,
	SNOW_ROAD: 34, PINES: 33, INN: 10, SPRING_INN: 10, HERBAL: 8, STRAW: 16, DUNGEON: 13,
	"field_snow": 31, "field_spring": 10, "field_jade": 9, "field_fire": 28,
	"field_gorge": 13, "field_academy": 11, "field_fort": 18, "field_vermilion": 24,
	"field_market": 9, "field_alley": 12,
}
const RATE := 30.0
const LIGHT := Color("ffe4a1")
const SPARK := Color("ff9140")
const COLD := Color("b5eeff")

var _stage := ""
var _time := 0.0
var _frame := -1
var _samples: Array[Vector4] = []
var _hearths := PackedFloat32Array()
var _tint := LIGHT
var _ashes := false


func read_fires(keys: Array, flags: Dictionary) -> int:
	_hearths.clear()
	for i in keys.size():
		if flags.get(keys[i], false):
			_hearths.append(0.26 + 0.27 * i)
	return _hearths.size()


func configure(stage: String, encounter: Dictionary, flags: Dictionary) -> void:
	_stage = stage
	var count: int = COUNTS.get(_stage, 0)
	_ashes = encounter.id == "t6_luoyang_fire" or stage in ["field_vermilion", "field_fire"]
	if _stage == ARCHIVE:
		if encounter.id == "t2_boss_yingchuan" and flags.get("FLAG_T2_SHRINE_FURNACE_BROKEN", false):
			_tint = COLD
		elif encounter.id == "t4_boss_peiwujiu_1" and not flags.get("FLAG_T4_HQ_POISON_BURNED", false):
			_tint = Color("d89aec")
	if _stage == RUINS and not _ashes:
		_tint = COLD
	if _stage in [DUNGEON, HERBAL]:
		_tint = COLD
	elif _stage == "field_spring":
		_tint = Color("ffbec8")
	elif _stage == INN:
		_tint = Color("ffd18f")
	elif _stage == SPRING_INN:
		_tint = Color("ffe7bf")
	for i in count:
		var n := float(i + 1)
		_samples.append(Vector4(fposmod(n * 0.618034, 1), fposmod(n * 0.414214, 1),
				fposmod(n * 0.754878, 1), fposmod(n * 0.324718, 1)))
	visible = not _samples.is_empty()
	queue_redraw()


func advance(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var next := floori(_time * RATE)
	if _frame != next:
		_frame = next
		queue_redraw()


func _draw() -> void:
	if size.x < 1 or size.y < 1:
		return
	if not _hearths.is_empty():
		_fireline()
		return
	match _stage:
		RAIN:
			_rain()
		SNOW_ROAD, PINES, "field_snow":
			_snow(0.67)
		BRIDGE:
			_snow()
			_lamp(Vector2(0.087, 0.218), 25)
			_lamp(Vector2(0.913, 0.218), 25)
		ARCHIVE:
			_archive()
		"field_gorge", "field_academy", "field_spring", "field_jade", "field_pavilion", "field_old_shrine":
			_leaves()
		"field_jail_yard":
			_lamp(Vector2(0.371, 0.226), 29)
			_lamp(Vector2(0.662, 0.226), 28)
			_dust()
		STRAW:
			_straw()
		DUNGEON:
			_dungeon()
		_:
			if _ashes:
				_cinders()
			else:
				_dust()


func _lamp(anchor: Vector2, reach: float) -> void:
	var source := size * anchor
	var pulse := 0.85 + sin(_time * 4.0 + source.x) * 0.08 + sin(7.1 * _time) * 0.06
	for layer in 4:
		var scale := (4.0 - layer) * 0.25
		draw_circle(source, reach * scale * pulse, Color(SPARK, 0.055 * pulse))


func _rain() -> void:
	for s in _samples:
		var stage := fposmod(s.z + _time * (0.91 + s.w * 0.52), 1.0)
		var floor_point := size * Vector2(s.x * 1.15 - 0.10, 0.31 + s.y * 0.63)
		var tone := Color(COLD, 0.10 + s.w * 0.16)
		if stage < 0.84:
			var height := floor_point.y * (1.0 - stage / 0.84)
			var end := floor_point + Vector2(0.33 * height, -height)
			var tail := Vector2(0.33, -1) * (12 + 13 * s.w)
			draw_line(end.round(), (end + tail).round(), tone, 1.0)
		else:
			var t := (stage - 0.84) / 0.16
			draw_set_transform(floor_point, 0, Vector2(1.0, 0.26))
			draw_arc(Vector2.ZERO, 3.0 + t * 12.0, 0.2, TAU - 0.35, 13,
					Color(COLD, (1.0 - t) * 0.32), 2.2)
			draw_set_transform(Vector2.ZERO)


func _snow(brightness := 1.0) -> void:
	var gust := 29.0 * sin(_time * 0.69)
	for s in _samples:
		var speed := 47 + s.w * 76
		var y := fposmod(s.y * size.y + speed * _time, size.y)
		var x := s.x * size.x - speed * _time * 0.63 + sin(s.z * TAU + _time * 2.1) * 12 + gust
		var at := Vector2(fposmod(x, size.x), y).round()
		var width := 1.0 + roundf(s.w * 2.0)
		var flake := Color("e4f1ff", brightness * (0.17 + s.w * 0.35))
		draw_rect(Rect2(at, Vector2(width, width)), flake)
		if width > 2:
			draw_line(at + Vector2(3, -2), at, Color(flake, 0.23), 1.3)


func _fireline() -> void:
	for x in _hearths:
		_lamp(Vector2(x, 0.217), 60.0 if _stage == CAMP else 32.0)
		if _stage in [MOON, STRAW]:
			for i in 12:
				var foot := size * Vector2(x, 0.226) + Vector2((i - 6) * 3, 0)
				var height := 5.0 + (1.0 + sin(_time * 6.0 + i * 1.72)) * 5.0
				draw_line(foot, foot - Vector2(height * 0.44, height), Color(SPARK, 0.45), 2.0)
				draw_line(foot, foot - Vector2(1.5, height * 0.41), Color(LIGHT, 0.68), 1.5)
	_cinders()


func _straw() -> void:
	# 未举火的营地只有风中断草，不提前在阵后出现火星。
	for s in _samples:
		var t := fposmod(_time * (0.121 + s.w * 0.12) + s.x, 1.0)
		var p := size * Vector2(1.08 - t * 1.21, 0.29 + 0.42 * s.z - t * 0.14)
		p.y += sin(t * TAU * 2 + s.y * 9.0) * (8 + 17 * s.w)
		var strand := Vector2.from_angle(t * TAU * 1.5 + s.z) * (3 + s.w * 5)
		draw_line(p.round(), (p + strand).round(), Color(LIGHT, 0.41 * sin(t * PI)), 1.5)


func _dungeon() -> void:
	# 当中留给人物与地面阵眼。潮光只在近边缘起落，不随牢门状态臆造火焰。
	for s in _samples:
		var gleam := fposmod(_time * (0.27 + s.w * 0.1) + s.x, 1.0)
		var spot := size * Vector2(0.023 + 0.086 * s.z, 0.36 + 0.39 * s.y)
		if s.x > 0.5:
			spot.x = size.x - spot.x
		var point := spot + Vector2(sin(_time * 1.41 + s.w * 8.0) * 6.0, 2.0 * gleam)
		draw_line(point.round(), (point + Vector2.RIGHT * (3 + s.w * 11)).round(),
			Color(_tint, 0.31 * sin(gleam * PI)), 1.2)


func _cinders() -> void:
	for i in _samples.size():
		var s := _samples[i]
		var t := fposmod(s.z + _time * (0.19 + 0.17 * s.w), 1.0)
		var base := size * Vector2(s.x, 0.30 + 0.6 * s.y)
		if not _hearths.is_empty():
			base = size * Vector2(_hearths[i % _hearths.size()], 0.225 + 0.08 * s.x)
			base.x += (s.y - 0.5) * (240.0 if _stage == CAMP else 47.0)
		var dx := -94.0 * t + 11 * sin(t * TAU + 11.3 * s.y)
		var dy := -t * (112.0 + 153.0 * s.w)
		var at := (base + Vector2(dx, dy)).round()
		var alpha := sin(t * PI) * 0.69
		var tint := Color(SPARK.lerp(LIGHT, s.z), alpha)
		draw_rect(Rect2(at, Vector2.ONE * (1.0 + roundf(s.w))), tint)
		if s.w > 0.53:
			draw_line(at, at + Vector2(4, 6), Color(SPARK, alpha * 0.5), 1.2)


func _archive() -> void:
	_lamp(Vector2(0.084, 0.20), 43)
	_lamp(Vector2(0.921, 0.20), 43)
	for s in _samples:
		var t := fposmod(s.w + _time * 0.105, 1.0)
		var pos := Vector2(0.32 + (s.x - 0.5) * 0.14 + 0.012 * sin(_time + s.y * TAU), 0.06 + t * 0.23)
		draw_rect(Rect2((size * pos).round(), Vector2(2, 2)), Color(_tint, sin(t * PI) * 0.39))


func _leaves() -> void:
	for s in _samples:
		var t := fposmod(s.z + _time * (0.061 + 0.04 * s.w), 1.0)
		var pos := Vector2(s.x * size.x + t * 117.0 + 34.0 * sin(TAU * t + s.y),
			t * size.y * (0.43 + s.y * 0.47))
		var tilt := sin(19.0 * t + s.x) * 1.2
		var leaf := _tint if _stage == "field_spring" else Color("f7c394" if _stage == "field_academy" else "8fca68")
		var ink := Color(leaf, 0.54 * sin(t * PI))
		var tip := Vector2.from_angle(tilt) * (1.6 + s.w * 2.2)
		draw_line((pos - tip).round(), (pos + tip).round(), ink, 2.1)


func _dust() -> void:
	for s in _samples:
		var t := fposmod(s.x + _time * (0.065 + 0.03 * s.w), 1.0)
		var at := size * Vector2(s.z, 0.41 - 0.24 * t + 0.30 * s.y)
		at.x += 22.0 * sin(t * TAU + s.w)
		var alpha := sin(t * PI) * (0.21 + 0.11 * cos(s.z * 17.0 + 2.5 * _time))
		draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(_tint, alpha))
