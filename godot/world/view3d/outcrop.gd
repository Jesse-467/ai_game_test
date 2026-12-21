@tool
extends RefCounted
## 分段岩壁。每段仅在自身遮住镜头时淡出，石脚与同一格区的阻挡边沿重合。
const District = preload("res://world/district.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Space = preload("res://world/view3d/space3d.gd")


static func build(parent: Node3D, land: District, stock: Materials) -> void:
	if land.cliffs.is_empty():
		return
	var kit := Workshop.new(stock)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(land.id + "_outcrops")
	for area in land.cliffs:
		var horizontal := area.size.x >= area.size.y
		var length := maxi(area.size.x, area.size.y)
		var thickness := mini(area.size.x, area.size.y)
		for i in range(0, length, 5):
			var span := mini(length - i, 5)
			var ledge := Node3D.new()
			ledge.set_meta(&"curtain", true)
			parent.add_child(ledge)
			var position := Space.rect_center(area)
			var offset := (i - length * 0.5 + span * 0.5)
			if horizontal:
				position.x += offset
			else:
				position.z += offset
				ledge.rotation.y = -PI * 0.5
			ledge.position = position
			_ridge(ledge, kit, rng, span, thickness)
	kit.flush()


static func _ridge(ledge: Node3D, kit: Workshop, rng: RandomNumberGenerator, width: float, depth: float) -> void:
	# 岩基封住阻挡，露头沿岩层倾向错开。风化面和砾石留在本段，不横跨可走石棱。
	var heel := rng.randf_range(1.54, 2.34)
	kit.box(ledge, Vector3.UP * (heel * 0.5 - 0.07), Vector3(width, heel, depth * 0.75), "moss_rock")
	var count := maxi(1, ceili(width * rng.randf_range(0.48, 0.85)))
	var span := width / count
	for i in count:
		var x := span * (i + 0.5) - width * 0.5
		var peak := rng.randf_range(2.76, 4.16)
		var leaning := rng.randf_range(-0.12, 0.12)
		var turn := rng.randf_range(-0.31, 0.31)
		var offset := Vector3(x, peak * 0.41, depth * rng.randf_range(-0.09, 0.11))
		var extent := Vector3(span * rng.randf_range(1.27, 1.47), peak * 1.37, depth * 1.073)
		kit.rock(ledge, offset, extent, "moss_rock" if i % 3 else "stone_coping", Vector3(leaning, turn, leaning))
		var mantle := Vector3(x, peak * rng.randf_range(0.61, 0.77), depth * rng.randf_range(0.12, 0.28))
		var slab := Vector3(span * 1.37, rng.randf_range(0.65, 1.44), depth * 0.7)
		kit.rock(ledge, mantle, slab, "moss_rock", Vector3(0.07, -turn, 0.07))
		for j in rng.randi_range(2, 4):
			var root := Vector3(x + rng.randf_range(-0.34, 0.34) * span, rng.randf_range(0.16, 0.44),
				depth * rng.randf_range(0.22, 0.41))
			var rock := Vector3(span * rng.randf_range(0.47, 1.16), rng.randf_range(0.86, 2.08),
				depth * rng.randf_range(0.44, 0.68))
			var facing := Vector3(leaning, rng.randf_range(-1.3, 1.3), turn * 0.34)
			kit.rock(ledge, root, rock, "stone_coping" if j % 3 == 2 else "moss_rock", facing)
		if rng.randf() < 0.68:
			_trailing(kit, ledge, rng, mantle + Vector3(0, 0.159, depth * 0.29), span)


static func _trailing(kit: Workshop, root: Node3D, rng: RandomNumberGenerator, lip: Vector3, span: float) -> void:
	var width := span * rng.randf_range(0.36, 0.85)
	kit.rock(root, lip + Vector3.FORWARD * 0.174, Vector3(width * 1.49, 0.449, 0.623), "moss_rock")
	for i in rng.randi_range(3, 6):
		var p := lip + Vector3(width * rng.randf_range(-0.53, 0.53), 0, rng.randf_range(-0.012, 0.043))
		for j in rng.randi_range(2, 5):
			var tip := p + Vector3(rng.randf_range(-0.066, 0.042), -rng.randf_range(0.16, 0.268), 0.018)
			kit.strip(root, p, tip, 0.022, "bamboo")
			kit.bead(root, p, Vector3(0.131, 0.143, 0.091), "bamboo" if j % 2 else "leaf")
			p = tip
