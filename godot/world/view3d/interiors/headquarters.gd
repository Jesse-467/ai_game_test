@tool
extends RefCounted
## 军帐与关署的军案和悬钲。所有细件都在蓝图分配的桌身、支架内组装。
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Inlay = preload("res://world/view3d/interiors/inlay.gd")
const FACE := Vector3(PI * 0.5, 0, 0)


static func table(root: Node3D, kit: Kit, span: Vector3, variant: int) -> void:
	var w := span.x - 0.08
	var d := span.z - 0.08
	var top := 0.84
	for side: float in [-1.0, 1.0]:
		var x := (w * 0.5 - 0.22) * side
		for edge: float in [-1.0, 1.0]:
			var foot := Vector3(x, 0, (d * 0.5 - 0.19) * edge)
			kit.box(root, foot + Vector3.UP * 0.36, Vector3(0.15, 0.72, 0.15), "wood_dark")
			kit.box(root, foot + Vector3.UP * 0.048, Vector3(0.2, 0.096, 0.2), "bronze")
			kit.box(root, foot + Vector3.UP * 0.562, Vector3(0.177, 0.051, 0.177), "gold_trim")
		kit.box(root, Vector3(x, 0.18, 0), Vector3(0.105, 0.1, d - 0.36), "carved_red")
		kit.box(root, Vector3(0, 0.66, (d * 0.5 - 0.19) * side), Vector3(w - 0.49, 0.18, 0.07), "carved_red")
	kit.box(root, Vector3.UP * (top - 0.063), Vector3(w, 0.126, d), "wood_dark")
	kit.box(root, Vector3.UP * (top - 0.038), Vector3(w + 0.01, 0.021, d + 0.01), "bronze")
	var width := minf(w * 0.764, (d - 0.14) * 1.57)
	var depth := d - 0.22
	kit.film(root, Vector3.UP * (top + 0.008), Vector2(width, depth), "command_map")
	for side: float in [-1.0, 1.0]:
		var scroll := Vector3(side * width * 0.5, top + 0.053, 0)
		kit.drum(root, scroll, 0.102, depth, "parchment", FACE)
		for edge: float in [-1.0, 1.0]:
			kit.drum(root, scroll + Vector3.BACK * edge * (depth * 0.5 + 0.028), 0.086, 0.056, "bronze", FACE)
	var plans := Vector3(w * -0.44, top + 0.035, d * 0.11)
	for i in 3:
		kit.drum(root, plans + Vector3(0, i * 0.06, i * -0.17), 0.113, 0.54, "bamboo_book", FACE)
		kit.drum(root, plans + Vector3(0, i * 0.06, i * -0.17), 0.125, 0.062, "vermillion", FACE)
	var talisman := Vector3(w * 0.433, top + 0.056, -d * 0.1)
	kit.box(root, talisman, Vector3(0.34, 0.112, 0.42), "carved_red")
	kit.film(root, talisman + Vector3.UP * 0.059, Vector2(0.31, 0.36), "bronze_tiger")
	# 旗签压在原画的四处营盘上，不随战斗胜负透露玩家的推演结果。
	const CAMPS := [Vector2(0.307, 0.274), Vector2(0.799, 0.492), Vector2(0.72, 0.772), Vector2(0.362, 0.756)]
	for i in CAMPS.size():
		var site: Vector2 = (CAMPS[i] - Vector2.ONE * 0.5) * Vector2(width, depth)
		var peg := Vector3(site.x, top + 0.012, site.y)
		var raised := 0.38 if (i + variant) % 2 else 0.49
		kit.drum(root, peg + Vector3.UP * 0.028, 0.126, 0.056, "bronze")
		kit.drum(root, peg + Vector3.UP * raised * 0.5, 0.027, raised, "wood_dark")
		kit.bead(root, peg + Vector3.UP * raised, Vector3.ONE * 0.05, "gold_trim")
		Inlay.hang(root, kit.materials, peg + Vector3(0.103, raised - 0.111, 0),
			Vector2(0.197, 0.163), "bronze_tiger" if i % 2 else "sun_flag", Vector3(0, 0.14 * i, -0.06))


static func gong(root: Node3D, kit: Kit, span: Vector3) -> void:
	var width := minf(span.x - 0.05, 2.42)
	var radius := minf(0.687, width * 0.333)
	var center := Vector3.UP * (1.963 - radius * 0.72)
	for side: float in [-1.0, 1.0]:
		var x := side * (width * 0.5 - 0.14)
		kit.box(root, Vector3(x, 0.084, 0), Vector3(0.22, 0.168, 0.74), "wood_dark")
		kit.drum(root, Vector3(x, 1.256, 0), 0.144, 2.42, "carved_red")
		for y: float in [0.196, 0.39, 2.25, 2.47]:
			kit.drum(root, Vector3(x, y, 0), 0.174, 0.059, "bronze")
		for end: float in [-1, 1]:
			kit.strip(root, Vector3(x, 0.139, 0.282 * end), Vector3(x, 0.53, 0), 0.064, "wood_warm")
		var tied := Vector3(side * radius * 0.46, 2.34, 0)
		var hook := center + Vector3(side * 0.57, 0.797, 0) * radius
		kit.strip(root, tied, hook, 0.035, "straw", true)
		kit.band(root, hook + Vector3.BACK * 0.01, 0.148, 0.02, "bronze", FACE)
	kit.box(root, Vector3.UP * 2.36, Vector3(width, 0.17, 0.16), "cloud_lintel")
	kit.box(root, Vector3.UP * 2.484, Vector3(width + 0.08, 0.089, 0.22), "wood_dark")
	kit.drum(root, center - Vector3.BACK * 0.035, radius * 2.0, 0.117, "bronze", FACE)
	Inlay.boss(root, kit.materials, center + Vector3.BACK * 0.024, radius)
	var striker := Vector3(width * 0.407, 1.36, 0.256)
	kit.strip(root, striker + Vector3(0.15, -0.69, 0), striker, 0.056, "wood_warm", true)
	kit.bead(root, striker, Vector3(0.171, 0.192, 0.172), "vermillion")
	kit.band(root, striker, 0.187, 0.035, "straw")
	kit.strip(root, striker, Vector3(width * 0.41, 1.577, 0), 0.027, "straw", true)
