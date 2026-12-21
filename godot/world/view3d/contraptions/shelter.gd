@tool
extends "res://world/view3d/contraptions/piece.gd"
## 焦城倒棚。以四根柱脚为支点，先架梁，再展幔，最后挂起青囊。
const BEAM := 1.461
const POST := 2.026
var _supports: Array[Node3D] = []
var _roof: Node3D
var _pouch: Node3D
var _supplies: Node3D


func model() -> Vector2:
	peak_height = 1.97
	duration = 1.557
	_footings()
	_canvas()
	_remedies()
	return Vector2(5, 2)


func _footings() -> void:
	kit.box(frame, Vector3.UP * 0.047, Vector3(4.623, 0.094, 1.793), "wood_dark")
	kit.box(frame, Vector3.UP * 0.113, Vector3(4.482, 0.052, 1.651), "wood_warm")
	for side: float in [-1, 1]:
		for z: float in [-0.632, 0.632]:
			var toe := Vector3(side * POST, 0.116, z)
			kit.box(frame, toe, Vector3(0.326, 0.207, 0.314), "stone_wall")
			var pole := pivot(frame, toe)
			kit.box(pole, Vector3.UP * (BEAM * 0.5), Vector3(0.106, BEAM, 0.106), "wood_warm")
			kit.box(pole, Vector3.UP * 1.314, Vector3(0.128, 0.117, 0.128), "straw")
			kit.box(pole, Vector3.UP * 0.165, Vector3(0.124, 0.108, 0.117), "iron")
			_supports.append(pole)
		var height := 1.184 if side < 0 else 0.81
		kit.box(frame, Vector3(side * 2.303, height * 0.5, -0.608),
			Vector3(0.138, height, 0.172), "wood_dark", Vector3(0.051, 0, 0))
		for i in 4:
			var rock := Vector3(side * 2.302, 0.113, (i - 1.5) * 0.38)
			kit.rock(frame, rock, Vector3(0.349, 0.243 + 0.054 * (i % 3), 0.496), "stone_wall")


func _canvas() -> void:
	_roof = pivot(frame)
	kit.box(_roof, Vector3.UP * 0.289, Vector3(4.588, 0.094, 0.086), "wood_dark")
	for side: float in [-1, 1]:
		var tilt := Vector3(side * 0.307, 0, 0)
		kit.box(_roof, Vector3(0, 0.137, side * 0.437), Vector3(4.541, 0.051, 0.941), "tent_canvas", tilt)
		kit.box(_roof, Vector3(0, 0.059, side * 0.799), Vector3(4.549, 0.023, 0.087), "patina", tilt)
		kit.box(_roof, Vector3(0, -0.044, side * 0.891), Vector3(4.545, 0.131, 0.032), "tent_canvas")
		kit.box(_roof, Vector3(0, -0.043, side * 0.626), Vector3(4.396, 0.095, 0.091), "wood_dark")
		for i in 7:
			var x := (i - 3) * 0.678
			kit.strip(_roof, Vector3(x, 0.313, 0), Vector3(x, 0.034, side * 0.89), 0.026, "straw")
	_pouch = pivot(_roof, Vector3(-1.449, -0.085, 0.832))
	kit.strip(_pouch, Vector3.ZERO, Vector3.DOWN * 0.235, 0.038, "straw", true)
	kit.bead(_pouch, Vector3.DOWN * 0.401, Vector3(0.354, 0.389, 0.282), "patina")
	kit.band(_pouch, Vector3.DOWN * 0.266, 0.307, 0.049, "bronze")
	kit.box(_pouch, Vector3(0, -0.402, 0.142), Vector3(0.154, 0.154, 0.017),
		"linen", Vector3(0, 0, PI * 0.25))
	kit.box(_pouch, Vector3(0, -0.402, 0.157), Vector3(0.065, 0.065, 0.016),
		"leaf", Vector3(0, 0, PI * 0.25))


func _remedies() -> void:
	_supplies = pivot(mechanism, Vector3.UP * 0.136)
	kit.box(_supplies, Vector3(-0.731, 0.169, -0.058), Vector3(1.882, 0.338, 0.817), "wood_dark")
	kit.box(_supplies, Vector3(-0.731, 0.358, -0.058), Vector3(1.978, 0.066, 0.904), "wood_warm")
	kit.box(_supplies, Vector3(-1.323, 0.395, 0.09), Vector3(0.489, 0.027, 0.707), "linen")
	for i in 3:
		var base := Vector3(-0.967 + 0.42 * i, 0.393, -0.088 + sin(i * 3.99) * 0.112)
		kit.bead(_supplies, base + Vector3.UP * 0.116, Vector3(0.233, 0.278, 0.236),
			"celadon" if i == 1 else "pottery")
		kit.drum(_supplies, base + Vector3.UP * 0.257, 0.114, 0.137, "bronze")
	for i in 2:
		var x := 0.792 + 0.576 * i
		kit.box(_supplies, Vector3(x, 0.123, 0.036), Vector3(0.532, 0.246, 1.128), "straw")
		kit.box(_supplies, Vector3(x, 0.263, 0.041), Vector3(0.492, 0.055, 1.026), "tent_canvas")
		kit.box(_supplies, Vector3(x, 0.313, -0.32), Vector3(0.354, 0.073, 0.218), "linen")


func pose(progress: float, time: float) -> void:
	var raise := smoothstep(0.028, 0.737, progress)
	var tilt := (1.0 - raise) * 1.413
	for i in _supports.size():
		_supports[i].rotation.z = tilt * (1.0 if i < 2 else -1.0)
	_roof.position.y = 0.116 + BEAM * cos(tilt)
	_roof.scale.x = (POST + 0.188 - BEAM * sin(tilt)) / (POST + 0.188)
	_roof.scale.y = 0.414 + 0.586 * smoothstep(0.288, 0.827, progress)
	_supplies.visible = progress > 0.283
	_supplies.scale.y = maxf(0.026, smoothstep(0.287, 0.858, progress))
	_pouch.visible = progress > 0.568
	_pouch.scale.y = maxf(0.022, smoothstep(0.577, 0.932, progress))
	_pouch.rotation.z = sin(time * 10.4) * 0.16 * (1.0 - progress)
