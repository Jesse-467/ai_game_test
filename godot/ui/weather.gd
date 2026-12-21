extends Control
## Frame-independent snow, peach blossoms and sparks. Particle paths repeat
## analytically and never consume combat RNG or enter the campaign save.

const PARTICLES := 86
const SNOW := Color("ecf5ff")
const BLOSSOM := Color("ffbacb")
const EMBER := Color("ffb450")

var climate := "winter":
	set(value):
		if climate != value:
			climate = value
			queue_redraw()
var gust := false
var changshe_fires := 0
var shelter := Rect2()
var _roofs: Array[PackedVector2Array] = []
var _clock := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func cover(rooms: Array[Rect2], rig) -> void:
	_roofs.clear()
	for room in rooms:
		if not rig.area().intersects(room):
			continue
		var polygon := PackedVector2Array()
		for corner in [room.position, Vector2(room.end.x, room.position.y),
				room.end, Vector2(room.position.x, room.end.y)]:
			polygon.append(rig.project(corner, 0.2))
		_roofs.append(polygon)


func _sheltered(point: Vector2) -> bool:
	if shelter.has_point(point):
		return true
	for roof in _roofs:
		if Geometry2D.is_point_in_polygon(point, roof):
			return true
	return false


func _process(delta: float) -> void:
	if is_visible_in_tree() and climate not in ["vault", "overcast", "moon"]:
		_clock += delta
		queue_redraw()


func _draw() -> void:
	if climate in ["vault", "overcast", "moon"]:
		return
	if gust and changshe_fires > 0:
		_changshe_glow()
	var fire := climate in ["war_camp", "fire", "siege", "sunset"]
	var rainy := climate in ["storm", "rain"]
	var summer := climate in ["summer", "pine", "coast", "mist", "evening"]
	var autumn := climate in ["autumn", "curfew", "dust"]
	var spring := climate.begins_with("spring")
	var base := EMBER if fire else (BLOSSOM if spring else SNOW)
	if summer:
		base = Color("e1da97") if gust else Color("fffac9")
	elif autumn:
		base = Color("d49c52")
	for i in (PARTICLES * 2 if climate == "storm" else PARTICLES):
		var frequency := 0.55 + (i % 11) * 0.09
		var wobble := _clock * frequency + i * 6.27
		var wind := 14.0 * _clock + sin(wobble) * (16 if spring else 9)
		var fall := (21.0 + (i * 19 % 26)) * _clock * (-0.86 if fire else 1.0)
		if gust:
			wind = -_clock * (143.0 + i % 7 * 17) + sin(wobble) * 8.0
			fall = -_clock * (90.0 + i % 5 * 12)
		elif rainy:
			wind = -_clock * (70.0 + i % 7 * 6)
			fall = _clock * (380.0 + i % 5 * 35)
		elif summer:
			wind *= 0.5
			fall = -fall * 0.21
		var point := Vector2(fposmod(i * 491.0 + wind, size.x + 1.0),
			fposmod(i * 181.0 + fall, size.y + 1.0)).round()
		if _sheltered(point):
			continue
		if rainy:
			draw_line(point, point + Vector2(2, -11 - i % 6), Color("b6d9ed88"), 1)
			continue
		if summer and not gust and i % 4 != 0:
			continue
		var extent := 2 + int(i % 4 == 0)
		var tint := Color(base, 0.58 + sin(wobble) * 0.25)
		draw_rect(Rect2(point, Vector2(extent, extent)), tint)
		if gust:
			draw_line(point, point + Vector2(5, 3), Color(base, 0.45), 1.5)
		elif spring or autumn:
			var tip := Vector2(2, 1 if sin(wobble * 2.0) > 0 else -2)
			draw_rect(Rect2(point + tip, Vector2(2, 2)), tint)
		elif fire:
			draw_rect(Rect2(point + Vector2(-1, -1), Vector2(5, 5)), Color(base, tint.a * 0.2))


## 四边只表现火势数量，不指向未发现的草垛。中央与界面文字不蒙色。
func _changshe_glow() -> void:
	var short_edge := minf(size.x, size.y)
	if short_edge < 1.0:
		return
	var strength := clampi(changshe_fires, 1, 3)
	var band := short_edge * (0.084 + 0.024 * strength)
	var amber := Color("ed5322")
	amber.a = strength * (0.049 + 0.003 * sin(_clock * 2.137))
	var clear := Color(amber, 0.0)
	var outside := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var inset := Rect2(Vector2.ZERO, size).grow(-band)
	var shades := PackedColorArray([amber, amber, clear, clear])
	for i in 4:
		var a: Vector2 = outside[i]
		var b: Vector2 = outside[(i + 1) % 4]
		draw_polygon(PackedVector2Array([a, b, b.clamp(inset.position, inset.end),
			a.clamp(inset.position, inset.end)]), shades)
