extends RefCounted
## 每次进城创建一份居民日程和动物群。共用通行网，但都不持有主角的移动控制权。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Escort = preload("res://town/escort.gd")
const Crowd = preload("res://town/crowd.gd")
const Wildlife = preload("res://fauna/wildlife.gd")
const Navigation = preload("res://world/navigation.gd")

var escort := Escort.new()
var town := Crowd.new()
var wildlife := Wildlife.new()


func setup(location: Dictionary, state: Dictionary, navigation: Navigation, land: District) -> void:
	var decor := _foreground(land)
	escort.setup(location, state, navigation)
	town.setup(location.id, state, navigation.route, navigation.stand, location,
		navigation.can_stand, navigation.clear_segment, decor)
	wildlife.setup(location.id, state, navigation.stand, navigation.route, location,
		navigation.can_stand, navigation.clear_segment, decor, town.people)


## 避开高大灌木和散堆的底部与北侧。只参与居民驻足偏好，不改变地表通行。
static func _foreground(land: District) -> Array[Rect2]:
	var decor: Array[Rect2] = []
	for item in land.objects:
		if item.architecture or item.canopy or item.footprint.has_area() or item.size_m.y < 0.76:
			continue
		if not Grid.BOUNDS.has_point(Grid.cell(item.anchor)):
			continue
		var reach := Vector2(item.size_m.x * 0.42, item.size_m.y * 0.84) * Grid.TILE
		var area := Rect2(item.anchor - reach, Vector2(reach.x * 2.0, reach.y + Grid.TILE * 0.16))
		decor.append(area)
	return decor


func tick(delta: float, player: Vector2, visible: Rect2) -> void:
	escort.tick(delta, player, visible, town.people, wildlife.animals)
	town.tick(delta, player, visible, wildlife.animals, escort.people)
	wildlife.tick(delta, player, visible, town.people, escort.people)
