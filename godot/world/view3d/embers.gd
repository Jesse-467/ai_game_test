@tool
extends RefCounted
## 火舌挂在火盆燃料或草垛脚点。边缘与火星只做透明合成，不能覆盖物体的深度。
const HEARTH := preload("res://world/view3d/shaders/hearth.gdshader")


static func light(parent: Node3D, at: Vector3, height: float, wind := 0.0) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(height * 0.90, height)
	var model := MeshInstance3D.new()
	model.mesh = quad
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := ShaderMaterial.new()
	shader.shader = HEARTH
	shader.set_shader_parameter("phase", fposmod(at.x * 7.47 + at.z * 11.28, TAU))
	shader.set_shader_parameter("wind", wind)
	model.material_override = shader
	model.position = at + Vector3.UP * height * 0.48
	parent.add_child(model)
