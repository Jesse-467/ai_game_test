@tool
extends RefCounted
## 每个舞台共享三张小纹理和两个朝向镜头的网格。烟团从切边像素逐层叠出。
const Rig = preload("res://world/view3d/camera_rig3d.gd")
const HEARTH = preload("res://world/view3d/shaders/hearth.gdshader")
const PIXELS := 32

var puff := QuadMesh.new()
var fleck := QuadMesh.new()
var flame := QuadMesh.new()
var ripple := PlaneMesh.new()
var facing := Basis(Vector3.RIGHT, deg_to_rad(Rig.PITCH_DEG))


func _init() -> void:
	puff.material = _ink(_mask(0))
	fleck.material = _ink(_mask(1))
	flame.size = Vector2(0.9, 1.0)
	ripple.size = Vector2.ONE
	ripple.material = _ink(_mask(2))


func _ink(texture: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 1
	return mat


func _mask(kind: int) -> ImageTexture:
	var bitmap := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
	for y in PIXELS:
		for x in PIXELS:
			var point := (Vector2(x, y) + Vector2.ONE * 0.5) * (2.0 / PIXELS) - Vector2.ONE
			var radius := point.length()
			var theta := point.angle()
			var opacity := 0.0
			match kind:
				0:
					var wave := 0.062 * sin(theta * 4.0 + 0.315) + 0.052 * sin(theta * 7.0)
					var dust := float((x * 19 + y * 17 + x * y * 11) % 17) / 17.0
					opacity = 1.0 - smoothstep(0.213, 0.829 + wave, radius + dust * 0.072)
					opacity = floorf(opacity * 7.0) / 7.0
				1:
					opacity = 1.0 - smoothstep(0.217, 0.88, absf(point.x - 0.13 * point.y) + absf(point.y))
				2:
					var edge := absf(radius - 0.854 + 0.037 * sin(theta * 5.0))
					var current := smoothstep(-0.88, 0.299, sin(theta * 3.0 + 1.61 * point.y))
					opacity = (1.0 - smoothstep(0.038, 0.091, edge)) * current
			bitmap.set_pixel(x, y, Color(1, 1, 1, opacity))
	bitmap.generate_mipmaps()
	return ImageTexture.create_from_image(bitmap)


static func batch(parent: Node3D, mesh: Mesh, count: int, box: AABB) -> MultiMesh:
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.mesh = mesh
	data.instance_count = count
	data.custom_aabb = box
	var drawer := MultiMeshInstance3D.new()
	drawer.multimesh = data
	drawer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(drawer)
	return data


func hearth(parent: Node3D, phase: float, wind: float) -> MeshInstance3D:
	var cloth := MeshInstance3D.new()
	cloth.mesh = flame
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var heat := ShaderMaterial.new()
	heat.shader = HEARTH
	heat.set_shader_parameter("phase", phase)
	heat.set_shader_parameter("wind", wind)
	cloth.material_override = heat
	parent.add_child(cloth)
	return cloth
