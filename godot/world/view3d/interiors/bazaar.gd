@tool
extends RefCounted
## 西市沿街搭棚。檐布、木架、货架和货物均由同一块摊位边界出发，不伸到玩家的脚点上。
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Inlay = preload("res://world/view3d/interiors/inlay.gd")
const Refreshments = preload("res://world/view3d/interiors/refreshments.gd")
const Stock = preload("res://world/view3d/pixel_materials.gd")
const Trade = preload("res://world/district.gd").Trade
const CANOPIES := ["canopy_madder", "canopy_pine", "store_canvas", "canopy_pine", "canopy_reeds", "canopy_reeds"]
const SIGNS := ["wine_banner", "rice_banner", "money_banner", "medicine_drape", "rice_banner", "catch_banner"]
const HORIZONTAL := Vector3(0.0, 0.0, PI * 0.5)


static func erect(root: Node3D, stock: Stock, feature: Dictionary) -> void:
	var kit := Kit.new(stock)
	var size := Vector2(feature.area.size)
	var w := size.x - 0.118
	var d := size.y - 0.116
	var kind := posmod(int(feature.variant), CANOPIES.size())
	var front := d * 0.429
	var rear := d * -0.431
	var post := (w - 0.173) * 0.5
	var canopy := 2.294 + (0.124 if kind in [Trade.CLOTH, Trade.FISH] else 0.0)
	for side: float in [-1.0, 1.0]:
		var x := post * side
		for z: float in [front, rear]:
			var high := canopy + (0.273 if z == rear else -0.065)
			kit.drum(root, Vector3(x, high * 0.5, z), 0.122, high, "wood_dark")
			kit.drum(root, Vector3(x, 0.097, z), 0.175, 0.193, "stone_coping")
			for height in [0.334, high - 0.221, high - 0.174]:
				kit.drum(root, Vector3(x, height, z), 0.149, 0.042, "grain")
		kit.strip(root, Vector3(x, canopy, front), Vector3(x, canopy + 0.31, rear), 0.135, "wood_warm")
		kit.strip(root, Vector3(x, 1.626, rear), Vector3(x, canopy + 0.17, 0.3), 0.082, "bamboo", true)
	kit.box(root, Vector3(0, canopy - 0.047, front), Vector3(w + 0.114, 0.127, 0.104), "wood_warm")
	kit.box(root, Vector3(0, canopy + 0.279, rear), Vector3(w + 0.11, 0.108, 0.086), "wood_warm")
	_awn(root, stock, Vector2(w + 0.17, d + 0.12), canopy, CANOPIES[kind])
	var flag := Vector3(-post + 0.331, canopy - 0.523, front + 0.069)
	Inlay.hang(root, stock, flag, Vector2(0.535, 0.692), SIGNS[kind])
	kit.drum(root, flag + Vector3.DOWN * 0.347, 0.036, 0.606, "bamboo", HORIZONTAL)
	var counter := 0.763
	var reach := w - 0.401
	kit.box(root, Vector3(0, counter * 0.5, 0.148), Vector3(reach, counter, d * 0.659), "wood_dark")
	kit.box(root, Vector3(0, counter + 0.016, 0.161), Vector3(reach + 0.141, 0.088, d * 0.715), "wood_warm")
	kit.box(root, Vector3(0, 0.343, front - 0.039), Vector3(reach, 0.531, 0.086), "weave")
	for i in 4:
		var x := (i / 3.0 - 0.5) * (reach - 0.092)
		kit.box(root, Vector3(x, 0.354, front + 0.027), Vector3(0.105, 0.664, 0.081), "wood_warm")
	var count := maxi(3, floori(reach / 0.697))
	for i in count:
		var x := reach * ((i + 0.5) / count - 0.5)
		var at := Vector3(x, counter + 0.064, d * (0.264 + 0.033 * cos(i * 1.823)))
		if feature.site == "t4_court_tea" and i == (count >> 1):
			Refreshments.barrel(root, kit, at, 0.639)
			kit.drum(root, at + Vector3(0.312, 0.076, 0.241), 0.174, 0.149, "bronze")
			kit.band(root, at + Vector3(0.312, 0.156, 0.241), 0.193, 0.017, "gold_trim")
		else:
			_arrange(root, kit, at, kind, i)
	# 架下是货筐，后排货物被垫高以免和前排叠成一片。
	kit.box(root, Vector3(0, 1.054, -0.269), Vector3(reach, 0.473, 0.441), "carved_red")
	for i in count + 1:
		var x := reach * ((i + 0.5) / (count + 1) - 0.5)
		var at := Vector3(x, 1.296, -0.269)
		if kind == Trade.CLOTH:
			_bolt(root, kit, at, i, 0.471)
		elif kind == Trade.WINE or i % 2:
			_vessel(root, kit, at, 0.774 + sin(i) * 0.06, i + 1)
		else:
			kit.box(root, at + Vector3.UP * 0.123, Vector3(0.414, 0.25, 0.372), "weave")
			kit.box(root, at + Vector3.UP * 0.267, Vector3(0.441, 0.062, 0.403), "straw")
	kit.flush()


static func _awn(root: Node3D, stock: Stock, size: Vector2, top: float, cloth: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := [0.0, 0.32, 0.69, 0.896, 1.0]
	var strips := ceili(size.x * 6.0)
	for i in strips:
		var a := float(i) / strips
		var b := float(i + 1) / strips
		for j in STEPS.size() - 1:
			var z: float = STEPS[j]
			var next: float = STEPS[j + 1]
			for uv: Vector2 in [Vector2(a, z), Vector2(b, z), Vector2(b, next),
					Vector2(a, z), Vector2(b, next), Vector2(a, next)]:
				var run := minf(1.0, uv.y / 0.896)
				var hem := 1.0 if uv.y > 0.96 else 0.0
				var sag := sin(uv.x * PI) * 0.078 + sin(run * PI) * 0.101
				var fold := sin(uv.x * TAU * 6.0) * 0.027
				var y := top + (1.0 - run) * 0.31 - sag + fold - hem * (0.21 + fold * 1.8)
				st.set_uv(uv)
				st.add_vertex(Vector3((uv.x - 0.5) * size.x, y, (run - 0.5) * size.y))
	st.generate_normals()
	st.index()
	var shade := MeshInstance3D.new()
	shade.mesh = st.commit()
	var canvas := StandardMaterial3D.new()
	canvas.albedo_texture = stock.texture(cloth)
	canvas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	canvas.roughness = 0.921
	shade.material_override = canvas
	root.add_child(shade)


static func _arrange(root: Node3D, kit: Kit, at: Vector3, kind: int, index: int) -> void:
	match kind:
		Trade.WINE:
			_vessel(root, kit, at, 0.844 + index % 3 * 0.067, index)
		Trade.CLOTH:
			_bolt(root, kit, at, index + 2, 0.61)
		Trade.PRODUCE, Trade.PULSE, Trade.MEDICINE, Trade.FISH:
			var tray := at + Vector3.UP * 0.078
			kit.drum(root, tray, 0.556, 0.149, "weave")
			kit.band(root, tray + Vector3.UP * 0.092, 0.591, 0.053, "wood_warm")
			if kind == Trade.PULSE:
				kit.drum(root, tray + Vector3.UP * 0.088, 0.482, 0.036, "grain" if index % 2 else "chestnuts")
				return
			if kind == Trade.FISH:
				for i in 3:
					var p := tray + Vector3(0, 0.117 + 0.008 * i, (i - 1) * 0.112)
					kit.bead(root, p, Vector3(0.36, 0.077, 0.123), "celadon" if i % 2 else "iron")
					kit.bead(root, p + Vector3(0.122, 0.023, 0.035), Vector3.ONE * 0.036, "dark_ink")
					kit.box(root, p + Vector3.LEFT * 0.17, Vector3(0.082, 0.026, 0.115), "iron", Vector3.UP * 0.255)
				return
			for i in 14:
				var a := i * 2.387
				var radius := sqrt(float(i) / 14.0) * 0.213
				var p := tray + Vector3(sin(a) * radius, 0.204 - radius * 0.466, cos(a) * radius)
				if kind == Trade.MEDICINE:
					var colour: String = ["bamboo", "leaf", "grain", "petal_pale"][index % 4]
					kit.bead(root, p, Vector3(0.071, 0.107, 0.143), colour)
				else:
					var colour: String = ["vermillion", "grain", "bamboo", "pottery"][index % 4]
					kit.bead(root, p, Vector3(0.124, 0.114, 0.124), colour)


static func _bolt(root: Node3D, kit: Kit, at: Vector3, index: int, width: float) -> void:
	for i in 3:
		var silk: String = ["navy_silk", "carved_red", "blue_brocade", "canopy_pine", "parchment"][(index + i) % 5]
		var point := at + Vector3(0, 0.057 + i * 0.119, 0)
		kit.box(root, point, Vector3(width - 0.058 - i * 0.013, 0.114, 0.474), silk)
		kit.box(root, point, Vector3(0.055, 0.119, 0.491), "grain")


static func _vessel(root: Node3D, kit: Kit, at: Vector3, tall: float, index: int) -> void:
	var glaze := "pottery" if index % 3 else "celadon"
	kit.drum(root, at + Vector3.UP * 0.109 * tall, 0.287 * tall, 0.215 * tall, glaze)
	kit.bead(root, at + Vector3.UP * 0.288 * tall, Vector3(0.442, 0.461, 0.442) * tall, glaze)
	kit.drum(root, at + Vector3.UP * 0.502 * tall, 0.216 * tall, 0.135 * tall, glaze)
	kit.drum(root, at + Vector3.UP * 0.578 * tall, 0.271 * tall, 0.086 * tall, "canopy_madder")
	kit.band(root, at + Vector3.UP * 0.552 * tall, 0.279 * tall, 0.039, "grain")
