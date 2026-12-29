@tool
extends MeshInstance3D
## 原画草茎按实测根部贴在地形上，药圃、田畦、伏草和驳岸合在同一份静态网格。
## 无独立导航。能否伏身由区域草丛判断，关注的战斗随机序列完全不参与造景。
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Grid = preload("res://world/grid.gd")
const WHEAT := preload("res://world/view3d/shaders/wheat.gdshader")
const ROOTS := [276,272,272,272,578,581,581,581,890,885,887,882,1190,1191,1185,1197]
const ORIGINS := [0, 314, 627, 941, 1254]
const SHORE := ["herb_valley", "changshan_village", "jiwu_valley", "hangu", "yingchuan_academy", "beihai", "changshe_outskirts"]
const EDGES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _surface := SurfaceTool.new()
var _shader := ShaderMaterial.new()
var _random := RandomNumberGenerator.new()
var _count := 0
var _reserved := {}
var _walker := Vector2.INF


func cultivate(land: District) -> void:
	_random.seed = hash(land.id + "_stems")
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in land.sites.values():
		_reserved[cell] = true
	for y in Grid.SIZE.y:
		for x in Grid.SIZE.x:
			var tile := Vector2i(x, y)
			var ground := land.surface(tile)
			if ground == District.Surface.FIELD or ground == District.Surface.GRAIN:
				_plant(land, tile, ground)
	if land.id in SHORE:
		for cell in land.river_cells:
			_shore(land, cell)
	if _count == 0:
		return
	mesh = _surface.commit()
	_shader.shader = WHEAT
	_shader.set_shader_parameter("botany", load("res://art/river_flora.png"))
	material_override = _shader
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.68


func gust(active: bool) -> void:
	if mesh:
		_shader.set_shader_parameter("wind", 0.19 if active else 0.017)


## 同一片地表只换一个参数。角色脚边的茎叶向两侧拨开，根部、藏身格与通视均不动。
func brush_past(foot: Vector2) -> void:
	if not mesh or _walker == foot:
		return
	_walker = foot
	var at := Space.to_3d(foot, 1.0) if foot.is_finite() else Vector3.ZERO
	_shader.set_shader_parameter("walker", at)


func _plant(land: District, tile: Vector2i, ground: int) -> void:
	var hidden := land.concealed(Grid.middle(tile))
	var garden := not hidden and land.id in ["herb_valley", "jisheng_hall"]
	var grain := ground == District.Surface.GRAIN
	if _reserved.has(tile) and not hidden:
		return
	var row := 0 if hidden else (2 if garden else 1)
	var height := 1.05 if hidden else (0.49 if garden else 0.80 if grain else 0.54)
	var variant := _random.randi_range(0, 3) if hidden else posmod(int(tile.x / 4) + tile.y, 4)
	var density := 4 if hidden else 3
	for i in density:
		var shift := Vector2(0.23 + (i % 2) * 0.47, 0.26 + (i >> 1) * 0.5)
		if not hidden and i == 2:
			shift.x = 0.53
		shift += Vector2(_random.randf_range(-0.09, 0.09), _random.randf_range(-0.09, 0.09))
		var point := (Vector2(tile) + shift) * Grid.TILE
		var root := Space.to_3d(point, Space.ground_y(land, point) - 0.012)
		var slot := 4 * row + (variant if i < 2 or not hidden else _random.randi_range(0, 3))
		var tall := height * _random.randf_range(0.86, 1.23)
		_add(root, slot, tall, tall * _random.randf_range(0.87, 1.08), true)


func _shore(land: District, cell: Vector2i) -> void:
	if _random.randf() > (0.66 if land.id == "herb_valley" else 0.41):
		return
	for dir: Vector2i in EDGES:
		var shore := land.surface(cell + dir)
		if shore not in [District.Surface.GRASS, District.Surface.PATH, District.Surface.EARTH, District.Surface.STONE]:
			continue
		var at := Space.tile_center(cell, Space.WATER_LEVEL - 0.04)
		at += Vector3(dir.x, 0, dir.y) * 0.36
		var extent := _random.randf_range(0.72, 1.33)
		_add(at, _random.randi_range(12, 15), extent * 0.93, extent * 1.17, false)
		if _random.randf() < 0.55:
			_add(at + Vector3(0.31, 0, -0.1), _random.randi_range(0, 3), 0.94, 0.83, true)
		return


func _add(point: Vector3, frame: int, height: float, width: float, bends: bool) -> void:
	var col := frame % 4
	var row := frame >> 2
	var cell_h: float = ORIGINS[row + 1] - ORIGINS[row]
	var contact: float = (ROOTS[frame] - ORIGINS[row]) / cell_h
	var flip := _random.randf() > 0.5
	var tint := _random.randf_range(0.63, 1.0)
	var sway := 1.0 if bends else 0.0
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		var tx: float = 1.0 - corner.x if flip else corner.x
		var u := lerpf(ORIGINS[col] + 2, ORIGINS[col + 1] - 2, tx)
		var v := lerpf(ORIGINS[row] + 2, ORIGINS[row + 1] - 2, corner.y)
		_surface.set_uv(Vector2(u, v) / float(ORIGINS[4]))
		_surface.set_uv2(Vector2(point.x, point.z))
		_surface.set_color(Color((1.0 - corner.y) * sway, tint, sway))
		_surface.set_normal(Vector3(0, 0.8, 0.6))
		_surface.add_vertex(point + Vector3((corner.x - 0.5) * width, (contact - corner.y) * height, 0.0))
	_count += 1
