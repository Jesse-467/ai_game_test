extends Node3D
## 火把跟着每一帧实测的火绳端点，视野扇面直接画 NightWatch 用于捕获的同一圈顶点。
const Cast = preload("res://art/chapter_cast.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Embers = preload("res://world/view3d/embers.gd")
const District = preload("res://world/district.gd")
const Library = preload("res://art/art_library.gd")
const HEIGHT := 1.71
const TIPS := [
	Vector2(274, 57), Vector2(591, 57), Vector2(904, 57), Vector2(1217, 57),
	Vector2(276, 375), Vector2(589, 374), Vector2(903, 374), Vector2(1217, 376),
	Vector2(275, 689), Vector2(589, 687), Vector2(905, 687), Vector2(1216, 689),
	Vector2(275, 1001), Vector2(589, 1000), Vector2(905, 1001), Vector2(1217, 1002)
]
const FIRST := {"guangzong_camp": 0, "changshe_outskirts": 4, "luoyang": 8, "changan": 12}

var _land: District
var _frames: Array[Texture2D] = []
var _holds := PackedVector2Array()
var _soles := PackedVector2Array()
var _tip := Node3D.new()
var _flame := OmniLight3D.new()
var _surface := ImmediateMesh.new()
var _cone := MeshInstance3D.new()
var _previous := PackedVector2Array()
var _phase := 0.0


func build(land: District, stock: Materials, art: Library, order: int) -> void:
	_land = land
	_phase = 2.43 * order
	var first: int = FIRST.get(land.id, 8)
	if land.id == "luoyang" and land.season == "T5":
		first = 12
	for index in range(first, first + 4):
		var tile := art.sheets.tile("night_patrol", index) as AtlasTexture
		_frames.append(tile)
		var anchor := Cast.pivot("", tile, false)
		_soles.append(anchor)
		var area := tile.region
		var local: Vector2 = TIPS[index] - area.position - area.size * anchor
		_holds.append(Vector2(local.x, -local.y) * (HEIGHT / area.size.y))
	add_child(_tip)
	_tip.add_child(_flame)
	_flame.light_color = Color("ff8e2b")
	_flame.omni_range = 6.2
	_flame.shadow_enabled = false
	Embers.light(_tip, Vector3.ZERO, 0.539, 0.08)
	_cone.mesh = _surface
	_cone.material_override = stock.material("patrol_cone")
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cone)


func present(guard: Dictionary, time: float, place: Callable) -> void:
	show()
	var stride := clampi(floori(float(guard.stride) * 4.0), 0, 3)
	var anchor := _soles[stride]
	var foot: Vector2 = guard.pos
	var left: bool = guard.left
	place.call(foot, _frames[stride], HEIGHT, left, 0.0, Color.WHITE, anchor.y, anchor.x)
	var socket := _holds[stride]
	var hand := Vector3(-socket.x if left else socket.x, socket.y, 0.021)
	_tip.position = _ground(foot) + hand
	_flame.light_energy = 2.4 + sin(time * 9.0 + _phase) * 0.35
	var polygon: PackedVector2Array = guard.light
	if _previous != polygon:
		_footprint(polygon)
		_previous = polygon


func _footprint(polygon: PackedVector2Array) -> void:
	_surface.clear_surfaces()
	if polygon.size() < 3:
		return
	_surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.surface_set_normal(Vector3.UP)
	var center := _ground(polygon[0]) + Vector3.UP * 0.046
	var previous := _ground(polygon[1]) + Vector3.UP * 0.046
	var spans := float(polygon.size() - 2)
	for k in range(2, polygon.size()):
		var point := _ground(polygon[k]) + Vector3.UP * 0.046
		# UV 从火把处收束为零，只在实际警戒线处达到外弧。
		_surface.surface_set_uv(Vector2.ZERO)
		_surface.surface_add_vertex(center)
		_surface.surface_set_uv(Vector2((k - 2) / spans, 1.0))
		_surface.surface_add_vertex(previous)
		_surface.surface_set_uv(Vector2((k - 1) / spans, 1.0))
		_surface.surface_add_vertex(point)
		previous = point
	_surface.surface_end()


func _ground(at: Vector2) -> Vector3:
	return Space.to_3d(at, Space.ground_y(_land, at))
