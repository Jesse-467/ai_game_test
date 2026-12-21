@tool
extends RefCounted
## 函谷溪边的青竹。原画 township 左上竹景以淡节、墨绿秆和成撮的窄叶勾出空隙。
## 一格一丛。占地由地区蓝图决定，造型不读取人物或剧情进度。
const Materials = preload("res://world/view3d/pixel_materials.gd")
const LIBRARY := &"_hangu_bamboo"
const VARIETIES := 13


static func grow_at(root: Node3D, stock: Materials, variant: int) -> void:
	# 变体来自地区蓝图。就地转动少许，免得相邻的斜行完全重复。
	if not stock.has_meta(LIBRARY):
		stock.set_meta(LIBRARY, Grove.new(stock))
	var grove: Grove = stock.get_meta(LIBRARY)
	var key := posmod(variant, VARIETIES)
	if not grove.plants.has(key):
		grove.plants[key] = Clump.new().form(key)
	var plant := MeshInstance3D.new()
	plant.name = "Bamboo"
	plant.mesh = grove.plants[key]
	plant.material_override = grove.finish
	plant.rotation.y = sin(root.position.x * 3.16 + root.position.z * 1.49) * 0.19
	root.add_child(plant)


## 材质库保存本舞台的网格，网格与材质都不持有场景或材质库。
## 每丛单独挂标准材质，遮挡检测可按该丛的实际包围盒淡出。
class Grove:
	var plants: Dictionary[int, ArrayMesh] = {}
	var finish: StandardMaterial3D

	func _init(stock: Materials) -> void:
		# 青瓷的稀疏明暗颗粒叠在顶点色上。复制后开启双面叶片，不改动器皿原材质。
		finish = stock.material("celadon").duplicate() as StandardMaterial3D
		finish.vertex_color_use_as_albedo = true
		finish.vertex_color_is_srgb = true
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		finish.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		finish.specular_mode = BaseMaterial3D.SPECULAR_DISABLED


class Clump:
	const STEMS := [Color("8fa357"), Color("649369"), Color("b0c563")]
	const LEAVES := [Color("528457"), Color("80a959"), Color("b1c861"), Color("d0e375")]
	const KNOT := Color("d4d787")
	const INK := Color("355c43")
	const TWIG := Color("8ba356")
	const SHEATH := Color("b69961")
	const SIDES := 7
	# 沿溪路肩的草格比相邻驿道低至多两厘米。根端略埋入坡面，防止坡下的细秆悬空。
	const ROOT_DEPTH := 0.025

	var _rng := RandomNumberGenerator.new()
	var _surface := SurfaceTool.new()

	func form(key: int) -> ArrayMesh:
		_rng.seed = hash(["hangu_bamboo", key])
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		# 正北视角下三脚排成浅三角，长短秆轮流靠前。根心半径至多 0.32 米。
		for i in 3:
			var slot := (key + i) % 3 - 1
			var spread := slot * 0.285 + _rng.randf_range(-0.015, 0.015)
			var foot := Vector3(spread, 0.0, -0.13 if slot == 0 else 0.085)
			var height := 4.08 - 0.48 * i + _rng.randf_range(-0.22, 0.22)
			var radius := 0.056 - 0.009 * i
			_culm(foot, foot.normalized(), height, radius, STEMS[i])
		_surface.index()
		return _surface.commit()

	static func _direction(angle: float) -> Vector3:
		return Vector3(cos(angle), 0, sin(angle))

	## 竹秆从脚底略向外舒展，越往上越细。节环下有暗线，上沿稍透青白。
	func _culm(base: Vector3, out: Vector3, height: float, radius: float, colour: Color) -> void:
		var crest := base + Vector3.UP * height + out * _rng.randf_range(0.06, 0.21)
		var axis := base.direction_to(crest)
		var intervals := roundi(height / 0.40)
		var shoot := _rng.randf_range(0.0, TAU)
		_tube(base - axis * ROOT_DEPTH, crest, radius, radius * 0.42, colour, SIDES)
		_sheaths(base, out, radius)
		for i in range(1, intervals):
			var t := float(i) / intervals
			# 节间中部稍长，两端短促。疏枝只在高处从节上抽出。
			t -= sin(t * TAU) * 0.031
			var joint := base.lerp(crest, t)
			var width := radius * lerpf(1.0, 0.42, t)
			_joint(joint, axis, width)
			if joint.y < 1.90:
				continue
			shoot += PI + _rng.randf_range(-0.46, 0.46)
			_bough(joint, _direction(shoot), t)
		# 顶梢继续收细，嫩叶顺梢向上，和侧枝下垂的老叶分开。
		var direction := Vector3(-1 if out.x < 0 else 1, 0, -0.24).normalized()
		var tip := crest + axis * 0.125 + direction * 0.065
		_tube(crest - axis * 0.016, tip, radius * 0.44, 0.005, TWIG)
		_spray(tip, direction, 0.81, true)

	## 竹脚残留几缕箨片，沿秆包拢并向上收尖。根心到箨尖的水平间距不足 0.11 米。
	func _sheaths(base: Vector3, out: Vector3, radius: float) -> void:
		for i in 3:
			var face := out.rotated(Vector3.UP, TAU * i / 3.0)
			var half := face.cross(Vector3.UP) * radius * 0.88
			var low := base + face * (radius * 0.84) - Vector3.UP * ROOT_DEPTH
			var fold := base + face * (radius * 1.28) + Vector3.UP * 0.073
			var point := base + face * (radius + 0.047) + Vector3.UP * _rng.randf_range(0.14, 0.25)
			_facet(low - half, low + half, fold, SHEATH.darkened(0.33))
			_facet(low - half, fold, point, SHEATH.darkened(0.27))
			_facet(fold, low + half, point, SHEATH)

	func _joint(center: Vector3, axis: Vector3, radius: float) -> void:
		var rim := radius * 1.27
		_tube(center - axis * 0.024, center, radius, rim, INK, SIDES)
		_tube(center, center + axis * 0.021, rim, radius, KNOT, SIDES)

	## 侧枝由节上生出两折，末端分叉。不同高度的叶撮互相错开，留出溪边的通透感。
	func _bough(root: Vector3, direction: Vector3, t: float) -> void:
		var length := lerpf(0.46, 0.27, t) * _rng.randf_range(0.88, 1.14)
		var turn := direction.rotated(Vector3.UP, _rng.randf_range(-0.34, 0.34))
		var elbow := root + direction * length * 0.54 + Vector3.UP * _rng.randf_range(0.10, 0.21)
		var end := elbow + turn * length * 0.46 + Vector3.UP * _rng.randf_range(-0.03, 0.08)
		_tube(root, elbow, 0.015, 0.011, INK)
		_tube(elbow, end, 0.011, 0.006, TWIG)
		_spray(end, turn, _rng.randf_range(0.85, 1.10), false)
		if _rng.randf() < 0.64:
			var side := turn.rotated(Vector3.UP, 1.18 if _rng.randf() < 0.5 else -1.18)
			var fork := elbow + side * 0.165 + Vector3.UP * 0.056
			_tube(elbow, fork, 0.009, 0.005, TWIG)
			_spray(fork, side, 0.66, false)

	func _spray(base: Vector3, direction: Vector3, scale: float, young: bool) -> void:
		var count := 3 if scale < 0.8 else _rng.randi_range(4, 5)
		var spread := _rng.randf_range(1.65, 2.24)
		var leaf := _rng.randi_range(1, 2) if young else _rng.randi_range(0, 2)
		# 叶片沿细梢交错生出，越接近梢头越顺着枝向。少数向上的叶背透出青白。
		var twig := direction * (0.11 * scale) + Vector3.UP * (0.051 if young else -0.016)
		_tube(base, base + twig, 0.008, 0.004, TWIG)
		for i in count:
			var t := float(i) / (count - 1)
			var turn := spread * (1.0 - t) * (-0.5 if i % 2 == 0 else 0.5)
			var along := direction.rotated(Vector3.UP, turn + _rng.randf_range(-0.10, 0.10))
			var reach := _rng.randf_range(0.26, 0.415) * scale
			var dip := _rng.randf_range(0.08, 0.28) * scale
			if young:
				dip -= 0.19
			elif i == 0:
				dip *= 0.21
			var bright := 1 if _rng.randf() < 0.25 else 0
			var colour: Color = KNOT.lightened(0.16) if i == 0 and bright == 1 else LEAVES[leaf + bright]
			_blade(base + twig * t, along, reach, dip, colour)

	## 两片狭长切面沿主脉折起。叶宽约在三分之一处最大，尖端弯垂。
	func _blade(base: Vector3, along: Vector3, reach: float, dip: float, colour: Color) -> void:
		var across := along.cross(Vector3.UP)
		var width := reach * _rng.randf_range(0.080, 0.131)
		var curve := _rng.randf_range(-0.21, 0.21) * reach
		var bend := base + along * reach * 0.36 + Vector3.UP * (reach * 0.15 - dip * 0.18)
		var ridge := bend + Vector3.UP * width * 0.52
		var skew := Vector3.UP * _rng.randf_range(-0.46, 0.46)
		var left := bend - (across + skew) * width
		var right := bend + (across + skew) * width
		var tip := base + along * reach + across * curve - Vector3.UP * dip
		var shade := colour.darkened(0.21)
		_facet(base, left, ridge, shade)
		_facet(left, tip, ridge, shade)
		_facet(base, ridge, right, colour)
		_facet(ridge, tip, right, colour.lightened(0.065))

	## 按枝轴挤出渐细的多棱秆。首尾是节的实际接点，所有表面合在同一个网格中。
	func _tube(start: Vector3, end: Vector3, bottom: float, top: float, colour: Color,
			sides: int = 4) -> void:
		var axis := start.direction_to(end)
		var reference := Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT
		var radial := axis.cross(reference).normalized()
		var across := axis.cross(radial)
		var edge := radial
		for i in range(1, sides + 1):
			var angle := TAU * i / sides
			var next := radial * cos(angle) + across * sin(angle)
			var a := start + edge * bottom
			var b := end + edge * top
			var c := end + next * top
			var d := start + next * bottom
			_facet(a, b, c, colour)
			_facet(a, c, d, colour)
			edge = next

	func _facet(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
		# Godot 的正面采用顺时针顶点。每面独立法线，保留竹秆的纵向明暗与叶脊。
		_surface.set_normal((c - a).cross(b - a).normalized())
		_surface.set_color(colour)
		_point(a)
		_point(b)
		_point(c)

	func _point(at: Vector3) -> void:
		_surface.set_uv(Vector2(at.x + at.z * 0.67, at.y * 0.54 + at.z * 0.32))
		_surface.add_vertex(at)
