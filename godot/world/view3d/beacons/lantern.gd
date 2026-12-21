@tool
extends Node3D
## 朱雀门城内孤灯。灯杆落在蓝图已占用的柱脚，灯悬在通道上方，不新增碰撞。
const District = preload("res://world/district.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const HOOK := 3.201
const SITE := "t7_epilogue"
const CORD_STEPS := 20

var _swing: Node3D
var _tassel: Node3D
var _paper: StandardMaterial3D
var _halo: OmniLight3D
var _bounds: Rect2
var _lit := 0.0
var _target := 0.0
var _secured := false
var _settled := false
var _time := 0.0
var _last_time := -INF


func build(stage: Node3D, district: District, mats: Materials, piers: Array[Rect2i]) -> bool:
	var marker := district.point(SITE)
	if not Grid.BOUNDS.has_point(marker):
		return false
	var left := Rect2i()
	var right := Rect2i()
	for pier in piers:
		if pier.end.x <= marker.x and (not left.has_area() or pier.end.x > left.end.x):
			left = pier
		if pier.position.x > marker.x and (not right.has_area() or pier.position.x < right.position.x):
			right = pier
	if not left.has_area() or not right.has_area():
		return false
	var craft := Workshop.new(mats)
	var a := _post(stage, district, left, craft, 1.0)
	var b := _post(stage, district, right, craft, -1.0)
	var center := Space.tile_center(marker)
	var t := clampf((center.x + 0.764 - a.x) / (b.x - a.x), 0.16, 0.84)
	_bounds = Grid.bounds(left.merge(right)).grow(Grid.TILE * 5.3)
	var cord := Node3D.new()
	cord.name = "SilkCord"
	stage.add_child(cord)
	var start := a
	for i in CORD_STEPS:
		var p := _sag(a, b, (i + 1) / float(CORD_STEPS))
		craft.strip(cord, start, p, 0.027, "wood_dark", true)
		start = p
	name = "GateLantern"
	set_meta(&"curtain", true)
	set_meta(&"site", SITE)
	position = _sag(a, b, t)
	_fixture(craft)
	_shade(mats)
	craft.flush()
	return true


func _post(stage: Node3D, district: District, area: Rect2i, craft: Workshop, side: float) -> Vector3:
	var column := Node3D.new()
	var contact := Grid.bounds(area).get_center()
	column.name = "WestPost" if side > 0.0 else "EastPost"
	column.position = Space.to_3d(contact, Space.ground_y(district, contact))
	column.set_meta(&"curtain", true)
	stage.add_child(column)
	craft.drum(column, Vector3.UP * 0.083, 0.714, 0.166, "stone_wall")
	craft.drum(column, Vector3.UP * 0.228, 0.524, 0.17, "stone_coping")
	craft.drum(column, Vector3.UP * (HOOK * 0.5 + 0.15), 0.175, HOOK - 0.16, "carved")
	for y: float in [0.319, 0.47, 2.809, HOOK]:
		craft.drum(column, Vector3.UP * y, 0.225, 0.076, "bronze")
		craft.band(column, Vector3.UP * (y + 0.044), 0.236, 0.026, "gold_trim")
	craft.strip(column, Vector3(0, 2.865, 0), Vector3(side * 0.259, HOOK, 0), 0.061, "wood_warm")
	craft.box(column, Vector3.UP * HOOK, Vector3(0.688, 0.082, 0.14), "wood_dark")
	craft.bead(column, Vector3.UP * (HOOK + 0.148), Vector3(0.207, 0.221, 0.207), "bronze")
	craft.band(column, Vector3.UP * (HOOK + 0.156), 0.233, 0.033, "patina")
	return column.position + Vector3(side * 0.262, HOOK, 0)


func _sag(a: Vector3, b: Vector3, t: float) -> Vector3:
	var sag := minf(0.397, (b.x - a.x) * 0.041)
	return a.lerp(b, t) - Vector3.UP * (4.0 * t * (1.0 - t) * sag)


func _fixture(craft: Workshop) -> void:
	_swing = Node3D.new()
	add_child(_swing)
	craft.band(_swing, Vector3.DOWN * 0.066, 0.153, 0.022, "bronze", Vector3(PI * 0.5, 0, 0))
	craft.drum(_swing, Vector3.DOWN * 0.146, 0.125, 0.094, "gold_trim")
	for i in 8:
		var angle := i * TAU / 8.0
		var ray := Vector3(sin(angle), 0, cos(angle))
		var shoulder := ray * 0.281 + Vector3.DOWN * 0.253
		var heel := ray * 0.243 + Vector3.DOWN * 0.812
		craft.strip(_swing, Vector3.DOWN * 0.139, shoulder, 0.049, "bronze")
		craft.strip(_swing, shoulder, heel, 0.026, "wood_dark")
		craft.strip(_swing, heel, Vector3.DOWN * 0.872, 0.046, "bronze")
		craft.bead(_swing, shoulder, Vector3.ONE * 0.056, "gold_trim")
	craft.drum(_swing, Vector3.DOWN * 0.242, 0.612, 0.071, "carved")
	craft.band(_swing, Vector3.DOWN * 0.275, 0.613, 0.033, "gold_trim")
	craft.band(_swing, Vector3.DOWN * 0.395, 0.562, 0.019, "bronze")
	craft.band(_swing, Vector3.DOWN * 0.719, 0.531, 0.022, "bronze")
	craft.drum(_swing, Vector3.DOWN * 0.811, 0.484, 0.076, "carved")
	craft.band(_swing, Vector3.DOWN * 0.784, 0.521, 0.031, "gold_trim")
	_tassel = Node3D.new()
	_tassel.position = Vector3.DOWN * 0.881
	_swing.add_child(_tassel)
	craft.bead(_tassel, Vector3.DOWN * 0.017, Vector3(0.087, 0.112, 0.087), "patina")
	for i in 5:
		craft.strip(_tassel, Vector3.DOWN * 0.053,
			Vector3((i - 2) * 0.026, -0.216 + 0.017 * (i % 2), sin(i) * 0.014), 0.027, "banner_red")


func _shade(mats: Materials) -> void:
	var shade := MeshInstance3D.new()
	var silk := CylinderMesh.new()
	silk.top_radius = 0.27
	silk.bottom_radius = 0.233
	silk.radial_segments = 8
	silk.rings = 1
	silk.height = 0.535
	shade.mesh = silk
	shade.position = Vector3.DOWN * 0.531
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper = StandardMaterial3D.new()
	_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_paper.albedo_texture = mats.texture("tent_canvas")
	_paper.albedo_color = Color("f3b573")
	_paper.roughness = 0.912
	_paper.emission_enabled = true
	_paper.emission_texture = _paper.albedo_texture
	_paper.emission = Color("ffad4e")
	_paper.emission_energy_multiplier = 0.0
	shade.material_override = _paper
	_swing.add_child(shade)
	_halo = OmniLight3D.new()
	_halo.light_color = Color("ff9d45")
	_halo.light_energy = 0.0
	_halo.omni_range = 3.88
	_halo.omni_attenuation = 1.18
	_halo.shadow_enabled = false
	_halo.position = Vector3.DOWN * 0.642
	_halo.hide()
	_swing.add_child(_halo)


func sync(weather: String, secured: bool) -> void:
	_secured = secured
	_target = 0.81 if secured else {"siege": 1.0, "moon": 0.53}.get(weather, 0.0)
	if not _settled:
		_settled = true
		_lit = _target
		_paper.emission_energy_multiplier = _lit * 1.746


func advance(delta: float, time: float, area: Rect2) -> void:
	if not area.intersects(_bounds):
		_halo.hide()
		_lit = _target
		return
	if time == _last_time:
		return
	_last_time = time
	_time += delta
	_lit = move_toward(_lit, _target, delta * 0.96)
	var wind := 0.42 if _secured else 1.0
	_swing.rotation.z = wind * (sin(_time * 2.142) * 0.058 + sin(_time * 3.315) * 0.014)
	_tassel.rotation.z = wind * (sin(_time * 3.842 - 0.639) * 0.125 + 0.068 * sin(_time * 5.147))
	_halo.visible = _lit > 0.012
	var flicker := 1.0 + wind * (0.038 * sin(_time * 5.873) + 0.023 * sin(_time * 8.263))
	_paper.emission_energy_multiplier = _lit * flicker * 1.746
	_halo.light_energy = _lit * flicker * 1.24
