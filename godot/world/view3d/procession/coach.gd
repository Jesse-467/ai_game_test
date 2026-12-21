@tool
extends Node3D
## 车舆朝正南。轮轴世界方向为 X，悬架回摆只作用于车厢，轮缘始终贴路。
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Approach = preload("res://world/view3d/procession/approach.gd")
const RADIUS := 0.462
const AXLE := 2.036
const HALF_TRACK := 0.938
const RIM := Vector3(0, 0, PI * 0.5)
const SEAT := Vector3(0.016, 0.682, 0.579)
const POLE := Vector3(0, 1.731, -0.377)
const RIBS := 12

var _wheels: Array[Node3D] = []
var _silks: Array[Node3D] = []
var _hull: Node3D


func build(kit: Workshop, mats: Materials) -> void:
	_hull = _part(self)
	kit.film(self, Vector3.UP * 0.013, Vector2(2.08, 2.24), "shadow_disc")
	kit.drum(self, Vector3.UP * RADIUS, 0.113, 2.045, "wood_dark", RIM)
	for side: float in [-1.0, 1.0]:
		_wheel(kit, side)
		_cheek(kit, side)
	_deck(kit)
	_canopy(kit, mats)


func move(district: District, approach: Approach) -> void:
	var rolled := approach.axle_travel()
	position = approach.origin + Vector3.BACK * (rolled - AXLE)
	position.y = Space.ground_y(district, Space.to_2d(position))
	for wheel in _wheels:
		var tire := Space.to_2d(position + Vector3.RIGHT * wheel.position.x)
		wheel.position.y = RADIUS + Space.ground_y(district, tire) - position.y
		wheel.rotation.x = rolled / RADIUS
	var speed := clampf(approach.velocity / 5.8, 0, 1)
	var sway := sin(rolled * 13.93) * speed
	_hull.position.y = 0.024 * sway - 0.029 * approach.rebound
	_hull.rotation.x = 0.018 * sway + 0.049 * approach.rebound
	for i in _silks.size():
		var ornament := _silks[i]
		ornament.rotation.x = 0.286 * speed - 0.397 * approach.rebound + sin(rolled * 6.2 + i) * speed * 0.032


func driver_foot() -> Vector3:
	return position + _hull.transform * SEAT


func _part(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _wheel(kit: Workshop, side: float) -> void:
	var x := HALF_TRACK * side
	var wheel := _part(self, Vector3(x, RADIUS, 0))
	_wheels.append(wheel)
	kit.film(self, Vector3(x, 0.017, 0), Vector2(0.31, 0.625), "shadow_disc")
	kit.band(wheel, Vector3.ZERO, RADIUS * 2.0, 0.114, "iron", RIM)
	kit.band(wheel, Vector3.ZERO, RADIUS * 1.847, 0.099, "wood_warm", RIM)
	for i in 10:
		var angle := TAU * i / 10.0
		var ray := Vector3(0, sin(angle), cos(angle))
		kit.strip(wheel, Vector3.ZERO, ray * RADIUS * 0.884, 0.045, "wood_warm")
		kit.drum(wheel, ray * RADIUS * 0.856 + Vector3.RIGHT * side * 0.052,
			0.041, 0.019, "bronze", RIM)
	kit.drum(wheel, Vector3.ZERO, 0.217, 0.177, "wood_dark", RIM)
	kit.drum(wheel, Vector3.RIGHT * side * 0.1, 0.131, 0.073, "gold_trim", RIM)
	kit.drum(wheel, Vector3.RIGHT * side * 0.144, 0.063, 0.044, "patina", RIM)


func _cheek(kit: Workshop, side: float) -> void:
	var x := 0.767 * side
	kit.box(_hull, Vector3(x, 0.883, -0.025), Vector3(0.074, 0.477, 1.719), "carved")
	kit.box(_hull, Vector3(x, 1.131, -0.021), Vector3(0.102, 0.069, 1.841), "bronze")
	for z: float in [-0.764, 0.122]:
		kit.drum(_hull, Vector3(x * 0.856, 1.397, z), 0.087, 0.764, "wood_dark")
		kit.band(_hull, Vector3(x * 0.856, 1.64, z), 0.109, 0.064, "gold_trim")
	kit.box(_hull, Vector3(x * 0.867, 1.388, -0.314), Vector3(0.042, 0.674, 0.846), "banner_red")
	kit.strip(_hull, Vector3(x, 0.588, 0.254), Vector3(side * 1.019, 0.768, 1.858), 0.051, "wood_dark", true)
	kit.strip(_hull, Vector3(side * 1.019, 0.768, 1.858),
		Vector3(side * 0.7, 0.796, 1.92), 0.045, "bronze", true)


func _deck(kit: Workshop) -> void:
	kit.box(_hull, Vector3(0, 0.598, -0.045), Vector3(1.63, 0.153, 1.81), "wood_dark")
	kit.box(_hull, Vector3(0, 0.668, -0.044), Vector3(1.502, 0.028, 1.766), "wood_warm")
	kit.box(_hull, Vector3(0, 0.974, -0.865), Vector3(1.574, 0.603, 0.068), "wood_dark")
	kit.box(_hull, Vector3(0, 1.42, -0.782), Vector3(1.351, 0.647, 0.04), "banner_red")
	kit.box(_hull, Vector3(0, 0.821, 0.847), Vector3(1.599, 0.312, 0.075), "carved")
	kit.box(_hull, Vector3(0, 0.986, 0.848), Vector3(1.681, 0.043, 0.093), "gold_trim")
	kit.box(_hull, Vector3(0, 0.822, 0.894), Vector3(0.747, 0.202, 0.037), "cloud_lintel")
	for i in 7:
		kit.drum(_hull, Vector3((i - 3) * 0.243, 0.626, 0.86), 0.051, 0.025,
			"bronze", Vector3(PI * 0.5, 0, 0))


func _canopy(kit: Workshop, mats: Materials) -> void:
	# 低弧圆盖前方是无顶的御者踏板。两重弧面共用一张朱色织纹。
	var silk := SurfaceTool.new()
	silk.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RIBS:
		var rim := _rib(i, 1.0)
		var next_rim := _rib(i + 1, 1.0)
		var mid := _rib(i, 0.591)
		var next_mid := _rib(i + 1, 0.591)
		var crown := _rib(i, 0.0)
		for p: Vector3 in [crown, mid, next_mid, mid, rim, next_rim, mid, next_rim, next_mid]:
			silk.set_uv(Vector2(p.x * 0.424, p.z * 0.637) + Vector2.ONE * 0.5)
			silk.add_vertex(p)
		kit.strip(_hull, POLE + rim, POLE + next_rim, 0.061, "bronze")
		kit.strip(_hull, POLE + crown, POLE + mid, 0.025, "gold_trim")
		kit.strip(_hull, POLE + mid, POLE + rim, 0.025, "gold_trim")
		if i % 3 == 1:
			var silks := _part(_hull, POLE + rim)
			kit.bead(silks, Vector3.DOWN * 0.035, Vector3(0.073, 0.116, 0.073), "gold_trim")
			kit.drum(silks, Vector3.DOWN * 0.14, 0.064, 0.171, "vermillion")
			_silks.append(silks)
	silk.generate_normals()
	var canopy := MeshInstance3D.new()
	canopy.mesh = silk.commit()
	canopy.material_override = mats.material("banner_red")
	canopy.position = POLE
	_hull.add_child(canopy)
	kit.drum(_hull, POLE + Vector3.UP * 0.274, 0.294, 0.085, "bronze")
	kit.bead(_hull, POLE + Vector3.UP * 0.352, Vector3(0.157, 0.179, 0.157), "gold_trim")


func _rib(i: int, r: float) -> Vector3:
	var angle := TAU * i / RIBS
	return Vector3(cos(angle) * r * 1.087, (1.0 - r * r) * 0.269, sin(angle) * r * 0.732)
