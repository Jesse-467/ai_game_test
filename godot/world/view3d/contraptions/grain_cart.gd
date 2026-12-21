@tool
extends "res://world/view3d/contraptions/piece.gd"
## 长社官道的残车。取走两份口粮后，焦布、羽箭和歪轮仍留在原地。
var _parcels: Array[Node3D] = []
var _cloth: Node3D


func model() -> Vector2:
	peak_height = 1.462
	duration = 0.727
	kit.film(frame, Vector3.UP * 0.013, Vector2(1.987, 0.988), "shadow_disc")
	var bed := pivot(frame, Vector3(-0.148, 0.367, -0.038), Vector3(0.087, -0.035, -0.163))
	kit.box(bed, Vector3.ZERO, Vector3(1.46, 0.129, 0.758), "wood_dark")
	for z: float in [-0.338, 0.338]:
		kit.box(bed, Vector3(0, 0.191, z), Vector3(1.423, 0.294, 0.062), "carved")
		for x: float in [-0.608, 0.317, 0.612]:
			kit.box(bed, Vector3(x, 0.151, z * 1.098), Vector3(0.059, 0.391, 0.047), "iron")
			kit.bead(bed, Vector3(x, 0.225, z * 1.19), Vector3.ONE * 0.049, "bronze")
		var end := Vector3(1.097, -0.157, z * 0.711)
		kit.strip(bed, Vector3(0.602, -0.031, z * 0.81), end, 0.097, "wood_warm")
		kit.box(bed, end, Vector3(0.081, 0.057, 0.047), "grain", Vector3(0, 0, 0.421))
	for x: float in [-0.69, 0.69]:
		kit.box(bed, Vector3(x, 0.187, 0), Vector3(0.067, 0.261, 0.631), "wood_warm")
	_wheel(Vector3(-0.316, 0.368, 0.391), 0.677, 0.11)
	_wheel(Vector3(-0.336, 0.373, -0.385), 0.684, -0.157)
	_load(bed)
	_feathers(bed)
	return Vector2(2, 1)


func _wheel(at: Vector3, span: float, tilt: float) -> void:
	var wheel := pivot(frame, at, Vector3(tilt, 0, 0.141))
	var forward := Vector3(PI * 0.5, 0, 0)
	kit.band(wheel, Vector3.ZERO, span, 0.082, "wood_dark", forward)
	kit.band(wheel, Vector3.ZERO, span + 0.043, 0.042, "iron", forward)
	kit.drum(wheel, Vector3.ZERO, 0.155, 0.125, "carved", forward)
	kit.drum(wheel, Vector3.ZERO, 0.081, 0.163, "bronze", forward)
	for i in 9:
		var a := i * TAU / 9.0
		var edge := Vector3(cos(a), sin(a), 0) * (span * 0.453)
		kit.strip(wheel, Vector3.ZERO, edge, 0.04, "wood_warm")


func _load(bed: Node3D) -> void:
	for i in 3:
		var at := Vector3(-0.475 + i * 0.43, 0.177, -0.079)
		kit.rock(bed, at, Vector3(0.583, 0.283, 0.614), "grain", Vector3(0.18, 0.22 * i, -0.09))
	for side: float in [-1, 1]:
		var parcel := pivot(bed, Vector3(-0.36 + side * 0.171, 0.379, 0.064))
		kit.rock(parcel, Vector3.ZERO, Vector3(0.31, 0.206, 0.334), "tent_canvas")
		kit.strip(parcel, Vector3(0, 0.018, -0.164), Vector3(0, 0.103, 0), 0.039, "grain")
		kit.strip(parcel, Vector3(0, 0.103, 0), Vector3(0, -0.016, 0.164), 0.039, "grain")
		kit.bead(parcel, Vector3.UP * 0.116, Vector3(0.094, 0.06, 0.063), "wood_dark")
		_parcels.append(parcel)
	_cloth = pivot(bed, Vector3(0.332, 0.331, -0.057))
	for i in 7:
		var at := Vector3((i - 3) * 0.097, sin(i * 2.533) * 0.013, 0.012 * i)
		kit.box(_cloth, at, Vector3(0.113, 0.062, 0.593), "cinder" if i % 3 else "dark_ink")
		kit.box(_cloth, at + Vector3(0, -0.076, 0.27), Vector3(0.106, 0.188, 0.06),
			"dark_ink", Vector3(-0.283, 0, 0.062 * sin(i)))


func _feathers(bed: Node3D) -> void:
	for i in 6:
		var tail := Vector3(-0.689 + 0.22 * i, 0.789 + (i % 3) * 0.116, 0.039 + sin(i * 3.915) * 0.153)
		var scar := Vector3(tail.x + 0.131 + 0.125 * cos(i * 1.455), 0.202, -0.246)
		kit.strip(bed, scar, tail, 0.019, "wood_warm", true)
		var axis := (scar - tail).normalized()
		var rib := tail + axis * 0.143
		var barb := Vector3(0.037, 0.0, 0.014)
		for side: float in [-1, 1]:
			kit.strip(bed, tail + barb * side, rib, 0.029, "linen" if i % 2 else "iron")
		kit.strip(bed, rib, rib + axis * 0.035, 0.032, "vermillion")


func pose(progress: float, _time: float) -> void:
	var fold := smoothstep(0.0, 0.62, progress)
	_cloth.rotation.z = -0.256 * sin(fold * PI)
	_cloth.position.x = 0.332 + 0.078 * fold
	for i in _parcels.size():
		var taken := smoothstep(0.04 + i * 0.247, 0.71 + i * 0.273, progress)
		var parcel := _parcels[i]
		parcel.visible = taken < 1.0
		parcel.position.y = 0.379 + 0.499 * taken
		parcel.position.z = 0.064 + 0.194 * taken
		parcel.rotation.z = -0.13 * sin(PI * taken)
		parcel.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(0.64, 1.0, taken))
