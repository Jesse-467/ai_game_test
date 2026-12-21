@tool
extends Node3D
## 药车模型仅收车轴位置、杆头方向和两轮行程。库中与跟行用同一套轴距、轮径和装束。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")

const RADIUS := 0.296
const HALF_AXLE := 0.341
const HANDLE_END := 1.20
const RIM := Vector3(0, 0, PI * 0.5)
var _wheels: Array[Node3D] = []


func build(materials: Materials, single_wheel := false, cargo := "medicine") -> void:
	var kit := Workshop.new(materials)
	if single_wheel:
		_barrow(kit)
	else:
		_wheel(kit, -HALF_AXLE)
		_wheel(kit, HALF_AXLE)
		_cart(kit)
		if cargo == "grain":
			_grain(kit)
		else:
			_packs(kit)
	kit.flush()


## 停在路旁的车，轴心离地取轮径，车辕落在木撑上。宽和长都以蓝图净空为上限。
func park(materials: Materials, span: Vector2, cargo: String) -> void:
	build(materials, false, cargo)
	var stock := Workshop.new(materials)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * 0.238, 0, 0.487)
		stock.box(self, base + Vector3.UP * 0.191, Vector3(0.061, 0.382, 0.071), "wood_warm")
		stock.box(self, base + Vector3.UP * 0.028, Vector3(0.102, 0.056, 0.133), "iron")
		var boot := Vector3(side * HALF_AXLE, 0.047, 0.291)
		stock.box(self, boot, Vector3(0.137, 0.094, 0.128), "wood_dark", Vector3(0.144, 0, 0))
	stock.flush()
	var length := HANDLE_END + 0.5
	var factor := minf((span.x - 0.19) / (HALF_AXLE * 2 + 0.225), (span.y - 0.22) / length)
	scale = Vector3.ONE * factor
	rotation.y = -0.18
	position -= transform.basis.z * (HANDLE_END - 0.5) * 0.5


func follow(district: District, axle: Dictionary) -> void:
	var foot: Vector2 = axle.pos
	var heading: Vector2 = axle.heading
	position = Space.to_3d(foot, Space.ground_y(district, foot))
	if not heading.is_zero_approx():
		rotation.y = atan2(heading.x, heading.y)
	var turn: float = axle.get("turn", 0.0)
	var distance := float(axle.travel) / Grid.TILE
	for wheel in _wheels:
		wheel.rotation.x = (distance + turn * wheel.position.x) / RADIUS


func _wheel(kit: Workshop, side: float) -> void:
	var wheel := Node3D.new()
	wheel.position = Vector3(side, RADIUS, 0)
	add_child(wheel)
	_wheels.append(wheel)
	kit.band(wheel, Vector3.ZERO, RADIUS * 2.0, 0.059, "wood_dark", RIM)
	kit.band(wheel, Vector3.ZERO, RADIUS * 1.84, 0.07, "wood_warm", RIM)
	kit.drum(wheel, Vector3.ZERO, 0.105, 0.089, "bronze", RIM)
	kit.drum(wheel, Vector3.ZERO, 0.062, 0.10, "iron", RIM)
	for i in 6:
		kit.box(wheel, Vector3.ZERO, Vector3(0.032, 0.49, 0.027), "wood_warm", Vector3(i * PI / 6.0, 0, 0))


func _cart(kit: Workshop) -> void:
	kit.drum(self, Vector3.UP * RADIUS, 0.061, HALF_AXLE * 2.0, "iron", RIM)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.238
		kit.box(self, Vector3(x, 0.32, 0), Vector3(0.058, 0.09, 1.0), "wood_dark")
		kit.strip(self, Vector3(x, 0.36, 0.39), Vector3(x, 0.73, HANDLE_END), 0.047, "wood_warm", true)
		kit.strip(self, Vector3(x, 0.655, HANDLE_END - 0.15), Vector3(x, 0.73, HANDLE_END), 0.053, "bronze", true)
		for x_sign: float in [-1, 1]:
			kit.box(self, Vector3(x_sign * 0.262, 0.499, side * 0.464),
				Vector3(0.048, 0.342, 0.044), "wood_dark")
		for y: float in [0.44, 0.58]:
			kit.box(self, Vector3(0, y, side * 0.47), Vector3(0.54, 0.089, 0.034), "wood_warm")
			kit.box(self, Vector3(side * 0.264, y, 0), Vector3(0.038, 0.089, 0.93), "carved")
	kit.box(self, Vector3(0, 0.39, 0), Vector3(0.55, 0.06, 0.995), "board")


func _grain(kit: Workshop) -> void:
	for i in 3:
		var bale := Vector3(0, 0.564, (i - 1) * 0.279)
		kit.bead(self, bale, Vector3(0.525, 0.305, 0.368), "grain")
	for i in 2:
		var bale := Vector3(0, 0.745, (i - 0.5) * 0.429)
		kit.bead(self, bale, Vector3(0.551, 0.312, 0.479), "straw")
		kit.band(self, bale, 0.541, 0.04, "linen", Vector3(PI * 0.5, 0, 0))
	for x: float in [-0.16, 0.16]:
		kit.strip(self, Vector3(x, 0.865, -0.25), Vector3(x, 0.865, 0.25), 0.032, "wood_dark")
		for side: float in [-1, 1]:
			kit.strip(self, Vector3(x, 0.85, side * 0.26), Vector3(x, 0.52, side * 0.487), 0.03, "wood_dark")


func _packs(kit: Workshop) -> void:
	for i in 3:
		var base := Vector3(0, 0.538, (i - 1) * 0.279)
		kit.bead(self, base, Vector3(0.49, 0.288, 0.355), "grain" if i == 1 else "linen")
		kit.box(self, base + Vector3.UP * 0.115, Vector3(0.035, 0.068, 0.27), "straw")
	var roll := Vector3(0.04, 0.747, -0.035)
	kit.bead(self, roll, Vector3(0.427, 0.265, 0.48), "leaf")
	kit.band(self, roll, 0.42, 0.033, "straw", Vector3(PI * 0.5, 0, 0))
	kit.box(self, roll + Vector3.UP * 0.127, Vector3(0.167, 0.029, 0.175), "banner_red")
	kit.box(self, roll + Vector3.UP * 0.148, Vector3(0.103, 0.022, 0.119), "linen", Vector3(0, 0.20, 0))
	kit.box(self, roll + Vector3.UP * 0.161, Vector3(0.027, 0.012, 0.075), "dark_ink", Vector3(0, 0.20, 0))
	for i in 5:
		var start := Vector3(-0.15 + i * 0.074, 0.56, 0.235)
		var tip := start + Vector3((i - 2) * 0.043, 0.214 + (i % 2) * 0.105, 0.104)
		kit.strip(self, start, tip, 0.026, "bamboo", true)
		kit.bead(self, tip, Vector3(0.104, 0.068, 0.122), "leaf")


func _barrow(kit: Workshop) -> void:
	_wheel(kit, 0.0)
	for sign_x: float in [-1, 1]:
		var x := sign_x * 0.155
		kit.strip(self, Vector3(x, 0.29, -0.38), Vector3(x * 1.9, 0.76, HANDLE_END), 0.073, "wood_dark")
		kit.strip(self, Vector3(x, 0.48, 0.53), Vector3(x * 1.4, 0.0, 0.61), 0.062, "wood_warm")
		kit.box(self, Vector3(x, 0.49, 0), Vector3(0.083, 0.3, 0.62), "wood_warm")
	kit.box(self, Vector3(0, 0.651, 0), Vector3(0.84, 0.072, 1.17), "wood_warm")
	kit.bead(self, Vector3(0, 0.81, 0.11), Vector3(0.85, 0.39, 0.78), "grain")
	kit.drum(self, Vector3(0, 0.86, -0.28), 0.284, 0.72, "straw", RIM)
	for x: float in [-0.195, 0.195]:
		kit.band(self, Vector3(x, 0.86, -0.28), 0.301, 0.032, "bronze", RIM)
		kit.strip(self, Vector3(x, 0.705, 0.47), Vector3(x, 0.991, -0.03), 0.04, "carved")
