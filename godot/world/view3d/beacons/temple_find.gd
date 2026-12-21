@tool
extends Node3D
## 太庙三证只从剧情脚点取位。衣襟内的纸角、扎口的图袋和石阶铁箭都不泄露推案答案。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")

const FLAGS := {"t6_yuan": "CLUE_T6_YUAN", "t6_map": "CLUE_T6_MAP", "t6_arrow": "CLUE_T6_ARROW"}
const LIFT := 0.327
enum State { DORMANT, SEARCH, LIFTING, REMAINS }

var _site: String
var _bounds: Rect2
var _state := State.DORMANT
var _object: Node3D
var _scar: Node3D
var _start := Vector3.ZERO
var _step := 0.0
var _time := -INF


func build(land: District, site: String, kit: Workshop) -> bool:
	var at := land.point(site)
	if not FLAGS.has(site) or not Grid.BOUNDS.has_point(at) or land.blocked[Grid.index(at)]:
		return false
	_site = site
	name = site
	set_meta(&"site", site)
	set_meta(&"curtain", true)
	var logical := Grid.middle(at)
	position = Space.to_3d(logical, Space.ground_y(land, logical))
	_bounds = Grid.bounds(Rect2i(at, Vector2i.ONE)).grow(Grid.TILE * 1.5)
	_object = Node3D.new()
	_scar = Node3D.new()
	add_child(_object)
	add_child(_scar)
	kit.film(self, Vector3.UP * 0.014, Vector2(0.96, 0.794), "shadow_disc")
	match site:
		"t6_yuan": _clothing(kit)
		"t6_map": _satchel(kit)
		"t6_arrow": _stair(kit)
	_start = _object.position
	hide()
	return true


func _clothing(kit: Workshop) -> void:
	# 石墙下的折衣以起伏的轮廓表现，纸角从两片交领之间露出。
	var seam := PackedVector2Array([
		Vector2(-0.45, -0.177), Vector2(-0.212, -0.369), Vector2(0.062, -0.31),
		Vector2(0.278, -0.376), Vector2(0.407, -0.108), Vector2(0.318, 0.058),
		Vector2(0.444, 0.292), Vector2(0.157, 0.365), Vector2(-0.236, 0.298),
		Vector2(-0.458, 0.351), Vector2(-0.343, -0.012)
	])
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3(-0.047, 0.151, 0.014)
	for i in seam.size():
		var a := seam[i]
		var b := seam[(i + 1) % seam.size()]
		for p: Vector3 in [middle, Vector3(a.x, 0.037, a.y), Vector3(b.x, 0.037, b.y)]:
			shell.set_uv(Vector2(p.x, p.z) + Vector2.ONE * 0.5)
			shell.add_vertex(p)
	shell.generate_normals()
	var fabric := MeshInstance3D.new()
	fabric.mesh = shell.commit()
	var weave := kit.materials.material("tent_canvas").duplicate() as StandardMaterial3D
	weave.albedo_color = Color("35394a")
	weave.cull_mode = BaseMaterial3D.CULL_DISABLED
	fabric.material_override = weave
	add_child(fabric)
	kit.bead(self, Vector3(-0.042, 0.059, -0.023), Vector3(0.75, 0.114, 0.594), "dark_ink")
	kit.strip(self, Vector3(-0.229, 0.076, -0.317), Vector3(0.076, 0.144, 0.105), 0.071, "iron")
	kit.strip(self, Vector3(0.246, 0.066, -0.292), Vector3(-0.192, 0.139, 0.176), 0.065, "iron")
	kit.strip(self, Vector3(-0.305, 0.088, 0.132), Vector3(0.282, 0.091, 0.237), 0.053, "wood_dark")
	kit.band(self, Vector3(-0.144, 0.156, 0.148), 0.127, 0.021, "bronze")
	_object.position = Vector3(0.067, 0.146, -0.091)
	kit.box(_object, Vector3.ZERO, Vector3(0.198, 0.046, 0.251), "linen", Vector3(-0.16, -0.469, 0.0))
	kit.box(_object, Vector3(0, 0.031, 0), Vector3(0.211, 0.013, 0.028), "vermillion", Vector3(0, -0.469, 0))
	kit.drum(_object, Vector3(0.014, 0.045, 0.003), 0.057, 0.011, "bronze")
	kit.strip(_scar, Vector3(-0.038, 0.153, -0.12), Vector3(0.189, 0.115, -0.041), 0.032, "dark_ink")


func _satchel(kit: Workshop) -> void:
	# 北侧一格是残墙，袋体与残绳均留在本格南半部。
	_object.position = Vector3(0.0, 0.138, 0.069)
	var slant := Vector3(0.087, -0.294, 0.043)
	kit.bead(_object, Vector3.ZERO, Vector3(0.764, 0.24, 0.398), "pottery")
	kit.box(_object, Vector3(0, 0.033, 0), Vector3(0.616, 0.143, 0.338), "wood_warm", slant)
	kit.strip(_object, Vector3(-0.412, 0.052, -0.166), Vector3(0.287, 0.061, 0.043),
		0.142, "linen", true)
	for sign_x: float in [-1.0, 1.0]:
		var band := Vector3(0.194 * sign_x, 0.114, 0.059 * sign_x)
		kit.box(_object, band, Vector3(0.043, 0.03, 0.354), "iron", slant)
		kit.box(_object, band + Vector3(-0.044, -0.082, 0.147), Vector3(0.047, 0.16, 0.054), "bronze", slant)
	kit.bead(_object, Vector3(0, 0.123, 0.046), Vector3(0.118, 0.078, 0.102), "vermillion")
	kit.band(self, Vector3(-0.293, 0.037, 0.218), 0.13, 0.023, "bronze")
	kit.strip(self, Vector3(-0.244, 0.032, 0.246), Vector3(-0.141, 0.037, 0.322), 0.021, "straw")
	kit.strip(_scar, Vector3(-0.137, 0.032, 0.319), Vector3(0.137, 0.033, 0.17), 0.026, "straw")
	kit.strip(_scar, Vector3(0.143, 0.031, 0.171), Vector3(0.281, 0.03, 0.265), 0.023, "wood_dark")
	kit.rock(_scar, Vector3(0.228, 0.037, 0.107), Vector3(0.193, 0.079, 0.148), "cinder")


func _stair(kit: Workshop) -> void:
	kit.box(self, Vector3(-0.041, 0.034, -0.14), Vector3(0.869, 0.066, 0.524), "stone_wall")
	kit.box(self, Vector3(-0.021, 0.087, -0.219), Vector3(0.792, 0.044, 0.347), "stone")
	kit.strip(self, Vector3(-0.257, 0.113, -0.231), Vector3(-0.089, 0.114, -0.156), 0.016, "cinder")
	_object.position = Vector3(0.014, 0.137, 0)
	# 一支横斜在断阶上的旧箭。未调查前不用色光或文字提示其来历。
	kit.strip(_object, Vector3(-0.341, 0.027, -0.314), Vector3(0.362, -0.063, 0.277), 0.044, "iron", true)
	kit.rock(_object, Vector3(-0.355, 0.028, -0.31), Vector3(0.191, 0.064, 0.113), "dark_ink",
		Vector3(0.021, -0.698, 0))
	kit.strip(_object, Vector3(0.142, -0.035, 0.105), Vector3(0.355, -0.061, 0.274), 0.061, "straw")
	kit.strip(_object, Vector3(0.204, -0.028, 0.169), Vector3(0.305, -0.035, 0.331), 0.049, "linen")
	kit.strip(_object, Vector3(0.198, -0.026, 0.164), Vector3(0.416, -0.037, 0.216), 0.043, "linen")
	kit.rock(_scar, Vector3(-0.353, 0.113, -0.31), Vector3(0.124, 0.022, 0.087), "cinder")
	kit.strip(_scar, Vector3(0.228, 0.028, 0.24), Vector3(0.324, 0.026, 0.197), 0.028, "straw")


func sync(flags: Dictionary) -> void:
	var accessible := bool(flags.get("FLAG_T6_FIRE_SAVED", false))
	var held := bool(flags.get(FLAGS[_site], false))
	visible = accessible
	if not accessible:
		_state = State.DORMANT
		return
	if held and _state == State.LIFTING:
		return
	if held and _state == State.SEARCH:
		_step = 0.0
		_state = State.LIFTING
	else:
		_state = State.REMAINS if held else State.SEARCH
	_scar.visible = held
	_object.visible = _state != State.REMAINS
	_object.position = _start
	_object.scale = Vector3.ONE
	_object.rotation = Vector3.ZERO


func moving() -> bool:
	return _state == State.LIFTING


func advance(delta: float, time: float, area: Rect2) -> void:
	if not moving() or _time == time:
		return
	_time = time
	_step = _step + delta if _bounds.intersects(area) else LIFT
	var u := minf(_step / LIFT, 1.0)
	_object.position = _start + Vector3(0.061 * u, 0.219 * u, 0.057 * u)
	_object.rotation.y = u * 0.249
	_object.scale = Vector3.ONE * maxf(0.031, 1.0 - smoothstep(0.39, 1.0, u))
	if u >= 1.0:
		_state = State.REMAINS
		_object.hide()
