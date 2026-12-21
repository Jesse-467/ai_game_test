@tool
extends RefCounted
## 底纹只包在指定的实物表面。普通板面和有曲面的铜器共用材质采样。
const Stock = preload("res://world/view3d/pixel_materials.gd")


static func hang(root: Node3D, stock: Stock, at: Vector3, span: Vector2, fabric: String,
		angles := Vector3.ZERO) -> void:
	var cloth := QuadMesh.new()
	cloth.size = span
	_attach(root, cloth, at, stock.material(fabric), angles)


static func boss(root: Node3D, stock: Stock, at: Vector3, radius: float) -> void:
	# 由中心向外压出鼓包、弦纹和凸沿，盘面用极角采样整幅铜纹。
	const PROFILE := [
		Vector2(0.0, 0.24), Vector2(0.11, 0.216), Vector2(0.218, 0.128),
		Vector2(0.26, 0.067), Vector2(0.32, 0.08), Vector2(0.352, 0.036),
		Vector2(0.80, 0.036), Vector2(0.85, 0.074), Vector2(0.87, 0.044),
		Vector2(0.965, 0.066), Vector2(1.0, 0.012)
	]
	const SIDES := 40
	var copper := SurfaceTool.new()
	copper.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(1, PROFILE.size()):
		var inner: Vector2 = PROFILE[ring - 1]
		var outer: Vector2 = PROFILE[ring]
		for index in SIDES:
			var a := Vector2.from_angle(TAU * index / SIDES)
			var b := Vector2.from_angle(TAU * (index + 1) / SIDES)
			_vertex(copper, inner, a, radius)
			_vertex(copper, outer, b, radius)
			_vertex(copper, outer, a, radius)
			if ring > 1:
				_vertex(copper, inner, a, radius)
				_vertex(copper, inner, b, radius)
				_vertex(copper, outer, b, radius)
	copper.generate_normals()
	copper.index()
	_attach(root, copper.commit(), at, stock.material("gong_plate"), Vector3.ZERO)


static func _vertex(sheet: SurfaceTool, layer: Vector2, ray: Vector2, radius: float) -> void:
	var point := ray * layer.x
	sheet.set_uv(Vector2(0.5 + point.x * 0.482, 0.5 - point.y * 0.482))
	sheet.add_vertex(Vector3(point.x, point.y, layer.y) * radius)


static func _attach(root: Node3D, geometry: Mesh, at: Vector3, surface: Material,
		angles: Vector3) -> void:
	var panel := MeshInstance3D.new()
	panel.mesh = geometry
	panel.material_override = surface
	panel.position = at
	panel.rotation = angles
	root.add_child(panel)
