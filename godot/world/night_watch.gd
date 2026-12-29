extends RefCounted
## The same polygon drives the torchlight overlay and the encounter trigger.
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
const Luoyang = preload("res://world/regions/luoyang.gd")
const District = preload("res://world/district.gd")
const Navigation = preload("res://world/navigation.gd")
const Grid = preload("res://world/grid.gd")
const DISTANCE := 4.5 * Grid.TILE
const APERTURE := deg_to_rad(65.0) / 2.0
const TRAILS := [Vector4i(78, 85, 19, 0), Vector4i(84, 92, 12, 4)]
const RIDGE := Rect2i(76, 5, 18, 24)

var active := false
var wind := false
var _zone := Rect2i()
var _district: District
var visible_guards: Array[Dictionary] = []
var _time := 0.0
var _delay := 0.0
var _waiting_for_exit := false
var _east := PackedVector2Array()
var _west := PackedVector2Array()


func _init() -> void:
	for i in 21:
		var angle := (i * 0.1 - 1.0) * APERTURE
		_east.append(Vector2.from_angle(angle))
		_west.append(Vector2.from_angle(PI + angle))


func refresh(state: Dictionary, district: District) -> void:
	var flags: Dictionary = state.worldFlags
	if _district != district:
		_district = district
		visible_guards.clear()
		_time = 0.0
	active = false
	wind = false
	var previous := _zone
	var trails: Array = []
	match district.id:
		"guangzong_camp":
			active = flags.get("FLAG_T1_NIGHT_ALERT", false) and not flags.get("FLAG_T1_BOSS_WON", false)
			_zone = RIDGE
			if active and not flags.get("FLAG_T1_PATROL_CLEARED", false):
				trails = TRAILS
		"changshe_outskirts":
			active = flags.get("FLAG_T2_ROAD_CLEAR", false) and not flags.get("FLAG_T2_BOCAI_DEFEATED", false)
			wind = active
			_zone = Changshe.CAMP
			if active and not flags.get("FLAG_T2_PATROL_CLEARED", false):
				trails = Changshe.TRAILS
		"changan":
			if flags.get("FLAG_T7_AID_CAI", false) and not flags.get("FLAG_T7_DISGUISED", false) \
					and not flags.get("FLAG_T7_JAIL_POISONED", false) and not flags.get("FLAG_T7_JAIL_BROKEN", false):
				_zone = district.grounds.prison
				var clothes := district.point("t7_disguise")
				trails = [Vector4i(clothes.x - 1, clothes.x + 9, clothes.y - 1, 2)]
			active = not trails.is_empty()
		"luoyang":
			if district.season == "T4" and flags.get("FLAG_T4_BEIHAI_DEPART", false) \
					and not flags.get("FLAG_T4_SUBSTITUTED", false) and not flags.get("FLAG_T4_COUP", false):
				_zone = district.grounds.post
				trails = Luoyang.post_guards(district)
			elif district.season == "T5" and not flags.get("FLAG_T5_CURFEW_CLEAR", false):
				_zone = Luoyang.CURFEW
				trails = Luoyang.CURFEW_GUARDS
			elif district.season == "T5" and flags.get("FLAG_T5_GAOSHUN_MET", false) \
					and not flags.get("FLAG_T5_MEIWU_NEWS", false) and not flags.get("FLAG_T5_KITCHEN_POISONED", false):
				_zone = Luoyang.RESIDENCE
				trails = Luoyang.RESIDENCE_GUARDS
			active = not trails.is_empty()
	if previous != _zone:
		visible_guards.clear()
		_time = 0.0
	if trails.is_empty():
		visible_guards.clear()
	elif visible_guards.is_empty():
		for trail in trails:
			visible_guards.append({"trail": trail, "pos": Grid.at(trail.x, trail.z),
				"left": false, "stride": 0.0, "light": PackedVector2Array()})
		_waiting_for_exit = false
		_delay = 1.0


func restricted(position: Vector2) -> bool:
	return active and _zone.has_point(Grid.cell(position))


## 只有尚有巡兵时，伏草才需向玩家反馈藏身状态。与发现判定共用同一格界。
func in_cover(position: Vector2) -> bool:
	return not visible_guards.is_empty() and _district.concealed(position)


func step(delta: float, hero: Vector2, land: Navigation, visible := Rect2()) -> bool:
	if visible_guards.is_empty():
		return false
	_time += delta
	_delay = maxf(0.0, _delay - delta)
	var noticed := false
	var covered := in_cover(hero)
	var envelope := visible.grow(DISTANCE + Grid.TILE) if visible.has_area() else Rect2()
	for guard in visible_guards:
		if not _advance(guard, land, hero, envelope):
			continue
		if not covered and (Geometry2D.is_point_in_polygon(hero, guard.light) or hero.distance_to(guard.pos) < 16.0):
			noticed = true
	if not noticed:
		_waiting_for_exit = false
	elif _delay <= 0.0 and not _waiting_for_exit:
		_waiting_for_exit = true
		_delay = 4.0
		return true
	return false


func _advance(guard: Dictionary, land: Navigation, hero: Vector2, visible: Rect2) -> bool:
	var trail: Vector4i = guard.trail
	var progress := fposmod((_time + trail.w) / 5.4, 2.0)
	var distance := minf(progress, 2.0 - progress)
	guard.pos = Grid.at(trail.x, trail.z).lerp(Grid.at(trail.y, trail.z), distance)
	guard.left = progress > 1.0
	guard.stride = fposmod(distance * (trail.y - trail.x) * Grid.TILE / 36.0, 1.0)
	# 远处只推进真实巡路。能照到玩家或在镜头范围内时才裁出完整视野扇面。
	if visible.has_area() and not visible.has_point(guard.pos) and hero.distance_squared_to(guard.pos) > DISTANCE * DISTANCE:
		if not guard.light.is_empty():
			guard.light = PackedVector2Array()
		return false
	var points := PackedVector2Array([guard.pos])
	var beams := _west if guard.left else _east
	var origin: Vector2 = guard.pos
	for ray in beams:
		points.append(land.light_tip(origin, origin + ray * DISTANCE, _district.concealed))
	guard.light = points
	return true
