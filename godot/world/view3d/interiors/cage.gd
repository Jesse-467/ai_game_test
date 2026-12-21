@tool
extends RefCounted
## 法场木笼、驿道槛车和牢中铁栅。前栏、后栏和门锁沿各自承台装配。
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Stock = preload("res://world/view3d/pixel_materials.gd")
const DECK := 0.16
const AXLE := 0.297
const RIM := Vector3(PI * 0.5, 0, 0)


static func install(root: Node3D, stock: Stock, area: Rect2i, mobile: bool) -> void:
	var kit := Kit.new(stock)
	var carriage := AXLE if mobile else 0.0
	var w := area.size.x - 0.09
	var d := area.size.y - (0.48 if mobile else 0.09)
	var bottom := DECK + carriage
	var top := bottom + 1.989
	var bar := "wood_dark" if mobile else "iron"
	var post := w * 0.5 - 0.074
	var depth := d * 0.5 - 0.073
	var gaps := maxi(5, ceili((w - 0.184) / 0.374))
	if gaps % 2 == 0:
		gaps += 1
	kit.box(root, Vector3.UP * (carriage + DECK * 0.5), Vector3(w, DECK, d), "wood_warm")
	for side: float in [-1.0, 1.0]:
		var z := side * depth
		for i in gaps + 1:
			var x := lerpf(-post, post, float(i) / gaps)
			var end := i == 0 or i == gaps
			var diameter := 0.136 if end else 0.075
			var center := Vector3(x, (bottom + top) * 0.5, z)
			kit.drum(root, center, diameter, top - bottom, "wood_dark" if end else bar)
			if end or (i + 1) % 3 == 0:
				for high: float in [bottom + 0.139, top - 0.115]:
					kit.drum(root, Vector3(x, high, z), diameter + 0.023, 0.094, "bronze")
		for y: float in [bottom + 0.086, top - 0.092]:
			kit.box(root, Vector3(0, y, z), Vector3(w, 0.091, 0.103), "wood_dark")
		for i in maxi(1, roundi(d * 2.0)):
			var fraction := (i + 0.5) / roundi(d * 2.0)
			kit.drum(root, Vector3(post * side, (bottom + top) * 0.5, (fraction - 0.5) * (d - 0.081)),
				0.079, top - bottom, bar)
		kit.box(root, Vector3(post * side, top, 0), Vector3(0.16, 0.12, d), "carved")
	kit.box(root, Vector3.UP * top, Vector3(w, 0.124, d), "board")
	for x: float in [-0.418, 0, 0.418]:
		kit.box(root, Vector3(x * w, top + 0.063, 0), Vector3(0.091, 0.056, d), "iron")
	for y: float in [top - 0.215, bottom + 0.235]:
		kit.box(root, Vector3(0, y, depth + 0.066), Vector3(w, 0.086, 0.049), "carved_red")
	var lock := Vector3(w * 0.222, bottom + 0.729, depth + 0.064)
	kit.box(root, lock, Vector3(minf(1.067, w * 0.49), 0.127, 0.057), "wood_dark")
	kit.band(root, lock + Vector3.BACK * 0.051, 0.165, 0.031, "bronze", RIM)
	kit.box(root, lock + Vector3(0, -0.086, 0.078), Vector3(0.146, 0.134, 0.047), "gold_trim")
	if mobile:
		_carriage(root, kit, w, d)
	kit.flush()


static func _carriage(root: Node3D, kit: Kit, width: float, depth: float) -> void:
	for x: float in [-0.317, 0.317]:
		var axle := Vector3(width * x, AXLE, 0)
		kit.drum(root, axle, 0.102, depth + 0.299, "iron", RIM)
		for side: float in [-1, 1]:
			var hub := axle + Vector3.BACK * side * (depth * 0.5 + 0.089)
			kit.band(root, hub, AXLE * 2.0, 0.055, "wood_dark", RIM)
			kit.drum(root, hub, 0.108, 0.132, "bronze", RIM)
			for ray in 6:
				kit.box(root, hub, Vector3(0.026, AXLE * 1.78, 0.026), "wood_warm", Vector3(0, 0, PI * ray / 6.0))
