@tool
extends Node3D
## 住处与书斋的小件由房内占地生成。可检查部位和玩家可以站立的脚点分开。
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const ScriptFace = preload("res://world/view3d/interiors/inscription.gd")
const PASSAGES := [
	"子曰學而時習之不亦說乎有朋自遠方來不亦樂乎人不知而不慍不亦君子乎",
	"曾子曰吾日三省吾身為人謀而不忠乎與朋友交而不信乎傳不習乎",
	"子曰溫故而知新可以為師矣子曰學而不思則罔思而不學則殆",
	"子曰三人行必有我師焉擇其善者而從之其不善者而改之"
]
const Materials = preload("res://world/view3d/pixel_materials.gd")

var _detail: Node3D
var _taken := ""


func build(feature: Dictionary, stock: Materials) -> void:
	var kit := Workshop.new(stock)
	var size := Vector2(feature.area.size)
	_detail = Node3D.new()
	add_child(_detail)
	if not feature.site.is_empty():
		set_meta(&"site", feature.site)
	match feature.kind:
		"stone_classics": _steles(kit, size.x)
		"sleeping_mat": _bed(kit, size, feature.site)
		"rope_basket": _basket(kit, not feature.site.is_empty())
		"book_dryer": _drying(kit, size)
		"herb_cabinet": _medicine(kit, size)
		"night_stand": _washstand(kit)
	kit.flush()


func sync(flags: Dictionary) -> void:
	_detail.visible = _taken.is_empty() or not flags.get(_taken, false)


func _bed(kit: Workshop, size: Vector2, site: String) -> void:
	var w := size.x - 0.13
	var d := size.y - 0.11
	var low := 0.38
	kit.box(self, Vector3.UP * low, Vector3(w, 0.13, d), "carved")
	kit.box(self, Vector3.UP * (low + 0.098), Vector3(w - 0.14, 0.07, d - 0.09), "straw")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.box(self, Vector3(sx * (w * 0.5 - 0.12), 0.18, sz * (d * 0.5 - 0.12)),
				Vector3(0.144, 0.36, 0.144), "wood_dark")
		kit.box(self, Vector3((w * 0.5 - 0.144) * sx, 0.209, 0), Vector3(0.1, 0.081, d - 0.16), "wood_warm")
		kit.box(self, Vector3((w * 0.5 - 0.095) * sx, 0.61, 0), Vector3(0.125, 0.28, d), "carved")
	var pillow := Vector3(-w * 0.29, 0.57, 0.02)
	var cloth := "navy_silk" if site == "t2_pillow" else "leaf"
	kit.bead(self, pillow, Vector3(0.6, 0.235, minf(0.96, d * 0.78)), "linen")
	kit.box(self, Vector3(w * 0.19, 0.58, 0.02), Vector3(w * 0.44, 0.157, d * 0.78), cloth)
	kit.box(self, Vector3(0.024, 0.636, 0.02), Vector3(0.18, 0.105, d * 0.82), "linen")
	for stripe in [0.23, 0.29]:
		kit.box(self, Vector3(stripe * w, 0.664, 0.02), Vector3(0.026, 0.022, d * 0.769), "gold_trim")
	if site == "t2_pillow":
		_taken = "CLUE_T2_PILLOW"
		# 蓝布包裹从榻下露出一角。
		var package := Vector3(-0.48, 0.14, 0.42 * d)
		kit.bead(_detail, package, Vector3(0.54, 0.26, 0.43), "navy_silk")
		kit.band(_detail, package, 0.47, 0.038, "straw")
	elif site == "t2_towel":
		_taken = "FLAG_T2_TOWEL"
		var bundle := Vector3(-0.29, 0.534, 0.284 * d)
		kit.box(_detail, bundle, Vector3(0.46, 0.087, 0.27), "linen")
		kit.box(_detail, bundle + Vector3.UP * 0.056, Vector3(0.42, 0.041, 0.24), "celadon")


func _basket(kit: Workshop, tied: bool) -> void:
	kit.drum(self, Vector3.UP * 0.235, 0.635, 0.47, "grain")
	for y: float in [0.058, 0.269, 0.476]:
		kit.band(self, Vector3.UP * y, 0.681, 0.038, "wood_warm")
	for i in 12:
		var angle := TAU * i / 12
		kit.drum(self, Vector3(sin(angle) * 0.317, 0.245, cos(angle) * 0.317), 0.026, 0.484, "bamboo")
	if not tied:
		return
	_taken = "CLUE_T2_CORD"
	for i in 3:
		kit.band(_detail, Vector3.UP * (0.503 + 0.048 * i), 0.423 - 0.012 * i, 0.05, "linen")
	var knot := Vector3(0.095, 0.547, 0.38)
	kit.strip(_detail, Vector3.UP * 0.59, knot, 0.041, "linen", true)
	kit.strip(_detail, knot, Vector3(0.08, 0.075, 0.43), 0.042, "linen", true)


func _drying(kit: Workshop, size: Vector2) -> void:
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.34, 0.34]:
			kit.strip(self, Vector3(x * size.x, 0.0, z), Vector3(x * size.x, 0.75, -z), 0.076, "bamboo", true)
	kit.box(self, Vector3.UP * 0.72, Vector3(size.x, 0.067, 0.86), "straw")
	for end: float in [-1, 1]:
		kit.box(self, Vector3(size.x * end * 0.475, 0.79, 0), Vector3(0.064, 0.125, 0.89), "carved")
		kit.box(self, Vector3(0, 0.79, end * 0.431), Vector3(size.x, 0.125, 0.048), "carved")
	for i in 14:
		var slip := Vector3(i * 0.079 - 0.72, 0.777, 0.034 * sin(i))
		kit.box(self, slip, Vector3(0.067, 0.035, 0.61), "wood_warm" if i % 3 else "grain")
	for band: float in [-0.16, 0.16]:
		kit.box(self, Vector3(-0.20, 0.803, band), Vector3(1.17, 0.019, 0.015), "linen")
	kit.drum(self, Vector3(0.641, 0.852, -0.01), 0.164, 0.63, "linen", Vector3(PI * 0.5, 0.11, 0))


func _washstand(kit: Workshop) -> void:
	kit.drum(self, Vector3.UP * 0.13, 0.55, 0.26, "wood_warm")
	kit.band(self, Vector3.UP * 0.22, 0.603, 0.033, "iron")
	kit.drum(self, Vector3.UP * 0.292, 0.47, 0.084, "celadon")
	kit.band(self, Vector3.UP * 0.342, 0.53, 0.06, "bronze")
	kit.box(self, Vector3(0.192, 0.275, 0.233), Vector3(0.17, 0.309, 0.082), "linen", Vector3(0.3, 0.6, 0))


func _medicine(kit: Workshop, size: Vector2) -> void:
	var span := size.x - 0.12
	var count := maxi(4, roundi(span / 0.4))
	var gap := span / count
	kit.box(self, Vector3.UP * 0.855, Vector3(span, 1.71, 0.70), "wood_dark")
	for row in 5:
		for i in count:
			var inset := 0.115 if (row + i * 4) % 23 == 2 else 0.0
			var drawer := Vector3((i + 0.5) * gap - span * 0.5, 0.22 + row * 0.3, 0.35 + inset)
			kit.box(self, drawer, Vector3(gap - 0.034, 0.26, 0.076 + 2.0 * inset), "carved")
			kit.box(self, drawer + Vector3(0, 0.058, 0.045 + inset), Vector3(0.148, 0.063, 0.014), "linen")
			kit.bead(self, drawer + Vector3(0, -0.05, 0.057 + inset), Vector3.ONE * 0.07, "gold_trim")
	kit.box(self, Vector3.UP * 1.712, Vector3(size.x, 0.092, 0.865), "wood_warm")
	for i in maxi(1, floori(span)):
		var base := Vector3((i + 0.56) - span * 0.5, 1.85, 0)
		kit.bead(self, base, Vector3(0.242, 0.255, 0.242), "pottery")
		kit.drum(self, base + Vector3.UP * 0.143, 0.18, 0.091, "banner_red")


func _steles(kit: Workshop, width: float) -> void:
	var count := maxi(1, roundi(width / 1.2))
	var step := width / count
	var span := step * 0.812
	for i in count:
		var base := Vector3((i + 0.5) * step - width * 0.5, 0, 0)
		kit.box(self, base + Vector3.UP * 0.082, Vector3(step * 0.96, 0.164, 0.752), "stone_wall")
		kit.box(self, base + Vector3.UP * 0.92, Vector3(span, 1.61, 0.295), "stone_coping")
		kit.box(self, base + Vector3.UP * 1.76, Vector3(span + 0.08, 0.123, 0.417), "stone_wall")
		kit.box(self, base + Vector3.UP * 1.854, Vector3(span - 0.02, 0.07, 0.31), "stone_coping")
		kit.box(self, base + Vector3(0, 0.95, 0.162), Vector3(span * 0.89, 1.37, 0.041), "dark_ink")
		ScriptFace.carve(self, PASSAGES[i % PASSAGES.size()], base + Vector3(0, 0.957, 0.192),
			Vector2(span * 0.84, 1.28), 8, Color("e1d7c1"))
