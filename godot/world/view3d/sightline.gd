extends RefCounted
## 仅在显示层检查镜头至角色的视线。原生三维包围盒来自模型本身，
## 不读取场景名字或地图坐标，也不改门、墙、交通网络和触发范围。
const Piece = preload("res://world/view3d/contraptions/piece.gd")
const MachineRoom = preload("res://world/view3d/contraptions/contraptions.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Rig = preload("res://world/view3d/camera_rig3d.gd")
const PointerRay = preload("res://world/view3d/pointer_ray.gd")
const Field = preload("res://world/view3d/field_events.gd")
const Architecture = preload("res://world/view3d/architecture3d.gd")
const Grid = preload("res://world/grid.gd")
const BUCKET_M := 6.0
const STEPS := 16
const OPEN_SECONDS := 0.25
const WITHDRAW := Grid.TILE * 0.14

class Part:
	var node: GeometryInstance3D
	var material: StandardMaterial3D
	var hull: AABB

class Section:
	var box: AABB
	var parts: Array[Part] = []
	var lettering: Array[Label3D] = []
	var image: Sprite3D
	var root: Node3D
	var rig: Piece
	var moving_panel := false
	var entrances: Array[Rect2] = []
	var inside := false
	var clarity := 0.0
	var grade := 0
	var stamp := 0


var _by_strip := {}
var _interactive := {}
var _fading: Array[Section] = []
var _roofs: Array[Section] = []
var _shades := {}
var _frame := 0
var _clock := 0.0
var _moving := false
var _dirty := false
var _last_eye := Vector3.INF
var _last_foot := Vector3.INF
var _last_nearby := Vector2.INF
var _last_height := 0.0


func prepare(architecture: Architecture, terrain: Node3D, contraptions: MachineRoom, beacons: Node3D) -> void:
	_by_strip.clear()
	_interactive.clear()
	_fading.clear()
	_roofs.clear()
	_shades.clear()
	_moving = false
	_dirty = false
	_clock = 0.0
	_last_eye = Vector3.INF
	_last_foot = Vector3.INF
	_last_nearby = Vector2.INF
	_last_height = 0.0
	for root in architecture.get_children():
		if root.is_queued_for_deletion():
			continue
		if root is Field:
			for child in root.get_children():
				if child.has_meta(&"site") or child.has_meta(&"curtain"):
					_register(child, child.get_meta(&"site", ""))
			continue
		_register(root, root.get_meta(&"site", ""), architecture.cutaways.get(root, []))
	for part in contraptions.parts():
		_register(part, part.site)
	for root in beacons.get_children():
		if root.has_meta(&"curtain"):
			_register(root, root.get_meta(&"site", ""))
	for root in terrain.get_children():
		if not root.is_queued_for_deletion() and root.has_meta(&"curtain"):
			_register(root)


func _register(root: Node3D, site := "", entrances: Array = []) -> void:
	var section := Section.new()
	section.root = root
	section.moving_panel = root.get_parent() is Field and root.has_meta(&"curtain")
	if root is Sprite3D:
		var sprite := root as Sprite3D
		if not sprite.texture:
			return
		section.image = sprite
		var size := sprite.texture.get_size() * sprite.pixel_size
		var offset := sprite.offset * sprite.pixel_size
		var low := sprite.global_position + Vector3(offset.x, offset.y, -0.03)
		section.box = AABB(low, Vector3(size.x, size.y, 0.06))
	else:
		_collect(section, root)
		if section.parts.is_empty():
			return
		if root is Piece:
			section.rig = root
			section.box = root.display_bounds().merge(section.box)
	if not entrances.is_empty():
		section.entrances.assign(entrances)
		_roofs.append(section)
	if not site.is_empty():
		if not _interactive.has(site):
			_interactive[site] = []
		_interactive[site].append(section)
	if section.box.end.y <= 0.72:
		return
	var left := floori(section.box.position.x / BUCKET_M)
	var right := floori(section.box.end.x / BUCKET_M)
	for strip in range(left, right + 1):
		if not _by_strip.has(strip):
			_by_strip[strip] = []
		_by_strip[strip].append(section)


func _collect(section: Section, node: Node3D) -> void:
	if node is Label3D:
		section.lettering.append(node)
		return
	if (node is MeshInstance3D or node is MultiMeshInstance3D) and node.material_override is StandardMaterial3D:
		var part := Part.new()
		part.node = node
		part.material = node.material_override
		part.hull = node.global_transform * node.get_aabb()
		section.box = part.hull if section.parts.is_empty() else section.box.merge(part.hull)
		section.parts.append(part)
	for child in node.get_children():
		if child is Node3D:
			_collect(section, child)


## 归属两片模型的同一物件选最靠近操作侧的那一片。活动门和转轴按此刻可见部件取顶沿。
func crown(site: String, reach: Vector3) -> Vector3:
	var closest := INF
	var head := Vector3.INF
	for section: Section in _interactive.get(site, []):
		if not section.root.is_visible_in_tree():
			continue
		var envelope := AABB()
		var have_mesh := false
		for part in section.parts:
			if not part.node.is_visible_in_tree():
				continue
			var hull: AABB = part.node.global_transform * part.node.get_aabb()
			envelope = hull if not have_mesh else envelope.merge(hull)
			have_mesh = true
		if not have_mesh:
			continue
		var distance := envelope.get_center().distance_squared_to(reach)
		if distance < closest:
			closest = distance
			head = envelope.get_center()
			head.y = envelope.end.y
	return head


## 通过 GD 原生镜头射线拾取立体器物。调用方另外核对脚点距离、视线和剧情许可。
## null 表示地点仅有交互标记，INF 表示实际模型未命中。多个部件只取最近的表面。
func prop_depth(site: String, ray: PointerRay) -> Variant:
	if not _interactive.has(site):
		return null
	var nearest := INF
	for section: Section in _interactive[site]:
		if not section.root.is_visible_in_tree():
			continue
		if section.image:
			nearest = minf(nearest, ray.sprite_depth(section.image))
			continue
		if not section.rig and not section.moving_panel and ray.box(section.box.grow(0.035)) >= nearest:
			continue
		for part in section.parts:
			if not part.node.is_visible_in_tree():
				continue
			var hull: AABB = part.node.global_transform * part.node.get_aabb()
			var depth := ray.box(hull.grow(0.035))
			if depth >= nearest:
				continue
			if not part.node is MultiMeshInstance3D:
				nearest = depth
				continue
			# 烟、空心栅栏和同批木柱之间留空。只有射线命中实际零件，才算选到器物。
			var batch := (part.node as MultiMeshInstance3D).multimesh
			var piece := batch.mesh.get_aabb()
			var origin := part.node.global_transform
			for i in batch.instance_count:
				var model := origin * batch.get_instance_transform(i)
				var unit := model * piece
				nearest = minf(nearest, ray.box(unit.grow(0.035)))
	return nearest


## 状态变化时即刻复核。镜头静止期间，仅视线经过活动机关时需低频重取部件位置。
func invalidate() -> void:
	_dirty = true


func reveal(camera: Rig, hero: Vector2, delta: float, nearby := Vector2.INF, height := 0.0) -> void:
	var eye := camera.global_position
	var target := camera.target_logical if camera.directed else hero
	var foot := Space.to_3d(target, Space.ground_y(camera.district, target) + 0.13)
	_update_roofs(hero, target)
	var first := not _last_eye.is_finite()
	_clock += delta
	if first or _dirty or _last_height != height or (nearby.is_finite() and _last_nearby.distance_squared_to(nearby) > 0.0004) \
			or (_moving and _clock >= 0.056) or _last_eye.distance_squared_to(eye) > 0.0004 \
			or _last_foot.distance_squared_to(foot) > 0.0004:
		_clock = 0.0
		_dirty = false
		_moving = false
		_last_eye = eye
		_last_foot = foot
		_last_nearby = nearby
		_last_height = height
		_scan(eye, foot)
		if nearby.is_finite():
			var other := Space.to_3d(nearby, Space.ground_y(camera.district, nearby) + 0.13)
			_cover_body(eye, other, other + Vector3.UP * maxf(0.4, height - 0.19))
	for i in range(_fading.size() - 1, -1, -1):
		var item := _fading[i]
		var occupied := item.stamp == _frame
		var goal := 1.0 if occupied else 0.0
		var speed := 7.5 if item.entrances.is_empty() else 1.0 / OPEN_SECONDS
		item.clarity = goal if first else move_toward(item.clarity, goal, delta * speed)
		var grade := roundi(smoothstep(0.0, 1.0, item.clarity) * STEPS)
		if grade != item.grade:
			_set_grade(item, grade)
		if item.inside and grade == STEPS and item.root.visible:
			item.root.hide()
		if not occupied and is_zero_approx(item.clarity):
			_fading.remove_at(i)


## 门前收檐，稍退开才合拢。贴外墙走时仅处理真实挡住视线的立面。
## 离开时先恢复当前透明度下的屋面，避免门槛处快速折返出现整屋闪现。
func _update_roofs(hero: Vector2, focus: Vector2) -> void:
	for roof in _roofs:
		var inside := false
		for zone in roof.entrances:
			var bounds := zone.grow(WITHDRAW) if roof.inside else zone
			if bounds.has_point(hero) or bounds.has_point(focus):
				inside = true
				break
		if roof.inside == inside:
			continue
		roof.inside = inside
		if not inside:
			roof.root.show()
		_dirty = true


func _uncover(item: Section) -> void:
	item.stamp = _frame
	if not _fading.has(item):
		_fading.append(item)


func _scan(eye: Vector3, foot: Vector3) -> void:
	_frame += 1
	for roof in _roofs:
		if roof.inside:
			_uncover(roof)
	_cover_body(eye, foot, foot + Vector3.UP * 1.52)


func _cover_body(eye: Vector3, foot: Vector3, head: Vector3) -> void:
	var first := floori((minf(eye.x, foot.x) - 0.38) / BUCKET_M)
	var last := floori((maxf(eye.x, foot.x) + 0.38) / BUCKET_M)
	for strip in range(first, last + 1):
		for item: Section in _by_strip.get(strip, []):
			if item.stamp == _frame or item.box.end.z < foot.z or item.box.position.z > eye.z:
				continue
			if not _cuts(item.box, eye, foot, head) or not item.root.is_visible_in_tree():
				continue
			if item.moving_panel or (item.rig and item.rig.moving()):
				_moving = true
			if not item.image and not _obstructs(item, eye, foot, head):
				continue
			_uncover(item)


func _obstructs(item: Section, eye: Vector3, foot: Vector3, head: Vector3) -> bool:
	for part in item.parts:
		if not part.node.is_visible_in_tree():
			continue
		if item.rig or item.moving_panel:
			part.hull = part.node.global_transform * part.node.get_aabb()
		if not _cuts(part.hull, eye, foot, head):
			continue
		if not part.node is MultiMeshInstance3D:
			return true
		# 一炉合批的双侧门柱、成排木桩之间仍有真实空隙，穿过空隙时不应整片淡掉。
		var batch := (part.node as MultiMeshInstance3D).multimesh
		var shape := batch.mesh.get_aabb()
		var origin := part.node.global_transform
		for i in batch.instance_count:
			var detail := origin * batch.get_instance_transform(i)
			if _cuts(detail * shape, eye, foot, head):
				return true
	return false


static func _cuts(box: AABB, eye: Vector3, foot: Vector3, head: Vector3) -> bool:
	# 地席和门槛接触到鞋底不代表遮住人物。只检查脚掌以上的实物。
	if box.end.y <= foot.y + 0.042 or box.position.z > eye.z or box.end.z < foot.z:
		return false
	var bound := box.grow(0.15)
	return bound.intersects_segment(eye, foot) != null or bound.intersects_segment(eye, head) != null \
		or bound.intersects_segment(eye, (head + foot) * 0.5) != null


func _set_grade(item: Section, grade: int) -> void:
	item.grade = grade
	var alpha := lerpf(1.0, 0.15, grade / float(STEPS))
	if item.image:
		item.image.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if grade == 0 else SpriteBase3D.ALPHA_CUT_DISABLED
		item.image.modulate.a = alpha
		return
	# 刻字与其所在的碑、木牌共同淡出，不能把字悬留在空中。
	for stamp in item.lettering:
		stamp.modulate.a = alpha * alpha
	for part in item.parts:
		if grade == 0:
			part.node.material_override = part.material
			continue
		if not _shades.has(part.material):
			_shades[part.material] = {}
		var variants: Dictionary = _shades[part.material]
		if not variants.has(grade):
			var veil := part.material.duplicate() as StandardMaterial3D
			veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			veil.albedo_color.a *= alpha * alpha
			veil.emission_energy_multiplier *= alpha
			variants[grade] = veil
		part.node.material_override = variants[grade]
