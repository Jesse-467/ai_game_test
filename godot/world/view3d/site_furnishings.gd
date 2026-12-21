@tool
extends Node3D
## 地标按施工占地生成独立三维组件。格区、接地高度由 Architecture3D 提供。
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Cage = preload("res://world/view3d/interiors/cage.gd")
const Bamboo = preload("res://world/view3d/interiors/bamboo.gd")
const Bazaar = preload("res://world/view3d/interiors/bazaar.gd")
const ScriptFace = preload("res://world/view3d/interiors/inscription.gd")
const Bulletin = preload("res://core/county_bulletin.gd")
const Study = preload("res://world/view3d/interiors/study.gd")
const Headquarters = preload("res://world/view3d/interiors/headquarters.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")

var _materials: Materials
var _span: Vector3


func furnish(feature: Dictionary, materials: Materials) -> void:
	_materials = materials
	var area: Rect2i = feature.area
	_span = Vector3(area.size.x, 1, area.size.y)
	match feature.kind:
		"broken_sword": _relic()
		"war_table", "gong":
			var kit := Kit.new(materials)
			if feature.kind == "war_table":
				Headquarters.table(self, kit, _span, feature.variant)
			else:
				Headquarters.gong(self, kit, _span)
			kit.flush()
		"target": _target()
		"notice": _notice(feature)
		"screen", "herbs", "scroll_shelf", "study_desk": Study.furnish(self, Kit.new(materials), feature)
		"bamboo": Bamboo.grow_at(self, materials, feature.variant)
		"well": _well()
		"stall": Bazaar.erect(self, materials, feature)
		"altar": _altar()
		"rubble": _rubble(feature.variant)
		"cage", "prison_cart": Cage.install(self, materials, feature.area, feature.kind == "prison_cart")
		"barricade": _barricade()
		"watch_fire": _fire_basket()
		"tomb": _memorial()
		"mechanism": _mechanism(feature.variant)
		"blossom": _blossom(feature.variant)


func _relic() -> void:
	_box(Vector3(0.8, 0.22, 0.80), Vector3.UP * 0.11, "stone_wall")
	_box(Vector3(0.54, 0.33, 0.49), Vector3.UP * 0.365, "stone")
	var hilt := Node3D.new()
	hilt.position = Vector3.UP * 0.48
	add_child(hilt)
	hilt.rotation.z = -0.18
	_box(Vector3(0.16, 0.86, 0.064), Vector3.UP * 0.39, "celadon", hilt)
	_box(Vector3(0.46, 0.098, 0.12), Vector3.UP * 0.835, "gold_trim", hilt)
	_box(Vector3(0.087, 0.36, 0.081), Vector3.UP * 1.04, "carved", hilt)
	_box(Vector3(0.15, 0.09, 0.145), Vector3.UP * 1.25, "bronze", hilt)


func _target() -> void:
	_box(Vector3(0.9, 0.14, 0.62), Vector3.UP * 0.07, "wood_warm")
	_box(Vector3(0.16, 1.45, 0.16), Vector3.UP * 0.73, "wood_dark")
	for i in 4:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.45 - 0.113 * i
		disc.bottom_radius = disc.top_radius
		disc.radial_segments = 16
		disc.height = 0.06
		var ring := MeshInstance3D.new()
		ring.mesh = disc
		ring.rotation.x = PI * 0.5
		ring.position = Vector3(0, 1.28, 0.08 + 0.03 * i)
		ring.material_override = _materials.material("straw" if i % 2 == 0 else "banner_red")
		add_child(ring)


func _notice(feature: Dictionary) -> void:
	for x: float in [-0.44, 0.44]:
		_box(Vector3(0.09, 1.88, 0.09), Vector3(x * _span.x, 0.94, 0), "wood_dark")
	_box(Vector3(_span.x, 1.20, 0.11), Vector3(0, 1.15, 0), "carved")
	_box(Vector3(_span.x * 0.73, 0.9, 0.018), Vector3(0, 1.16, 0.065), "parchment")
	if feature.site == "zhuo_notice":
		var message := Bulletin.WINTER if feature.variant else Bulletin.SPRING
		var plain := message.replace("，", "").replace("。", "").replace("、", "")
		ScriptFace.carve(self, Bulletin.TITLE, Vector3(_span.x * 0.285, 1.17, 0.087), Vector2(0.18, 0.816), 4, Color("9c301b"))
		ScriptFace.carve(self, plain, Vector3(-0.01, 1.17, 0.087), Vector2(_span.x * 0.439, 0.804), 5, Color("432014"), true)
	elif feature.site == "t2_wanted":
		ScriptFace.carve(self, "海捕文书", Vector3(_span.x * 0.279, 1.17, 0.088), Vector2(0.153, 0.792), 4, Color("8b231b"))
		ScriptFace.carve(self, "陈留典韦逃入己吾山林悬赏千金", Vector3(-0.02, 1.17, 0.088), Vector2(0.921, 0.799), 5, Color("442210"), true)
	_box(Vector3(0.12, 0.14, 0.02), Vector3(_span.x * -0.26, 0.91, 0.08), "banner_red")
	_box(Vector3(_span.x + 0.23, 0.15, 0.42), Vector3(0, 1.87, 0), "wood_dark")


func _well() -> void:
	var radius := minf(_span.x, _span.z) * 0.38
	for j in 3:
		for i in 10:
			var turn := TAU * (i + 0.5 * (j % 2)) / 10.0
			var point := Vector3(sin(turn) * radius, 0.12 + j * 0.23, cos(turn) * radius)
			var stone := _box(Vector3(radius * 0.66, 0.225, 0.19), point, "stone_wall")
			stone.rotation.y = turn
	for sign_x: float in [-1.0, 1.0]:
		_box(Vector3(0.12, 2.1, 0.12), Vector3(sign_x * radius, 1.05, 0), "wood_dark")
	_box(Vector3(radius * 2.6, 0.11, 0.14), Vector3.UP * 1.97, "wood_warm")
	_box(Vector3(radius * 2.4, 0.18, 0.18), Vector3.UP * 1.43, "wood_dark")
	_box(Vector3(0.28, 0.26, 0.26), Vector3.UP * 1.43, "grain")
	_box(Vector3(0.028, 1.4, 0.028), Vector3(0, 0.74, 0.12), "grain")


func _altar() -> void:
	_box(Vector3(_span.x, 0.55, _span.z), Vector3.UP * 0.275, "stone_wall")
	_box(Vector3(_span.x, 0.15, _span.z), Vector3.UP * 0.625, "wood_dark")
	for sx: float in [-0.36, 0.36]:
		_box(Vector3(0.14, 0.42, 0.14), Vector3(_span.x * sx, 0.91, 0), "banner_red")
		_box(Vector3(0.065, 0.16, 0.065), Vector3(_span.x * sx, 1.20, 0), "fire_core")
	_box(Vector3(0.68, 0.4, 0.58), Vector3(0, 0.90, 0), "gold_trim")
	for i in 3:
		_box(Vector3(0.032, 0.73, 0.032), Vector3((i - 1) * 0.08, 1.46, 0), "wood_dark")


func _rubble(variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = variant + int(position.x * 67 + position.z * 41)
	var kit := Kit.new(_materials)
	var wild := variant < 0
	var skins := ["moss_rock", "stone_coping", "moss_rock"] if wild else ["stone_coping", "stone_wall", "mountain_slate"]
	for x in roundi(_span.x):
		for z in roundi(_span.z):
			var center := Vector3(x + 0.5 - _span.x * 0.5, 0, z + 0.5 - _span.z * 0.5)
			var height := rng.randf_range(0.396, 0.834)
			if wild:
				height *= 1.17
			var lean := Vector3(0.037, rng.randf_range(0.0, TAU), rng.randf_range(-0.096, 0.094))
			kit.rock(self, center + Vector3.UP * height * 0.271, Vector3(1.157, height * 1.426, 1.11),
				skins[rng.randi_range(0, 2)], lean)
			for i in range(3):
				var side := center + Vector3(cos(i * 2.04) * 0.342, 0.061, sin(i * 2.04) * 0.342)
				kit.rock(self, side, Vector3(0.351, 0.353, 0.364), skins[i], Vector3.UP * (i + z))
	if not wild:
		# 半截断梁从石间伸出，两端埋在碎石里。
		for side: float in [-1.0, 1.0]:
			var a := Vector3(side * (_span.x * 0.443), 0.084, side * _span.z * 0.1)
			var b := Vector3(-side * (_span.x * 0.079), 0.487, side * -0.123)
			kit.strip(self, a, b, 0.156, "wood_dark")
	kit.flush()


func _barricade() -> void:
	_box(Vector3(_span.x, 0.18, 0.18), Vector3.UP * 0.56, "wood_warm")
	for i in ceili(_span.x):
		for side: float in [-1, 1]:
			var post := _box(Vector3(0.15, 1.50, 0.15), Vector3(i + 0.5 - _span.x * 0.5, 0.61, 0), "wood_dark")
			post.rotation.x = side * 0.62


func _fire_basket() -> void:
	_box(Vector3(0.82, 0.52, 0.82), Vector3.UP * 0.26, "stone_wall")
	for i in 5:
		var ray := float(i) * TAU * 0.2
		var pos := Vector3(sin(ray) * 0.16, 0.72, cos(ray) * 0.16)
		_box(Vector3(0.18, 0.68, 0.18), pos, "fire_core").rotation.z = ray * 0.08


func _memorial() -> void:
	_box(Vector3(_span.x, 0.4, _span.z), Vector3.UP * 0.2, "stone")
	_box(Vector3(0.88, 1.55, 0.31), Vector3.UP * 1.10, "stone_wall")
	_box(Vector3(0.84, 0.16, 0.43), Vector3.UP * 1.92, "stone")


func _mechanism(variant: int) -> void:
	_box(_span * Vector3(0.97, 0.6, 0.97), Vector3.UP * 0.3, "stone_wall")
	for i in 4:
		var arm := _box(Vector3(0.16, 0.12, minf(_span.x, _span.z) * 0.82),
			Vector3.UP * (0.66 + 0.013 * i), "gold_trim" if i == variant % 4 else "wood_dark")
		arm.rotation.y = i * PI * 0.25


func _blossom(variant: int) -> void:
	_box(Vector3(0.25, 2.3, 0.25), Vector3.UP * 1.15, "wood_dark")
	for i in 7:
		var p := Vector3(sin(i * 2.4), 2.5 + cos(i * 0.8) * 0.4, cos(i * 2.4))
		_box(Vector3(1.28, 0.92, 1.32), p, "petal" if (i + variant) % 2 else "petal_pale").rotation.y = i


func _box(extent: Vector3, at: Vector3, key: String, parent: Node3D = null) -> MeshInstance3D:
	var block := BoxMesh.new()
	block.size = extent
	var model := MeshInstance3D.new()
	model.mesh = block
	model.position = at
	model.material_override = _materials.material(key)
	var owner_node := parent if parent else self
	owner_node.add_child(model)
	return model
