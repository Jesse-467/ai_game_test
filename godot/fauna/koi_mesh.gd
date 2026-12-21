@tool
extends RefCounted
## 锦鲤以鼻端朝局部正 X。横截面由鼻、鳃、腹、尾柄逐次变化，鳍尖、须与眼睛均有自身的几何形状。
## UV.x 区分鱼体、鳍、尾端、眼睛等部位。所有实例共用这一份网格。

enum Part { BODY, FIN, TAIL, EYE, GLINT, WHISKER }

# 沿体轴的落点、半宽、半高和脊线偏移，以一尾长为单位。
const BODY := [
	Vector4(0.457, 0.023, 0.015, -0.006), Vector4(0.427, 0.053, 0.039, 0.002),
	Vector4(0.344, 0.080, 0.064, 0.005), Vector4(0.240, 0.098, 0.078, 0.003),
	Vector4(0.120, 0.105, 0.084, 0.000), Vector4(-0.007, 0.095, 0.078, 0.000),
	Vector4(-0.120, 0.070, 0.061, 0.001), Vector4(-0.225, 0.041, 0.039, 0.003),
	Vector4(-0.306, 0.021, 0.025, 0.003)
]
const RIM := [
	Vector2(0.0, 1.0), Vector2(0.68, 0.79), Vector2(1.0, 0.15), Vector2(0.79, -0.66),
	Vector2(0.0, -1.0), Vector2(-0.79, -0.66), Vector2(-1.0, 0.15), Vector2(-0.68, 0.79)
]

var _surface := SurfaceTool.new()


func make() -> ArrayMesh:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body()
	_fins()
	for side: float in [-1.0, 1.0]:
		_cheek(side)
	_surface.index()
	return _surface.commit()


func _body() -> void:
	var previous := PackedVector3Array()
	for section: Vector4 in BODY:
		var ring := PackedVector3Array()
		for edge: Vector2 in RIM:
			ring.append(Vector3(section.x, section.w + edge.y * section.z, edge.x * section.y))
		for i in RIM.size():
			var j := (i + 1) % RIM.size()
			if previous.is_empty():
				_face(Vector3(0.462, -0.005, 0.0), ring[i], ring[j], Vector3.RIGHT, Part.BODY)
				continue
			var outward: Vector2 = (RIM[i] + RIM[j]) * 0.5
			var normal := Vector3(0, outward.y, outward.x)
			_face(previous[i], previous[j], ring[j], normal, Part.BODY)
			_face(previous[i], ring[j], ring[i], normal, Part.BODY)
		previous = ring
	for i in RIM.size():
		_face(Vector3(-0.321, 0.003, 0), previous[i], previous[(i + 1) % RIM.size()], Vector3.LEFT, Part.BODY)


func _fins() -> void:
	# 背鳍向后贴伏，胸鳍与腹鳍成对。尾鳍为左右摆动的直立双叶，中央带缺口。
	_face(Vector3(0.18, 0.077, 0), Vector3(0.096, 0.106, 0), Vector3(-0.093, 0.075, 0),
			Vector3.BACK, Part.FIN)
	_face(Vector3(0.18, 0.077, 0), Vector3(-0.093, 0.075, 0), Vector3(-0.19, 0.039, 0),
			Vector3.BACK, Part.FIN)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(0.249, 0.002, side * 0.092)
		var ray := Vector3(0.130, -0.015, side * 0.197)
		var tip := Vector3(0.058, -0.023, side * 0.176)
		_face(shoulder, ray, tip, Vector3.UP, Part.FIN)
		_face(shoulder, tip, Vector3(0.123, -0.03, side * 0.083), Vector3.UP, Part.FIN)
		_face(Vector3(-0.06, -0.015, side * 0.079), Vector3(-0.17, -0.048, side * 0.125),
				Vector3(-0.17, -0.033, side * 0.036), Vector3.UP, Part.FIN)
		var root := Vector3(-0.275, 0.0, 0.0)
		var base := Vector3(-0.32, 0.022 * side, 0.0)
		var end := Vector3(-0.539, 0.086 * side, 0.023 * side)
		var fork := Vector3(-0.457, 0.0, 0)
		var fan := Vector3(-0.455, 0.067 * side, 0.016 * side)
		_face(root, base, fan, Vector3.BACK, Part.FIN)
		_face(root, fan, fork, Vector3.BACK, Part.FIN)
		_face(fork, fan, end, Vector3.BACK, Part.TAIL)
		_face(fork, end, Vector3(-0.524, 0.041 * side, 0.021 * side), Vector3.BACK, Part.TAIL)


func _cheek(side: float) -> void:
	var eye := Vector3(0.355, 0.034, 0.068 * side)
	var out := Vector3(0.34, 0.61, 0.74 * side).normalized()
	var axis := out.cross(Vector3.UP).normalized() * 0.015
	var across := out.cross(axis)
	var pupil := eye + out * 0.006
	for i in 6:
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		_face(pupil, eye + axis * cos(a) + across * sin(a),
				eye + axis * cos(b) + across * sin(b), out, Part.EYE)
	_face(pupil - axis * 0.31, pupil + across * 0.47, pupil + out * 0.003 + axis * 0.56, out, Part.GLINT)
	_face(Vector3(0.450, -0.005, side * 0.026), Vector3(0.441, -0.011, side * 0.036),
			Vector3(0.401, -0.024, side * 0.093), Vector3.UP, Part.WHISKER)


func _face(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, material: Part) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var flip := normal.dot(outward) < 0.0
	_surface.set_normal(-normal if flip else normal)
	_surface.set_uv(Vector2(material, 0.0))
	_surface.add_vertex(a)
	_surface.add_vertex(c if flip else b)
	_surface.add_vertex(b if flip else c)
