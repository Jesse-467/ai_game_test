@tool
extends RefCounted
## 四坡屋顶共用檐口和脊线。每面从檐口向上拱起，四角在相同的边界高度相接。
const ROWS := 6
const BAY_LENGTH := 0.82
const TILE_BAND := 2.55


static func make(width: float, depth: float, rise: float) -> ArrayMesh:
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := width * 0.5
	var span := depth * 0.5
	var ridge := maxf(0.22, half - minf(half * 0.61, span * 0.36))
	var corners := [
		Vector3(-half, 0, span), Vector3(half, 0, span),
		Vector3(half, 0, -span), Vector3(-half, 0, -span)
	]
	var ends := [Vector3(-ridge, rise, 0), Vector3(ridge, rise, 0)]
	var peaks := [ends[0], ends[1], ends[1], ends[0]]
	for i in 4:
		var j := (i + 1) % 4
		_slope(geometry, corners[i], corners[j], peaks[i], peaks[j])
	geometry.index()
	geometry.generate_normals()
	return geometry.commit()


static func _slope(st: SurfaceTool, left: Vector3, right: Vector3, top_left: Vector3, top_right: Vector3) -> void:
	var width := left.distance_to(right)
	var run := left.lerp(right, 0.5).distance_to(top_left.lerp(top_right, 0.5))
	var columns := maxi(4, ceili(width / BAY_LENGTH))
	for column in columns:
		var u := float(column) / columns
		var next := float(column + 1) / columns
		var edge_a := _curve(left, right, top_left, top_right, u, 0)
		var edge_b := _curve(left, right, top_left, top_right, next, 0)
		for row in ROWS:
			var v := float(row) / ROWS
			var high := float(row + 1) / ROWS
			var peak_a := _curve(left, right, top_left, top_right, u, high)
			var peak_b := _curve(left, right, top_left, top_right, next, high)
			var a := Vector2(u * width, (1.0 - v) * run) / TILE_BAND
			var b := Vector2(next * width, (1.0 - v) * run) / TILE_BAND
			var c := Vector2(u * width, (1.0 - high) * run) / TILE_BAND
			var d := Vector2(next * width, (1.0 - high) * run) / TILE_BAND
			_vertex(st, edge_a, a)
			_vertex(st, peak_a, c)
			_vertex(st, edge_b, b)
			if not peak_a.is_equal_approx(peak_b):
				_vertex(st, peak_a, c)
				_vertex(st, peak_b, d)
				_vertex(st, edge_b, b)
			edge_a = peak_a
			edge_b = peak_b


static func _curve(left: Vector3, right: Vector3, a: Vector3, b: Vector3, u: float, v: float) -> Vector3:
	var point := left.lerp(right, u).lerp(a.lerp(b, u), v)
	var curl := minf(a.y * 0.27, 0.34)
	var tip := pow(absf(u * 2.0 - 1.0), 5)
	point.y = a.y * v * (0.66 + 0.34 * v) + curl * tip * pow(1.0 - v, 3)
	return point


static func _vertex(st: SurfaceTool, point: Vector3, uv: Vector2) -> void:
	st.set_uv(uv)
	st.add_vertex(point)
