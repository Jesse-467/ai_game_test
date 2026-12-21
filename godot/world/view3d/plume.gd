@tool
extends RefCounted
## 风向以画面向右为正。灯焰、灶烟和山坡毒雾均从器物的实物局部坐标上升。
const CLOUD := preload("res://world/view3d/shaders/plume.gdshader")


static func emit_at(parent: Node3D, at: Vector3, tone: Color, height: float,
		slant := 0.16) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(height * 0.88, height)
	var cloud := MeshInstance3D.new()
	cloud.mesh = mesh
	cloud.position = at + Vector3.UP * height * 0.5
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vapour := ShaderMaterial.new()
	vapour.shader = CLOUD
	vapour.set_shader_parameter("phase", fposmod(7.47 * at.x + 13.27 * at.z + 3.135 * at.y, TAU))
	vapour.set_shader_parameter("slant", slant)
	vapour.set_shader_parameter("ink", tone)
	cloud.material_override = vapour
	parent.add_child(cloud)
	return cloud
