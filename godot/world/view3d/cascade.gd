@tool
extends Node3D
## 水帘以崖口的蓝图宽度生成曲面。水珠一次提交，遮挡只处理站在水帘后的角色所在小段。
const Veil := preload("res://world/view3d/shaders/cascade.gdshader")
const Foam := preload("res://world/view3d/shaders/falls_foam.gdshader")
const Spray := preload("res://world/view3d/shaders/falls_spray.gdshader")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Stock = preload("res://world/view3d/pixel_materials.gd")
const CROSS_SECTION := [
	Vector3(-1.0, 3.29, 0.0), Vector3(-0.661, 3.24, 0.072), Vector3(-0.422, 3.01, 0.15),
	Vector3(-0.216, 2.36, 0.347), Vector3(-0.091, 1.387, 0.605), Vector3(0.04, 0.36, 0.866),
	Vector3(0.068, Space.WATER_LEVEL - 0.04, 1.0)
]
var _surface: ShaderMaterial
var _span := 0.0
var _area := Rect2()
var _cover := 0.0
var _last := -1.0


func build(area: Rect2i, stock: Stock) -> void:
	_area = Grid.bounds(area)
	_span = float(area.size.x)
	position = Space.rect_center(area)
	_sheet()
	_spray()
	_foam()
	var kit := Workshop.new(stock)
	# 水从两侧石肩间冲出，岸石下缘穿过水面，不占水帘后的通道。
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var local := Vector3(side * (_span * 0.5 + 0.42 + i * 0.29), 0.07 + absf(sin(i)) * 0.15, 0.197 + i * 0.143)
			kit.rock(self, local, Vector3(1.13 - 0.124 * i, 1.16 - 0.11 * i, 0.986),
				"moss_rock" if i % 3 else "stone_coping", Vector3(0.064, side * i * 0.457, side * 0.22))
	kit.flush()


func follow(hero: Vector2, delta: float) -> void:
	var distance := hero.y - _area.get_center().y
	var beneath := absf(hero.x - _area.get_center().x) < _area.size.x * 0.5 + Grid.TILE * 0.38
	var obscured := beneath and distance < 0.32 * Grid.TILE and distance > -Grid.TILE * 4.8
	var next := move_toward(_cover, 1.0 if obscured else 0.0, delta * 7.4)
	if next != _cover:
		_cover = next
		_surface.set_shader_parameter("clearance", _cover)
	var center := (hero.x - _area.position.x) / _area.size.x
	if next > 0.0 and not is_equal_approx(center, _last):
		_last = center
		_surface.set_shader_parameter("passage", center)


func _sheet() -> void:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strands := ceili(_span * 6.0)
	for strip in strands:
		var a := float(strip) / strands
		var b := float(strip + 1) / strands
		for layer in CROSS_SECTION.size() - 1:
			var top: Vector3 = CROSS_SECTION[layer]
			var bottom: Vector3 = CROSS_SECTION[layer + 1]
			_vertex(sheet, a, top)
			_vertex(sheet, b, top)
			_vertex(sheet, b, bottom)
			_vertex(sheet, a, top)
			_vertex(sheet, b, bottom)
			_vertex(sheet, a, bottom)
	sheet.generate_normals()
	sheet.index()
	_surface = ShaderMaterial.new()
	_surface.shader = Veil
	_surface.set_shader_parameter("span", _span)
	var curtain := MeshInstance3D.new()
	curtain.mesh = sheet.commit()
	curtain.material_override = _surface
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(curtain)


func _vertex(sheet: SurfaceTool, u: float, section: Vector3) -> void:
	var seam := sin(u * 14.77) * 0.084 + sin(u * 39.19) * 0.053
	var extent := _span * (0.966 + section.z * 0.065)
	sheet.set_uv(Vector2(u, section.z))
	sheet.add_vertex(Vector3((u - 0.5) * extent, section.y + seam * (1.0 - section.z), section.x + seam))


func _foam() -> void:
	var surface := PlaneMesh.new()
	surface.size = Vector2(_span * 1.49, 2.66)
	var froth := MeshInstance3D.new()
	var shader := ShaderMaterial.new()
	shader.shader = Foam
	shader.render_priority = 1
	froth.mesh = surface
	froth.material_override = shader
	froth.position = Vector3(0, Space.WATER_LEVEL + 0.024, 0.771)
	froth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(froth)


func _spray() -> void:
	var cloud := MultiMesh.new()
	cloud.mesh = BoxMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.instance_count = ceili(_span * 19.0)
	var seed_source := RandomNumberGenerator.new()
	seed_source.seed = hash(_area)
	for i in cloud.instance_count:
		var x := _span * ((i + 0.5) / cloud.instance_count - 0.5)
		var at := Vector3(x, Space.WATER_LEVEL, seed_source.randf_range(0.09, 0.476))
		cloud.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		cloud.set_instance_custom_data(i, Color(seed_source.randf(), seed_source.randf(),
			seed_source.randf(), seed_source.randf()))
	var mist := MultiMeshInstance3D.new()
	mist.multimesh = cloud
	mist.extra_cull_margin = 1.4
	var shader := ShaderMaterial.new()
	shader.shader = Spray
	shader.render_priority = 2
	mist.material_override = shader
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
