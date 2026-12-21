@tool
extends "res://world/view3d/contraptions/piece.gd"
## 西营遗箱与中营饮水。预备药物的种类和成败不显示在缸面，只有木瓢与水纹回应动作。
var _lid: Node3D
var _cargo: Node3D
var _dipper: Node3D
var _ripple: Node3D
var _drop: Node3D


func model() -> Vector2:
	duration = 0.84
	peak_height = 1.23
	kit.film(frame, Vector3.UP * 0.013, Vector2(0.994, 0.951), "shadow_disc")
	if site == "t2_grass_vat":
		_crock()
	else:
		_chest()
	return Vector2.ONE


func _chest() -> void:
	kit.box(frame, Vector3.UP * 0.072, Vector3(0.927, 0.135, 0.59), "wood_dark")
	kit.box(frame, Vector3.UP * 0.164, Vector3(0.801, 0.083, 0.498), "dark_ink")
	for side: float in [-1, 1]:
		kit.box(frame, Vector3(0, 0.262, side * 0.281), Vector3(0.906, 0.317, 0.066), "carved")
		kit.box(frame, Vector3(0.421 * side, 0.262, 0), Vector3(0.072, 0.317, 0.503), "wood_warm")
		kit.box(frame, Vector3(0.338 * side, 0.258, 0.322), Vector3(0.079, 0.308, 0.027), "iron")
		kit.drum(frame, Vector3(0.338 * side, 0.286, 0.349), 0.043, 0.029, "bronze", Vector3(PI * 0.5, 0, 0))
		kit.band(frame, Vector3(0.462 * side, 0.282, 0), 0.143, 0.022, "iron", Vector3(0, 0, PI * 0.5))
	_lid = pivot(frame, Vector3(0, 0.422, -0.307))
	for i in 4:
		kit.box(_lid, Vector3(0, 0.036 + 0.021 * sin(i * PI / 3), 0.081 + 0.156 * i),
			Vector3(0.937, 0.091, 0.148), "wood_warm")
	for side: float in [-1, 1]:
		kit.box(_lid, Vector3(0.338 * side, 0.098, 0.308), Vector3(0.083, 0.032, 0.624), "iron")
	kit.box(_lid, Vector3(0, -0.049, 0.638), Vector3(0.111, 0.189, 0.036), "bronze")
	kit.band(_lid, Vector3(0, -0.134, 0.67), 0.095, 0.022, "patina", Vector3(PI * 0.5, 0, 0))
	_cargo = pivot(mechanism, Vector3.UP * 0.296)
	for side: float in [-1, 1]:
		kit.rock(_cargo, Vector3(0.177 * side, 0, 0), Vector3(0.39, 0.182, 0.382), "grain")
		kit.bead(_cargo, Vector3(0.178 * side, 0.079, 0), Vector3(0.126, 0.073, 0.116), "linen")


func _crock() -> void:
	kit.drum(frame, Vector3.UP * 0.075, 0.596, 0.147, "wood_dark")
	kit.bead(frame, Vector3.UP * 0.443, Vector3(0.842, 0.851, 0.842), "pottery")
	kit.drum(frame, Vector3.UP * 0.684, 0.721, 0.361, "pottery")
	for h: float in [0.299, 0.541, 0.798]:
		kit.band(frame, Vector3.UP * h, 0.862 if h < 0.7 else 0.792, 0.042, "dark_ink")
	kit.drum(frame, Vector3.UP * 0.872, 0.743, 0.018, "dark_ink")
	kit.band(frame, Vector3.UP * 0.896, 0.808, 0.066, "pottery")
	kit.drum(frame, Vector3.UP * 0.886, 0.641, 0.014, "celadon")
	_ripple = pivot(mechanism, Vector3.UP * 0.898)
	kit.band(_ripple, Vector3.ZERO, 0.591, 0.011, "foam")
	_dipper = pivot(frame, Vector3(0.236, 0.943, 0.065))
	kit.bead(_dipper, Vector3.ZERO, Vector3(0.241, 0.133, 0.198), "wood_warm")
	kit.drum(_dipper, Vector3.UP * 0.051, 0.159, 0.015, "wood_dark")
	kit.strip(_dipper, Vector3(-0.078, 0, 0), Vector3(-0.536, 0.044, 0.182), 0.046, "carved")
	_drop = pivot(mechanism)
	kit.bead(_drop, Vector3.ZERO, Vector3(0.034, 0.063, 0.034), "foam")


func pose(progress: float, _time: float) -> void:
	if _lid:
		var lift := smoothstep(0, 0.531, progress)
		var release := smoothstep(0.378, 0.947, progress)
		_lid.rotation.x = -1.56 * lift - 0.074 * sin(PI * smoothstep(0.417, 0.75, progress))
		_cargo.position.y = 0.296 + 0.319 * release
		_cargo.visible = release < 1.0
		_cargo.scale = Vector3.ONE * maxf(0.014, 1.0 - release * release)
		return
	var turn := smoothstep(0.018, 0.844, progress)
	var rise := sin(turn * PI)
	_dipper.position.y = 0.943 + 0.123 * rise
	_dipper.rotation = Vector3(0.17 + 0.38 * rise, -0.241 - 0.429 * turn, 0.435 * rise)
	var drop := smoothstep(0.345, 0.585, progress)
	_drop.visible = drop > 0.04 and drop < 1.0
	_drop.position = Vector3(0.159, 1.007 - 0.113 * drop * drop, 0.091)
	var ring := smoothstep(0.574, 0.981, progress)
	_ripple.visible = ring > 0.01 and ring < 0.998
	_ripple.scale = Vector3(maxf(0.044, ring), 1.0, maxf(0.044, ring))
