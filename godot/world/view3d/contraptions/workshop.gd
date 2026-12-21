@tool
extends RefCounted
## 地图机关的装饰件统一从这里取材。一个活动节点下同材质、同形状的细件只提交一批。
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Fracture = preload("res://world/view3d/contraptions/stone_mesh.gd")

const TINTS := {
	"iron": Color("52616b"), "cinder": Color("403432"), "dark_ink": Color("313431"),
	"patina": Color("62af9d"), "vermillion": Color("c06150"), "linen": Color("fff0cd"),
	"smoke": Color("b5b0a873"), "haze": Color("a9c98272"), "medicine": Color("689948b2"),
	"ember": Color("eb5421"), "gleam": Color("ffe391"), "foam": Color("d2e6a5c9"),
	"saffron": Color("ffbd42"),
}

var materials: Materials
var _colors := {}
var _batches := {}
var _cube := BoxMesh.new()
var _round := CylinderMesh.new()
var _rim := TorusMesh.new()
var _ball := SphereMesh.new()
var _film := PlaneMesh.new()
var _rock: ArrayMesh


func _init(source: Materials) -> void:
	materials = source
	_round.top_radius = 0.5
	_round.bottom_radius = 0.5
	_round.height = 1.0
	_round.radial_segments = 12
	_round.rings = 1
	_rim.inner_radius = 0.395
	_rim.outer_radius = 0.5
	_rim.rings = 16
	_rim.ring_segments = 6
	_ball.radius = 0.5
	_ball.height = 1.0
	_ball.radial_segments = 10
	_ball.rings = 4
	_film.size = Vector2.ONE


func box(node: Node3D, at: Vector3, dimensions: Vector3, skin: String,
		angles := Vector3.ZERO) -> void:
	_piece(node, _cube, skin, at, dimensions, Basis.from_euler(angles))


func drum(node: Node3D, at: Vector3, width: float, height: float, skin: String,
		angles := Vector3.ZERO) -> void:
	_piece(node, _round, skin, at, Vector3(width, height, width), Basis.from_euler(angles))


func band(node: Node3D, at: Vector3, width: float, thickness: float, skin: String,
		angles := Vector3.ZERO) -> void:
	_piece(node, _rim, skin, at, Vector3(width, thickness / 0.105, width), Basis.from_euler(angles))


func bead(node: Node3D, at: Vector3, extent: Vector3, skin: String) -> void:
	_piece(node, _ball, skin, at, extent, Basis.IDENTITY)


func rock(node: Node3D, at: Vector3, extent: Vector3, skin := "stone_wall",
		angles := Vector3.ZERO) -> void:
	if not _rock:
		_rock = Fracture.create()
	_piece(node, _rock, skin, at, extent, Basis.from_euler(angles))


func strip(node: Node3D, start: Vector3, end: Vector3, width: float, skin: String,
		rounded := false) -> void:
	var axis := end - start
	if axis.is_zero_approx():
		return
	var facing := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_piece(node, _round if rounded else _cube, skin, (start + end) * 0.5,
		Vector3(width, axis.length(), width), facing)


func film(node: Node3D, at: Vector3, size: Vector2, skin: String) -> void:
	_piece(node, _film, skin, at, Vector3(size.x, 1.0, size.y), Basis.IDENTITY)


func _piece(node: Node3D, mesh: Mesh, skin: String, at: Vector3, extent: Vector3,
		facing: Basis) -> void:
	if not _batches.has(node):
		_batches[node] = {}
	var shapes: Dictionary = _batches[node]
	if not shapes.has(mesh):
		shapes[mesh] = {}
	var skins: Dictionary = shapes[mesh]
	if not skins.has(skin):
		skins[skin] = []
	skins[skin].append(Transform3D(facing.scaled_local(extent), at))


func flush() -> void:
	for parent: Node3D in _batches:
		var shapes: Dictionary = _batches[parent]
		for mesh: Mesh in shapes:
			for skin: String in shapes[mesh]:
				var instances: Array = shapes[mesh][skin]
				var visible_piece := _batch(mesh, instances)
				var surface := _surface(skin)
				visible_piece.material_override = surface
				if skin in ["fire_core", "gold_trim", "gleam", "ember"] \
						or (TINTS.has(skin) and TINTS[skin].a < 1.0):
					visible_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				parent.add_child(visible_piece)
	_batches.clear()


func _batch(mesh: Mesh, parts: Array) -> GeometryInstance3D:
	if parts.size() == 1:
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.transform = parts[0]
		return piece
	var copy := MultiMesh.new()
	copy.transform_format = MultiMesh.TRANSFORM_3D
	copy.mesh = mesh
	copy.instance_count = parts.size()
	var local := mesh.get_aabb()
	var hull: AABB = parts[0] * local
	for i in parts.size():
		copy.set_instance_transform(i, parts[i])
		hull = hull.merge(parts[i] * local)
	# 舞台刚装配时就会登记视线，显式给出局部边界，无需等待首次渲染。
	copy.custom_aabb = hull
	var repeated := MultiMeshInstance3D.new()
	repeated.multimesh = copy
	return repeated


func _surface(skin: String) -> Material:
	if not TINTS.has(skin):
		return materials.material(skin)
	if _colors.has(skin):
		return _colors[skin]
	var canvas := StandardMaterial3D.new()
	var color: Color = TINTS[skin]
	canvas.albedo_color = color
	# 铜绿和铁灰共用青瓷的细碎斑点。绳索、余烬、雾气复用帆布的像素底纹。
	var ceramic := skin in ["iron", "patina", "medicine", "foam"]
	canvas.albedo_texture = materials.texture("celadon" if ceramic else "tent_canvas")
	canvas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	canvas.roughness = 0.92
	if color.a < 1.0:
		canvas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# 药沫和薄雾在原溪流面之后混合，不改溪流材质。
		canvas.render_priority = 1 if skin == "medicine" else 2
	if skin in ["gleam", "ember"]:
		canvas.emission_enabled = true
		canvas.emission = color
		canvas.emission_energy_multiplier = 0.78
	elif skin in ["iron", "patina"]:
		canvas.metallic = 0.23
		canvas.roughness = 0.85
	_colors[skin] = canvas
	return canvas
