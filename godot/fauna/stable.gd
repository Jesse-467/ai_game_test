extends RefCounted
## 长社中营。两列缰绳分在草棚两边，松缰后各自沿空地向外逃，不取道巡兵横道。
## 落点随草棚实物移动。厩内不放置居民，不改哨兵视野、通行或战斗结果。

const Flock = preload("res://fauna/flock.gd")
const Grid = preload("res://world/grid.gd")
const FIRE := "FLAG_T2_FIRE_MIDDLE"
const VICTORY := "FLAG_T2_BOCAI_DEFEATED"
const BAYS := [
	{"id": "tether_west", "stall": Rect2i(-3, -1, 2, 3), "refuge": Rect2i(-5, -1, 2, 3)},
	{"id": "tether_east", "stall": Rect2i(2, -1, 2, 2), "refuge": Rect2i(3, -3, 2, 2)}
]

var pens: Array[Rect2i] = []
var _center: Vector2i
var _tethered := {}


func _init(map_id: String, location: Dictionary) -> void:
	if map_id != "changshe_outskirts":
		return
	for site in location.get("npcs", []):
		if site.id != "t2_fire_middle":
			continue
		_center = Vector2i(site.x, site.y)
		for bay in BAYS:
			pens.append(_area(bay.stall).merge(_area(bay.refuge)))
		break


func _area(relative: Rect2i) -> Rect2i:
	return Rect2i(_center + relative.position, relative.size)


func populate(flags: Dictionary, spawn: Callable) -> void:
	if pens.is_empty():
		return
	var scattered: bool = flags.get(FIRE, false)
	for bay in BAYS:
		var refuge := _area(bay.refuge)
		# 已经点燃的旧档直接从避火一端安置，不在棚前重放逃散。
		var start := refuge if scattered else _area(bay.stall)
		var flock: Flock = spawn.call([bay.id, start, ["horse"]])
		if flock == null or scattered or flags.get(VICTORY, false):
			continue
		_tethered[flock] = refuge
		for horse in flock.members:
			horse.restless(true)


## 松缰后的活动框才需要重建街区索引。
func update(flags: Dictionary) -> bool:
	if _tethered.is_empty():
		return false
	var fire: bool = flags.get(FIRE, false)
	if not fire and not flags.get(VICTORY, false):
		return false
	for flock: Flock in _tethered:
		for horse in flock.members:
			horse.restless(false)
		if fire:
			flock.scatter(_tethered[flock], Grid.middle(_center))
	_tethered.clear()
	return fire
