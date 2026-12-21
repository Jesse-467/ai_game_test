@tool
extends Node3D
## 茶、食、酒器的实际支承面。常设杯盏随桌案保留，仅当有待用食物时有热气。
const District = preload("res://world/district.gd")
const Service = District.Service
const Stock = preload("res://world/view3d/pixel_materials.gd")
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Steam = preload("res://world/view3d/plume.gd")
const Flame = preload("res://world/view3d/embers.gd")
const Joinery = preload("res://world/view3d/woodcraft.gd")
const TABLE_HEIGHT := 0.706

var site := ""
var _serving := Node3D.new()
var _steam := Node3D.new()
var _clears := false
var _kettle: Node3D
var _oven: Node3D
var _broth: Node3D
var _spill: Node3D
var _tip := 0.0
var _tipping := false
var _ready_state := false


func build(record: Dictionary, stock: Stock) -> void:
	site = record.site
	set_meta(&"site", site)
	add_child(_serving)
	_serving.add_child(_steam)
	var kind: int = Service.TEA if record.kind == "tea_service" else record.variant
	var span := Vector2(record.area.size)
	var kit := Kit.new(stock)
	match kind:
		Service.COUNTER_TEA:
			_clears = true
			var cup := Vector3(-0.139, Joinery.COUNTER_TOP, 0.211)
			_bowl(kit, _serving, cup, 0.314, "celadon", "bronze")
			_wisp(cup + Vector3.UP * 0.16, 0.62)
		Service.POT, Service.MEDICINE:
			_cauldron(kit, kind == Service.MEDICINE)
		Service.VAT:
			barrel(self, kit, Vector3.ZERO, 0.799)
		_:
			_table(kit, span, kind)
	kit.flush()


func sync(active: bool, flags: Dictionary) -> void:
	_serving.visible = active or not _clears
	_steam.visible = active
	if site == "t3_porridge":
		var tipped: bool = flags.get("FLAG_T3_SAVED_PORRIDGE", false)
		if not _ready_state:
			_tip = 1.0 if tipped else 0.0
			_ready_state = true
			_tip_pose()
		_tipping = tipped and _tip < 1.0


func advance(delta: float) -> void:
	if not _tipping:
		return
	_tip = minf(1.0, _tip + delta / 0.64)
	_tip_pose()
	_tipping = _tip < 1.0


func _tip_pose() -> void:
	var phase := smoothstep(0.02, 0.95, _tip)
	# 锅底从火口翘起，滚到灶边。动作结束保留落地的锅和泼出的粥迹。
	_kettle.rotation.z = -phase * 1.78
	_kettle.position = Vector3(0.147 * phase, 0.546 - phase * 0.143 + sin(phase * PI) * 0.271, 0.024 * phase)
	_oven.visible = _tip < 0.53
	_broth.visible = _tip < 0.43
	_spill.visible = _tip > 0.39
	var spread := maxf(0.01, smoothstep(0.39, 0.89, _tip))
	_spill.scale = Vector3(spread, 1.0, spread)


func _table(kit: Kit, span: Vector2, kind: int) -> void:
	var w := span.x - 0.084
	var d := span.y - 0.068
	if site == "t3_convoy_wine":
		kit.box(self, Vector3.UP * 0.167, Vector3(w, 0.333, d), "straw")
		kit.box(self, Vector3.UP * 0.406, Vector3(w * 0.856, 0.146, d * 0.878), "grain")
		for x: float in [-0.27, 0.27]:
			kit.box(self, Vector3(x, 0.242, 0), Vector3(0.035, 0.487, d + 0.009), "wood_dark")
		_jar(kit, Vector3.UP * 0.481, 0.724)
		return
	var wood := "wood_dark" if kind == Service.WINE else "wood_warm"
	if site == "t3_comrades_wine":
		wood = "stone_coping"
	var top := Vector3.UP * TABLE_HEIGHT
	for side: float in [-1.0, 1.0]:
		var end := w * side * 0.382
		for edge: float in [-1.0, 1.0]:
			var leg := Vector3(end, 0.306, d * edge * 0.317)
			kit.box(self, leg, Vector3(0.107, 0.612, 0.114), "wood_dark")
			kit.box(self, leg + Vector3.DOWN * 0.26, Vector3(0.131, 0.092, 0.13), "bronze")
		kit.box(self, Vector3(end, 0.174, 0), Vector3(0.081, 0.092, d * 0.676), "carved_red")
	kit.box(self, top + Vector3.DOWN * 0.119, Vector3(w - 0.134, 0.134, d * 0.797), "carved_red")
	kit.box(self, top + Vector3.DOWN * 0.053, Vector3(w, 0.106, d), wood)
	kit.box(self, top + Vector3.DOWN * 0.069, Vector3(w + 0.017, 0.017, d + 0.014), "bronze")
	if kind == Service.SOUP:
		_bowl(kit, _serving, top, 0.487, "celadon", "grain")
		_wisp(top + Vector3.UP * 0.184, 0.69)
		_chopsticks(kit, top + Vector3.RIGHT * 0.312)
		return
	var vessels := maxi(1, floori(span.x))
	for i in vessels:
		var base := top + Vector3(w * ((i + 0.5) / vessels - 0.5), 0, 0)
		if kind in [Service.MEAL, Service.WINE] and i % 2 == 0:
			_jar(kit, base + Vector3(-0.129, 0, -0.116), 0.55 if kind == Service.WINE else 0.382)
		elif kind == Service.MEAL:
			_bowl(kit, _serving, base + Vector3(0, 0, -0.084), 0.411, "celadon", "leaf")
		else:
			_tea(kit, base + Vector3(-0.071, 0, -0.102))
		_bowl(kit, self, base + Vector3(0.251, 0, 0.217), 0.217, "celadon", "bronze")
		_bowl(kit, self, base + Vector3(-0.276, 0, 0.268), 0.18, "pottery", "bronze")
		if kind == Service.MEAL:
			_chopsticks(kit, base + Vector3(0.354, 0, -0.12))


static func _bowl(kit: Kit, parent: Node3D, at: Vector3, width: float, material: String, contents: String) -> void:
	kit.drum(parent, at + Vector3.UP * width * 0.043, width * 1.223, width * 0.086, "wood_dark")
	kit.drum(parent, at + Vector3.UP * width * 0.143, width * 0.566, width * 0.127, material)
	kit.bead(parent, at + Vector3.UP * width * 0.289, Vector3(0.969, 0.309, 0.969) * width, material)
	kit.drum(parent, at + Vector3.UP * width * 0.38, width * 0.836, width * 0.067, contents)
	kit.band(parent, at + Vector3.UP * width * 0.418, width, width * 0.081, material)


func _chopsticks(kit: Kit, at: Vector3) -> void:
	for x: float in [-0.023, 0.023]:
		kit.box(self, at + Vector3(x, 0.016, 0), Vector3(0.024, 0.026, 0.473), "bamboo", Vector3.UP * 0.187)


func _jar(kit: Kit, base: Vector3, height: float) -> void:
	kit.drum(self, base + Vector3.UP * height * 0.19, height * 0.61, height * 0.379, "pottery")
	kit.bead(self, base + Vector3.UP * height * 0.429, Vector3(0.853, 0.777, 0.853) * height, "pottery")
	kit.drum(self, base + Vector3.UP * height * 0.802, height * 0.466, height * 0.227, "bronze")
	kit.drum(self, base + Vector3.UP * height * 0.922, height * 0.59, height * 0.16, "canopy_madder")
	kit.band(self, base + Vector3.UP * height * 0.884, height * 0.621, 0.029, "grain")
	kit.box(self, base + Vector3(0, 0.415, 0.422) * height, Vector3(0.234, 0.23, 0.02) * height,
		"vermillion", Vector3(0, 0, PI * 0.25))


func _tea(kit: Kit, at: Vector3) -> void:
	kit.drum(self, at + Vector3.UP * 0.036, 0.207, 0.071, "celadon")
	kit.bead(self, at + Vector3.UP * 0.151, Vector3(0.361, 0.276, 0.338), "celadon")
	kit.band(self, at + Vector3(-0.167, 0.165, 0), 0.196, 0.041, "celadon", Vector3(PI * 0.5, 0, 0))
	kit.strip(self, at + Vector3(0.126, 0.126, 0), at + Vector3(0.297, 0.255, 0), 0.063, "celadon", true)
	kit.drum(self, at + Vector3.UP * 0.279, 0.241, 0.04, "celadon")
	kit.bead(self, at + Vector3.UP * 0.315, Vector3.ONE * 0.065, "bronze")
	_wisp(at + Vector3(0.294, 0.245, 0), 0.48)


func _cauldron(kit: Kit, medicine: bool) -> void:
	var metal := "bronze" if medicine else "dark_ink"
	_kettle = Node3D.new()
	_kettle.position = Vector3.UP * 0.546
	_broth = Node3D.new()
	_kettle.add_child(_broth)
	add_child(_kettle)
	_oven = Node3D.new()
	add_child(_oven)
	for i in 9:
		var a := TAU * i / 9.0
		kit.rock(self, Vector3(sin(a) * 0.343, 0.098, cos(a) * 0.343),
			Vector3(0.265, 0.244, 0.239), "mountain_slate", Vector3.UP * a)
	for side: float in [-1, 1]:
		kit.strip(self, Vector3(side * 0.251, 0.0, 0.081), Vector3(side * 0.178, 0.495, 0), 0.074, metal)
		kit.band(_kettle, Vector3(0.384 * side, 0.143, 0), 0.199, 0.054, metal, Vector3(PI * 0.5, 0, 0))
	kit.strip(self, Vector3(0, 0, -0.224), Vector3(0, 0.49, -0.142), 0.076, metal)
	for i in 3:
		kit.box(self, Vector3.UP * (0.079 + 0.052 * i), Vector3(0.619, 0.064, 0.101), "wood_dark", Vector3.UP * (i + 0.5))
	Flame.light(_oven, Vector3(0, 0.071, 0.227), 0.48)
	kit.bead(_kettle, Vector3.UP * -0.02, Vector3(0.745, 0.451, 0.746), metal)
	kit.drum(_kettle, Vector3.UP * 0.117, 0.704, 0.153, metal)
	kit.band(_kettle, Vector3.UP * 0.208, 0.739, 0.039, "bronze")
	kit.drum(_broth, Vector3.UP * 0.209, 0.623, 0.024, "pottery" if medicine else "grain")
	for i in 7:
		var herb := Vector3(sin(i * 2.41) * 0.192, 0.776, cos(i * 2.41) * 0.193)
		kit.bead(_broth, herb - Vector3.UP * 0.546, Vector3(0.069, 0.018, 0.092), "bamboo" if i % 3 else "linen")
	if site == "t3_porridge":
		kit.strip(_kettle, Vector3(0.086, 0.266, 0.073), Vector3(-0.346, 0.381, -0.013), 0.043, "wood_warm", true)
		kit.bead(_kettle, Vector3(0.071, 0.248, 0.082), Vector3(0.177, 0.053, 0.158), "wood_warm")
		_spill = Node3D.new()
		add_child(_spill)
		for i in 9:
			var p := Vector3(0.26 + 0.201 * sin(i * 2.31), 0.011, 0.339 * cos(i * 2.31))
			kit.bead(_spill, p, Vector3(0.217, 0.026, 0.154), "grain" if i % 2 else "pottery")
	_wisp(Vector3.UP * 0.755, 1.05)


static func barrel(parent: Node3D, kit: Kit, base: Vector3, size: float) -> void:
	kit.drum(parent, base + Vector3.UP * 0.386 * size, size * 0.895, size * 0.772, "wood_warm")
	for h: float in [0.091, 0.524, 0.763]:
		kit.band(parent, base + Vector3.UP * h * size, size, 0.064 * size, "iron")
	kit.drum(parent, base + Vector3.UP * 0.76 * size, size * 0.785, 0.048, "celadon")
	kit.band(parent, base + Vector3.UP * 0.794 * size, size * 0.318, 0.016, "water_foam")
	kit.strip(parent, base + Vector3(-0.425, 0.815, -0.101) * size,
		base + Vector3(0.476, 0.817, 0.103) * size, size * 0.058, "bamboo", true)
	kit.bead(parent, base + Vector3(0.265, 0.831, 0.077) * size, Vector3(0.255, 0.123, 0.26) * size, "pottery")


func _wisp(at: Vector3, height: float) -> void:
	Steam.emit_at(_steam, at, Color("e9eee9b2"), height, 0.17)
