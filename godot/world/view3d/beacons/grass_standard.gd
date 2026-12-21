@tool
extends Node3D
## 波才中帐现有旗位。东南风起时黄幡向西北扬起，战后只余缠在杆上的布幅。
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Grid = preload("res://world/grid.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const HEIGHT := 3.154
const SEGMENTS := 12
const STRIPS := [0.0, 0.063, 0.114, 0.854, 0.908, 1.0]
var _cloth := ImmediateMesh.new()
var _bounds: Rect2
var _wind := false
var _fallen := false
var _arrived := false
var _progress := 0.0
var _stamp := -1


func build(land: District, area: Rect2i, mats: Materials) -> void:
	name = "BocaiStandard"
	set_meta(&"curtain", true)
	var foot := Grid.bounds(area).get_center()
	position = Space.to_3d(foot, Space.ground_y(land, foot))
	_bounds = Grid.bounds(area).grow(Grid.TILE * 5.0)
	var kit := Workshop.new(mats)
	kit.drum(self, Vector3.UP * 0.118, 0.488, 0.236, "stone_wall")
	kit.drum(self, Vector3.UP * (HEIGHT * 0.5 + 0.123), 0.121, HEIGHT + 0.025, "wood_dark")
	for h: float in [0.257, 1.753, 3.134]:
		kit.drum(self, Vector3.UP * h, 0.173, 0.108, "bronze")
	kit.bead(self, Vector3.UP * (HEIGHT + 0.16), Vector3(0.224, 0.262, 0.224), "bronze")
	kit.flush()
	var sheet := MeshInstance3D.new()
	sheet.mesh = _cloth
	sheet.custom_aabb = AABB(Vector3(-1.981, 0.18, -0.89), Vector3(2.134, 3.182, 1.291))
	var silk := StandardMaterial3D.new()
	silk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	silk.albedo_texture = mats.texture("tent_canvas")
	silk.vertex_color_use_as_albedo = true
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk.roughness = 0.946
	sheet.material_override = silk
	add_child(sheet)


func sync(flags: Dictionary) -> void:
	var won: bool = flags.get("FLAG_T2_BOCAI_DEFEATED", false)
	var gust: bool = flags.get("FLAG_T2_ROAD_CLEAR", false) and not won
	if _arrived and won == _fallen and gust == _wind:
		return
	_fallen = won
	_wind = gust
	if not _arrived or not won:
		_progress = 1.0 if won else 0.0
	_arrived = true
	_drape(0.0)


func advance(delta: float, time: float, area: Rect2) -> void:
	if not _wind and (not _fallen or _progress >= 1.0):
		return
	if not area.intersects(_bounds):
		if _fallen:
			_progress = 1.0
			_drape(time)
		return
	var sample := floori(time * 16.0)
	if _fallen:
		_progress = minf(1.0, _progress + delta * 0.824)
	if sample == _stamp and _progress < 1.0:
		return
	_stamp = sample
	_drape(time)


func _drape(time: float) -> void:
	_cloth.clear_surfaces()
	_cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in SEGMENTS:
		for j in STRIPS.size() - 1:
			var tint := Color("e5ac48")
			if j in [0, 4] or x == 0:
				tint = Color("98531f")
			elif j in [1, 3]:
				tint = Color("ffdf89")
			elif x in [2, 3, 8]:
				tint = Color("d2832a")
			var a := x / float(SEGMENTS)
			var b := (x + 1) / float(SEGMENTS)
			var top: float = STRIPS[j]
			var low: float = STRIPS[j + 1]
			for uv: Vector2 in [Vector2(a, top), Vector2(a, low), Vector2(b, top),
					Vector2(b, top), Vector2(a, low), Vector2(b, low)]:
				_cloth.surface_set_color(tint.darkened(_progress * 0.35))
				_cloth.surface_set_normal(Vector3.BACK)
				_cloth.surface_set_uv(uv)
				_cloth.surface_add_vertex(_fold(uv, time))
	_cloth.surface_end()


func _fold(uv: Vector2, time: float) -> Vector3:
	var settle := smoothstep(0.04, 1.0, _progress)
	var gust := (1.0 if _wind else 0.32) * (1.0 - settle)
	var cycle := time * 6.318 - uv.x * 6.271
	var curl := sin(cycle) * 0.113 + cos(1.723 * cycle + uv.y) * 0.065
	var length := lerpf(1.14 + gust * 0.539, 0.237, settle)
	var fringe := 0.083 * cos(40 * uv.x) * uv.y * uv.y
	var y := HEIGHT - 0.13 - settle * 1.421 - uv.y * 1.062
	y += (0.062 * sin(cycle) * gust - 0.048 - 0.191 * (1.0 - gust)) * uv.x + fringe
	return Vector3(-0.05 - length * uv.x, y, uv.x * (curl - 0.251) * gust)
