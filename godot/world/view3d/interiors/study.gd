@tool
extends RefCounted
## 书架、书案与屏风按房内宽度拆成木作开间。细件同材质合批，凹凸都留在原占地内。
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Inlay = preload("res://world/view3d/interiors/inlay.gd")
const FACING := Vector3(PI * 0.5, 0, 0)
const LININGS := ["carved_red", "blue_brocade", "navy_silk", "wood_dark"]


static func furnish(root: Node3D, kit: Kit, feature: Dictionary) -> void:
	var area: Rect2i = feature.area
	var seed_key := absi(17 * area.position.x + 7 * area.position.y + feature.variant)
	match feature.kind:
		"study_desk": desk(root, kit, float(area.size.x), seed_key, feature.site == "academy_books")
		"scroll_shelf": shelf(root, kit, float(area.size.x), seed_key)
		"screen": screen(root, kit, float(area.size.x), seed_key)
		"herbs": herb_rack(root, kit, float(area.size.x), seed_key)
	kit.flush()


static func shelf(root: Node3D, kit: Kit, width: float, seed_key: int) -> void:
	var w := width - 0.074
	kit.box(root, Vector3(0, 1.13, -0.299), Vector3(w, 2.13, 0.138), "wood_dark")
	var bays := maxi(1, roundi((w - 0.12) / 0.924))
	var span := (w - 0.13) / bays
	for i in bays + 1:
		var x := (i - bays * 0.5) * span
		kit.box(root, Vector3(x, 1.11, 0), Vector3(0.096, 2.22, 0.717), "wood_warm")
		for level in [0.173, 2.141]:
			kit.box(root, Vector3(x, level, 0.357), Vector3(0.111, 0.154, 0.027), "bronze")
	for i in 5:
		var y := 0.136 + i * 0.508
		kit.box(root, Vector3.UP * y, Vector3(w, 0.076, 0.723), "carved_red" if i % 4 == 0 else "wood_warm")
		if i == 4:
			break
		for n in bays:
			var center := Vector3((n + 0.5 - bays * 0.5) * span, y + 0.038, 0.028)
			var variant := (seed_key + i * 3 + n * 13 + n * i) % 10
			if i == 0 and variant % 3 == 0:
				_drawer(root, kit, center, span - 0.124)
			elif variant in [0, 1, 3, 7]:
				_manuscripts(root, kit, center, span - 0.131, variant + i)
			elif variant in [4, 5, 9]:
				_rolls(root, kit, center, span - 0.15, variant)
			else:
				_slips(root, kit, center, span - 0.146, i + n)
	kit.box(root, Vector3.UP * 2.226, Vector3(width, 0.066, 0.783), "wood_dark")


static func _drawer(parent: Node3D, kit: Kit, at: Vector3, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		var drawer := at + Vector3(side * width * 0.247, 0.2, 0.037)
		kit.box(parent, drawer, Vector3(width * 0.477, 0.389, 0.55), "carved_red")
		kit.band(parent, drawer + Vector3(0, 0.005, 0.301), 0.129, 0.018, "bronze", FACING)


static func _manuscripts(parent: Node3D, kit: Kit, at: Vector3, width: float, choice: int) -> void:
	for n in 2 + choice % 3:
		var x := sin(choice * 8.12 + n * 3.51) * width * 0.067
		var center := at + Vector3(x, 0.052 + n * 0.103, 0.01)
		var extents := Vector3(width * (0.84 if n % 2 else 0.79), 0.093, 0.479)
		var lining: String = LININGS[(n + choice) % LININGS.size()]
		kit.box(parent, center, extents, lining)
		kit.box(parent, center + Vector3.BACK * 0.242, Vector3(extents.x * 0.94, 0.051, 0.009), "parchment")
		kit.box(parent, center + Vector3.LEFT * width * 0.19, Vector3(0.038, 0.104, 0.495), "wood_dark")


static func _rolls(parent: Node3D, kit: Kit, at: Vector3, width: float, choice: int) -> void:
	var count := clampi(floori(width / 0.154), 2, 5)
	var pitch := minf(width / count, 0.181)
	for row in 2:
		for i in count - row:
			var x := (i + 0.5 - (count - row) * 0.5) * pitch
			var roll := at + Vector3(x, (0.489 + row * 0.838) * pitch, 0.023 * cos(i + row))
			var tone := "parchment" if (i + choice) % 3 else "grain"
			kit.drum(parent, roll, pitch * 0.96, 0.454, tone, FACING)
			kit.drum(parent, roll + Vector3.BACK * 0.106, pitch * 1.032, 0.057, "vermillion", FACING)
			kit.drum(parent, roll + Vector3.BACK * 0.232, 0.041, 0.052, "wood_dark", FACING)


static func _slips(parent: Node3D, kit: Kit, at: Vector3, width: float, choice: int) -> void:
	var count := clampi(floori(width / 0.178), 2, 5)
	var span := width / count
	for i in count:
		var h := 0.344 + 0.041 * cos(i * 2.23 + choice)
		var x := (i + 0.5 - count * 0.5) * span
		var parcel := at + Vector3(x, h * 0.5, 0)
		kit.box(parent, parcel, Vector3(span * 0.89, h, 0.47), "bamboo_book")
		kit.box(parent, parcel, Vector3(span * 0.955, 0.051, 0.496), "wood_dark")


static func desk(root: Node3D, kit: Kit, width: float, choice: int, atlas: bool) -> void:
	var w := width - 0.084
	for side: float in [-1.0, 1.0]:
		var x := w * side * 0.39
		for end: float in [-1.0, 1.0]:
			var leg := Vector3(x, 0.273, end * 0.29)
			kit.box(root, leg, Vector3(0.121, 0.546, 0.107), "wood_dark")
			kit.box(root, leg + Vector3.UP * 0.159, Vector3(0.133, 0.047, 0.124), "bronze")
		kit.box(root, Vector3(x, 0.088, 0), Vector3(0.153, 0.137, 0.705), "wood_warm")
	kit.box(root, Vector3.UP * 0.518, Vector3(w * 0.953, 0.146, 0.61), "carved_red")
	kit.box(root, Vector3.UP * 0.621, Vector3(w, 0.097, 0.849), "wood_warm")
	var sheet := Vector3(w * -0.075, 0.681, 0.038)
	var size := Vector3(minf(1.224, w * 0.427), 0.023, 0.628)
	if atlas:
		kit.film(root, sheet, Vector2(size.x, size.z), "command_map")
	else:
		kit.box(root, sheet, size, "bamboo_book" if choice % 2 else "parchment", Vector3.UP * 0.063)
	for side: float in [-1.0, 1.0]:
		var roller := sheet + Vector3(side * size.x * 0.5, 0.018, side * -0.026)
		kit.drum(root, roller, 0.053, 0.68, "wood_dark", Vector3(PI * 0.5, 0.063, 0))
		for y: float in [-1.0, 1.0]:
			var cap := roller + Vector3(y * 0.021, 0.0, y * 0.287)
			kit.drum(root, cap, 0.062, 0.036, "gold_trim", FACING)
	var stone := Vector3(w * 0.316, 0.697, 0.176)
	kit.box(root, stone, Vector3(0.279, 0.061, 0.192), "mountain_slate")
	kit.bead(root, stone + Vector3.UP * 0.026, Vector3(0.21, 0.021, 0.111), "dark_ink")
	var brush := Vector3(w * 0.214, 0.706, 0.003)
	kit.strip(root, brush + Vector3(-0.056, 0.0, -0.267), brush + Vector3(0.047, 0.0, 0.223), 0.029, "wood_dark", true)
	kit.strip(root, brush + Vector3(0.047, 0.0, 0.222), brush + Vector3(0.065, 0.0, 0.307), 0.034, "linen", true)
	if w > 2.6:
		_manuscripts(root, kit, Vector3(-w * 0.354, 0.671, 0.034), 0.674, choice)
		var pot := Vector3(w * 0.367, 0.681, -0.18)
		kit.drum(root, pot + Vector3.UP * 0.109, 0.171, 0.21, "celadon")
		for i in 3:
			kit.strip(root, pot + Vector3.UP * 0.194, pot + Vector3((i - 1) * 0.074, 0.452 + i * 0.038, 0), 0.031, "bamboo", true)


static func screen(root: Node3D, kit: Kit, width: float, choice: int) -> void:
	var count := maxi(3, roundi(width * 1.2))
	var panel := (width - 0.133) / count
	for i in count:
		var x := (i + 0.5 - count * 0.5) * panel
		var turn := Vector3.UP * (0.184 if i % 2 else -0.184)
		kit.box(root, Vector3(x, 0.995, 0), Vector3(panel, 1.754, 0.089), "wood_dark", turn)
		kit.box(root, Vector3(x, 1.05, 0.046), Vector3(panel - 0.084, 1.414, 0.054), "lattice", turn)
		if i == (count >> 1):
			Inlay.hang(root, kit.materials, Vector3(x, 1.04, 0.095), Vector2(panel - 0.107, 1.26),
				"medicine_drape" if choice % 2 else "rice_banner", turn)
		for y: float in [0.259, 1.841]:
			kit.box(root, Vector3(x, y, 0), Vector3(panel + 0.049, 0.074, 0.169), "carved_red", turn)
		if i in [0, count - 1]:
			kit.box(root, Vector3(x, 0.085, 0), Vector3(0.115, 0.17, 0.596), "wood_dark")


static func herb_rack(root: Node3D, kit: Kit, width: float, choice: int) -> void:
	for side: float in [-0.43, 0.43]:
		for end: float in [-0.329, 0.329]:
			kit.drum(root, Vector3(width * side, 0.613, end), 0.079, 1.226, "bamboo")
	for y: float in [0.466, 1.108]:
		kit.box(root, Vector3.UP * y, Vector3(width, 0.085, 0.784), "straw")
		var count := maxi(2, floori(width / 0.693))
		for i in count:
			var base := Vector3(width * ((i + 0.5) / count - 0.5), y + 0.078, 0)
			kit.drum(root, base, 0.573, 0.068, "wood_warm")
			kit.band(root, base + Vector3.UP * 0.04, 0.589, 0.092, "grain")
			var leaf: String = ["bamboo", "leaf", "vermillion", "grain"][(i + choice + roundi(y * 5.0)) % 4]
			for blade in 11:
				var a := 2.4 * blade
				var size := Vector3(0.101, 0.072 + (blade % 4) * 0.008, 0.162)
				var p := base + Vector3(0.154 * sin(a), 0.076, 0.142 * cos(a))
				kit.bead(root, p, size, leaf)
