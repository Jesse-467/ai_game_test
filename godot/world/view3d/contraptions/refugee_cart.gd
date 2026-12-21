@tool
extends "res://world/view3d/contraptions/piece.gd"
## 常山官道。车斗侧翻，一轮压在下面，另一轮脱轴斜倚。残檄和两束止血草由同一次翻查取走。
const PAPER := Vector3(-0.063, 0.061, 0.299)
const HERBS := Vector3(0.421, 0.055, 0.283)
const RIM := 0.333

var _page: Node3D
var _bundles: Node3D
var _gleam: Node3D


func model() -> Vector2:
	peak_height = 0.834
	duration = 0.82
	cycles = true
	kit.film(frame, Vector3(-0.554, 0.012, 0.0), Vector2(1.851, 0.981), "shadow_disc")
	kit.film(frame, Vector3(0.923, 0.012, -0.034), Vector2(0.985, 0.824), "shadow_disc")
	var bed := pivot(frame, Vector3(-0.754, 0.406, -0.036), Vector3(1.43, -0.035, 0.017))
	_cart_body(bed)
	_shafts()
	_wheels(bed)
	_luggage()
	_notice()
	_medicine()
	return Vector2(3, 1)


func _cart_body(bed: Node3D) -> void:
	# 整只车斗和下方的木轮按同一根车轴侧翻。斗口朝向官道南面的田畦。
	for i in 5:
		var at := Vector3(0, 0, 0.113 * (i - 2))
		kit.box(bed, at, Vector3(1.196, 0.059, 0.107), "wood_warm" if i % 2 else "wood_dark")
	for side: float in [-1, 1]:
		var edge := 0.267 * side
		kit.box(bed, Vector3(0, 0.041, edge), Vector3(1.229, 0.119, 0.072), "wood_dark")
		for layer in 2:
			var center := Vector3(0, 0.147 + 0.113 * layer, edge)
			kit.box(bed, center, Vector3(1.181, 0.102, 0.043), "wood_warm")
		for x: float in [-0.56, -0.055, 0.531]:
			var brace := Vector3(x, 0.175, edge * 1.079)
			kit.box(bed, brace, Vector3(0.046, 0.345, 0.037), "wood_dark")
			kit.bead(bed, brace + Vector3(0, 0.104, 0.022 * side), Vector3.ONE * 0.032, "bronze")
		kit.box(bed, Vector3(0.586 * side, 0.165, 0), Vector3(0.048, 0.266, 0.501), "wood_dark")
		kit.box(bed, Vector3(0.586 * side, 0.307, 0), Vector3(0.073, 0.061, 0.598), "wood_warm")


func _shafts() -> void:
	# 上辕折损，露一段浅色木心。长辕尽头斜搁在泥里。
	var break_at := Vector3(0.344, 0.413, -0.128)
	kit.strip(frame, Vector3(-0.337, 0.678, -0.065), break_at, 0.089, "wood_dark")
	kit.strip(frame, break_at, break_at + Vector3(0.116, -0.019, -0.023), 0.041, "straw")
	kit.strip(frame, break_at, break_at + Vector3(0.059, -0.064, 0.021), 0.034, "wood_warm")
	kit.strip(frame, Vector3(-0.342, 0.132, 0.023), Vector3(1.408, 0.052, 0.134),
		0.091, "wood_dark")
	kit.strip(frame, Vector3(1.216, 0.061, 0.123), Vector3(1.405, 0.052, 0.134),
		0.102, "straw")
	kit.strip(frame, Vector3(0.041, 0.117, 0.052), Vector3(0.143, 0.495, -0.098),
		0.045, "wood_warm")


func _wheels(bed: Node3D) -> void:
	var axle := Vector3(0.021, -0.056, 0)
	var cross := Vector3(PI * 0.5, 0, 0)
	kit.drum(bed, axle, 0.092, 0.781, "wood_dark", cross)
	kit.drum(bed, axle + Vector3.FORWARD * 0.344, 0.131, 0.059, "straw", cross)
	var lower := pivot(bed, axle + Vector3.BACK * 0.324, -cross)
	_wheel(lower)
	# 北缘落地，南缘枕在横辕上。刀痕朝上，斜俯视下仍能看见轮辐。
	var loose := pivot(frame, Vector3(0.937, 0.104, -0.061), Vector3(-0.236, -0.14, 0.023))
	_wheel(loose)
	# 脱落轮的迎光边上，两道切口先见深缝，再见新鲜木屑。
	for angle: float in [1.157, 1.399]:
		var outward := Vector3(cos(angle), 0, sin(angle))
		var tangent := Vector3(-outward.z, 0, outward.x)
		var a := outward * 0.263 + Vector3.UP * 0.028
		var b := outward * 0.345 + Vector3.UP * 0.028 + tangent * 0.041
		kit.strip(loose, a, b, 0.029, "dark_ink")
		kit.strip(loose, a + tangent * 0.018, b + tangent * 0.018, 0.018, "linen")


func _wheel(node: Node3D) -> void:
	kit.band(node, Vector3.ZERO, RIM * 2.0, 0.071, "wood_warm")
	kit.band(node, Vector3.ZERO, 0.591, 0.055, "wood_dark")
	kit.drum(node, Vector3.ZERO, 0.157, 0.125, "wood_dark")
	kit.drum(node, Vector3.UP * 0.042, 0.116, 0.052, "bronze")
	kit.drum(node, Vector3.UP * 0.069, 0.064, 0.011, "dark_ink")
	for i in 10:
		var angle := TAU * i / 10.0
		var direction := Vector3(cos(angle), 0, sin(angle))
		kit.strip(node, direction * 0.047, direction * 0.303, 0.031, "wood_warm")


func _luggage() -> void:
	# 车壁下压着一只蓝布包袱，翻查后仍然留在原地。
	var parcel := Vector3(-0.948, 0.192, 0.253)
	kit.rock(frame, parcel, Vector3(0.683, 0.376, 0.381), "navy_silk", Vector3(0.059, 0.127, 0.017))
	var knot := parcel + Vector3(0.031, 0.181, 0.002)
	for side: float in [-1, 1]:
		kit.strip(frame, parcel + Vector3(side * 0.256, 0.014, 0.117), knot, 0.058, "tent_canvas")
		kit.strip(frame, knot, knot + Vector3(side * 0.092, 0.047, 0.017), 0.059, "navy_silk")
	kit.bead(frame, knot, Vector3(0.115, 0.092, 0.105), "tent_canvas")


func _notice() -> void:
	_page = pivot(mechanism, PAPER)
	# 残纸在车沿下，错落的纸边、卷起的一端与墨痕共用一个可收走的节点。
	for i in 7:
		var strip := Vector3(0.064 * (i - 3), sin(1.48 * i) * 0.004, 0)
		kit.box(_page, strip, Vector3(0.066, 0.013, 0.232 + 0.017 * (i % 4)), "linen")
		if i > 0 and i < 6:
			for j in 3:
				var word := strip + Vector3(0.0, 0.01, (j - 1) * 0.049)
				kit.box(_page, word, Vector3(0.016 + 0.007 * ((i + j) % 3), 0.007, 0.026), "dark_ink")
	kit.drum(_page, Vector3(-0.224, 0.032, 0), 0.087, 0.294, "linen", Vector3(PI * 0.5, 0, 0))
	kit.drum(_page, Vector3(-0.224, 0.032, 0.148), 0.048, 0.008, "straw", Vector3(PI * 0.5, 0, 0))
	_gleam = pivot(mechanism)
	kit.bead(_gleam, Vector3.ZERO, Vector3(0.024, 0.139, 0.024), "gleam")
	kit.bead(_gleam, Vector3.ZERO, Vector3(0.103, 0.026, 0.023), "gleam")


func _medicine() -> void:
	_bundles = pivot(mechanism, HERBS)
	for side: float in [-1, 1]:
		var tie := Vector3(side * 0.116, 0.029, 0)
		for i in 7:
			var fan := (i - 3) * 0.027
			var root := tie + Vector3(fan * 0.16, -0.027, 0.124)
			var tip := tie + Vector3(fan + side * 0.032, 0.097 + sin(i * 2.46) * 0.039, -0.107)
			kit.strip(_bundles, root, tie, 0.016, "straw")
			kit.strip(_bundles, tie, tip, 0.026, "bamboo" if i % 2 else "leaf")
			kit.bead(_bundles, tip, Vector3(0.042, 0.026, 0.069), "bamboo" if i % 3 else "straw")
		kit.band(_bundles, tie, 0.093, 0.025, "linen", Vector3(1.131, 0, 0))


func pose(progress: float, time: float) -> void:
	_gleam.visible = stage == Stage.WAITING
	if _gleam.visible:
		var shine := 0.6 + 0.38 * cos(3.2 * time)
		_gleam.position = PAPER + Vector3(0.137, 0.16 + 0.026 * shine, 0.012)
		_gleam.scale = Vector3.ONE * shine
	var lift := smoothstep(0.0, 0.69, progress)
	_bundles.visible = lift < 1.0
	_bundles.position = HERBS + Vector3(-0.135, 0.39, -0.045) * lift
	_bundles.rotation.z = 0.241 * sin(PI * lift)
	_bundles.scale = Vector3.ONE * maxf(0.012, 1.0 - smoothstep(0.51, 1.0, lift))
	var fold := smoothstep(0.194, 1.0, progress)
	_page.visible = fold < 1.0
	_page.position = PAPER + Vector3(0.052, 0.427, -0.04) * fold
	_page.rotation = Vector3(0.127 + fold * 0.26, -0.094, 0.061 - 0.194 * fold)
	_page.scale = Vector3.ONE * maxf(0.012, 1.0 - smoothstep(0.49, 1.0, fold))
