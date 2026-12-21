@tool
extends Node3D
## 涿郡机簧木匣。独立场景的落点提供交互、占格和模型原点，领走后不再生成打开的箱盖。
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const FRONT := Vector3(PI * 0.5, 0.0, 0.0)
const EDGE := Vector3(0, 0, PI * 0.5)
var site := ""
var _glint := MeshInstance3D.new()


func build(id: String, source: Materials) -> void:
	site = id
	set_meta(&"site", id)
	var kit := Kit.new(source)
	# 匣脚、包角、弧形攒顶和铜扣均留在一格内。
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var foot := Vector3(side * 0.368, 0.035, end * 0.25)
			kit.box(self, foot, Vector3(0.148, 0.07, 0.124), "bronze")
			kit.box(self, foot + Vector3(0.02 * side, 0.199, 0.016 * end), Vector3(0.105, 0.371, 0.119), "bronze")
		kit.band(self, Vector3(side * 0.45, 0.236, 0.0), 0.151, 0.024, "gold_trim", EDGE)
	kit.box(self, Vector3.UP * 0.237, Vector3(0.872, 0.363, 0.591), "carved_red")
	for ledge: float in [0.083, 0.406, 0.459]:
		kit.box(self, Vector3.UP * ledge, Vector3(0.919, 0.045, 0.659), "wood_dark")
		kit.box(self, Vector3.UP * ledge, Vector3(0.937, 0.016, 0.672), "gold_trim")
	for row in 5:
		var roundness := 0.627 - pow(row * 0.116, 2.0)
		kit.box(self, Vector3.UP * (0.477 + row * 0.037), Vector3(0.893, 0.043, roundness), "carved_red")
		for x: float in [-0.321, 0.321]:
			kit.box(self, Vector3(x, 0.483 + row * 0.037, 0), Vector3(0.065, 0.052, roundness + 0.027), "bronze")
	for x: float in [-0.369, -0.292, 0.292, 0.369]:
		for y: float in [0.143, 0.332]:
			kit.bead(self, Vector3(x, y, 0.316), Vector3(0.036, 0.033, 0.027), "gold_trim")
	kit.box(self, Vector3(0, 0.361, 0.337), Vector3(0.177, 0.197, 0.036), "bronze")
	kit.band(self, Vector3(0, 0.362, 0.366), 0.134, 0.024, "gold_trim", FRONT)
	kit.drum(self, Vector3(0, 0.386, 0.383), 0.052, 0.024, "dark_ink", FRONT)
	kit.box(self, Vector3(0, 0.34, 0.384), Vector3(0.018, 0.077, 0.026), "dark_ink")
	kit.flush()
	var point := SphereMesh.new()
	point.radius = 0.038
	point.height = 0.124
	point.radial_segments = 4
	point.rings = 1
	_glint.mesh = point
	_glint.material_override = source.material("gold_trim")
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glint)
	advance(0.0)


func advance(time: float) -> void:
	if not visible:
		return
	_glint.position = Vector3.UP * (0.881 + 0.046 * sin(time * 3.21))
	_glint.rotation.y = fposmod(time * 2.03, TAU)
