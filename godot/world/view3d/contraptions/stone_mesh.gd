@tool
extends RefCounted
## 圆石与碎土共用一份低面数的风化青石，顶面偏心，切面法线独立。
const EDGES := 9


static func create() -> ArrayMesh:
	var sculpt := SurfaceTool.new()
	sculpt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := _rim(-0.466, 0.359, -0.094)
	var shoulder := _rim(-0.052, 0.475, 0.066)
	var ridge := _rim(0.311, 0.348, 0.231)
	for i in EDGES:
		var j := (i + 1) % EDGES
		_face(sculpt, Vector3(0.039, 0.5, -0.11), ridge[i], ridge[j])
		_face(sculpt, ridge[i], shoulder[i], shoulder[j])
		_face(sculpt, shoulder[j], ridge[j], ridge[i])
		_face(sculpt, shoulder[i], foot[i], foot[j])
		_face(sculpt, foot[j], shoulder[j], shoulder[i])
		_face(sculpt, Vector3(0.026, -0.5, 0.037), foot[j], foot[i])
	return sculpt.commit()


static func _rim(height: float, radius: float, turn: float) -> PackedVector3Array:
	var band := PackedVector3Array()
	for i in EDGES:
		var phase := i * TAU / EDGES + turn
		var distance := radius * (0.947 + 0.09 * sin(phase * 3.17 + 0.502))
		var slope := 0.058 if height > -0.43 else 0.019
		band.append(Vector3(distance * cos(phase), height + slope * sin(phase * 2.143),
			distance * sin(phase)))
	return band


static func _face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	# Godot 正面按顺时针。每一面使用独立切面，在斜光下保留明确的明暗转折。
	var reverse := normal.dot(a + b + c) < 0.0
	if reverse:
		normal = -normal
	for vertex: Vector3 in [a, c if reverse else b, b if reverse else c]:
		mesh.set_normal(normal)
		mesh.set_uv(Vector2(vertex.x, vertex.z + vertex.y * 0.71) + Vector2.ONE * 0.5)
		mesh.add_vertex(vertex)
