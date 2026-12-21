@tool
extends Node3D
## 只处理山麓疑兵旗。辨明旗号、退出对话或已经击退华雄，都不会替玩家点火。
const District = preload("res://world/district.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Palette = preload("res://world/view3d/beacons/palette.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const SITE := "t6_dupes"
const BURNED := "FLAG_T6_DECOY_BURNED"
const HEIGHT := 2.482
const DURATION := 1.417
const FOLDS := 10
enum Stage { NEW, STANDING, BURNING, CHARRED }

var _stage := Stage.NEW
var _bounds: Rect2
var _cloth: MeshInstance3D
var _fabric := ImmediateMesh.new()
var _ash: Node3D
var _flames: Array[MeshInstance3D] = []
var _moving := false
var _elapsed := 0.0
var _last_frame := -1
var _last_time := -INF


func build(land: District, mark: Dictionary, mats: Materials, palette: Palette) -> bool:
	var tile := land.point(SITE)
	var base: Rect2i = mark.area
	if not Grid.BOUNDS.has_point(tile) or not Grid.BOUNDS.encloses(base) or not base.has_area():
		return false
	if not land.blocked[Grid.index(base.position)] or land.surface(base.position) == District.Surface.WATER:
		return false
	name = "Decoy"
	set_meta(&"site", SITE)
	set_meta(&"curtain", true)
	var contact := Grid.bounds(base).get_center()
	position = Space.to_3d(contact, Space.ground_y(land, contact))
	_bounds = Grid.bounds(base).grow(4.5 * Grid.TILE)
	var kit := Workshop.new(mats)
	_foot(kit)
	_residue(kit)
	kit.flush()
	_cloth = MeshInstance3D.new()
	_cloth.mesh = _fabric
	_cloth.extra_cull_margin = 0.267
	var silk := StandardMaterial3D.new()
	silk.albedo_texture = mats.texture("tiger_flag")
	silk.albedo_color = Color("e4cfae")
	silk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	silk.vertex_color_use_as_albedo = true
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk.roughness = 0.917
	_cloth.material_override = silk
	add_child(_cloth)
	_drape(0.0, 0.0)
	for i in 2:
		var glow := palette.hearth(self, 0.903 + 1.711 * i, -0.166)
		glow.hide()
		_flames.append(glow)
	return true


func _foot(kit: Workshop) -> void:
	var pivot := Vector3(-0.334, 0, -0.041)
	kit.drum(self, pivot + Vector3.UP * 0.091, 0.324, 0.182, "stone_wall")
	kit.drum(self, pivot + Vector3.UP * (HEIGHT * 0.5 + 0.122), 0.099, HEIGHT + 0.058, "wood_dark")
	for h: float in [0.196, HEIGHT - 0.874, HEIGHT]:
		kit.drum(self, pivot + Vector3.UP * h, 0.128, 0.051, "bronze")
	kit.strip(self, pivot + Vector3.UP * HEIGHT, Vector3(0.457, HEIGHT, -0.039), 0.045, "wood_warm", true)
	kit.bead(self, pivot + Vector3.UP * (HEIGHT + 0.137), Vector3(0.162, 0.194, 0.151), "bronze")
	for i in 4:
		var p := Vector3(-0.104 + 0.108 * i, 0.063, sin(i * 1.729) * 0.238)
		kit.rock(self, p, Vector3(0.261, 0.159, 0.239), "stone_wall" if i % 2 else "wood_warm")


func _residue(kit: Workshop) -> void:
	_ash = Node3D.new()
	add_child(_ash)
	_ash.hide()
	kit.film(_ash, Vector3.UP * 0.016, Vector2(0.927, 0.742), "shadow_disc")
	for i in 7:
		var point := Vector3(0.079 + cos(i * 2.39) * 0.266, 0.047, sin(i * 1.587) * 0.297)
		kit.rock(_ash, point, Vector3(0.191, 0.111, 0.14), "cinder" if i % 2 else "dark_ink")
	for i in 3:
		var p := Vector3(-0.268 + 0.283 * i, HEIGHT, -0.041)
		kit.strip(_ash, p, p + Vector3(0.047, -0.096 - 0.078 * (i % 2), 0.022), 0.047, "cinder")


func sync(flags: Dictionary) -> void:
	_moving = flags.get("FLAG_T6_SUN_MET", false) and not flags.get("FLAG_T6_HUAXIONG_DOWN", false)
	if flags.get(BURNED, false):
		if _stage == Stage.NEW:
			_char()
		elif _stage == Stage.STANDING:
			_elapsed = 0.0
			_last_frame = -1
			_stage = Stage.BURNING
	elif _stage != Stage.STANDING:
		_stage = Stage.STANDING
		_ash.hide()
		_cloth.show()
		_drape(0, 0)
		for fire in _flames:
			fire.hide()


func _char() -> void:
	_stage = Stage.CHARRED
	_ash.show()
	_cloth.hide()
	for fire in _flames:
		fire.hide()


func advance(delta: float, time: float, area: Rect2) -> void:
	if _stage == Stage.CHARRED or _stage == Stage.NEW or time == _last_time:
		return
	if _stage == Stage.STANDING and not _moving:
		return
	if not area.intersects(_bounds):
		if _stage == Stage.BURNING:
			_char()
		return
	_last_time = time
	var burning := _stage == Stage.BURNING
	if burning:
		_elapsed += delta
		if _elapsed >= DURATION:
			_char()
			return
	var frame := floori(time * (24.0 if burning else 14.0))
	if frame == _last_frame:
		return
	_last_frame = frame
	var t := _elapsed / DURATION if burning else 0.0
	if t < 0.961:
		_drape(time, t)
	else:
		_cloth.hide()
	if burning:
		_ash.visible = t > 0.468
		_kindling(time, t)


## 截取织物上尚存的一段纹理。火沿下摆不齐地上行，保留虎纹原有的宽高比例。
func _drape(time: float, t: float) -> void:
	_fabric.clear_surfaces()
	var begun := false
	for i in FOLDS:
		var a := float(i) / FOLDS
		var b := float(i + 1) / FOLDS
		var left := _edge(a, t)
		var right := _edge(b, t)
		if maxf(left, right) < 0.01:
			continue
		if not begun:
			_fabric.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			begun = true
		var top_left := Vector2(a, 0)
		var top_right := Vector2(b, 0)
		var lower_left := Vector2(a, left)
		var lower_right := Vector2(b, right)
		for uv: Vector2 in [top_left, top_right, lower_left, lower_left, top_right, lower_right]:
			var edge := maxf(left, right)
			var charred := t > 0.052 and uv.y > edge * 0.946
			_fabric.surface_set_color(Color("945536") if charred else Color.WHITE)
			_fabric.surface_set_normal(Vector3.BACK)
			_fabric.surface_set_uv(uv)
			_fabric.surface_add_vertex(_point(uv, time))
	if begun:
		_fabric.surface_end()
	else:
		_cloth.hide()


func _point(uv: Vector2, time: float) -> Vector3:
	var phase := time * 3.58 - uv.x * 5.58
	var swing := 0.108 * sin(phase) + 0.053 * cos(phase * 1.873 + uv.y)
	var y := HEIGHT - 0.019 - 0.867 * uv.y + uv.x * (0.034 * sin(phase + uv.y) - 0.058 * uv.x)
	return Vector3(-0.301 + 0.749 * uv.x, y, -0.044 + uv.x * swing)


func _edge(u: float, t: float) -> float:
	var lip := 0.036 * sin(34.435 * u) + 0.011 * cos(10.738 * u)
	var spent := smoothstep(0.029 + 0.201 * (1.0 - u), 0.936 - 0.192 * u + lip, t)
	return (1.0 - spent) * minf(1.0, 0.986 + lip)


func _kindling(time: float, t: float) -> void:
	# 普通遮挡材质由视线层接管，局部火舌同步退让，避免在旗后人物脸上留一团亮光。
	var cloth := _cloth.material_override as StandardMaterial3D
	var clearance := sqrt(clampf(cloth.albedo_color.a, 0.0, 1.0))
	for i in _flames.size():
		var fire := _flames[i]
		var u := 0.783 - 0.473 * i
		var rim := _edge(u, t)
		var growth := smoothstep(0.034 + i * 0.158, 0.209 + i * 0.176, t)
		var h := 0.448 * clearance * growth * (1.0 - smoothstep(0.59 + 0.172 * i, 0.779 + 0.159 * i, t))
		fire.visible = h > 0.024 and rim > 0.014
		if fire.visible:
			fire.position = _point(Vector2(u, rim), time) + Vector3(0, h * 0.296, 0.076)
			fire.scale = Vector3(h, h, 1.0)
