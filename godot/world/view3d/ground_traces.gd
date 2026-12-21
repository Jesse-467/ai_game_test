extends MeshInstance3D
## 蹄印、焦灰与散物覆盖实际地面。每个网格顶点读取与人物相同的地形，
## 使用图集自身的裁切范围，避免把整张图集当成一件落地道具。
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Grid = preload("res://world/grid.gd")
const STEPS := 4
const TOP := 0.013


func lay(land: District, foot: Vector2, extent_m: Vector2, image: Texture2D) -> void:
	var source := image
	var region := Rect2(Vector2.ZERO, image.get_size())
	if image is AtlasTexture:
		region = image.region
		source = image.atlas
	region = region.grow(-1.0)
	var floor_mesh := SurfaceTool.new()
	floor_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var extent := extent_m * Grid.TILE
	for y in STEPS:
		for x in STEPS:
			for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var ratio := (Vector2(x, y) + corner) / float(STEPS)
				var at := foot + (ratio - Vector2.ONE * 0.5) * extent
				var height := Space.ground_y(land, at) + TOP
				floor_mesh.set_normal(Vector3.UP)
				floor_mesh.set_uv((region.position + region.size * ratio) / source.get_size())
				floor_mesh.add_vertex(Space.to_3d(at, height))
	mesh = floor_mesh.commit()
	var pigment := StandardMaterial3D.new()
	pigment.albedo_texture = source
	pigment.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	pigment.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pigment.alpha_scissor_threshold = 0.35
	pigment.roughness = 1.0
	material_override = pigment
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
