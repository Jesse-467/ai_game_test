extends Node3D
## Pooled HD-2D Sprite3D renderer for hero, story NPCs, clues,
## town residents, wildlife, night patrol guards with true 3D vision cones,
## and granary search perimeter stakes.

const Cage = preload("res://world/view3d/interiors/cage.gd")
const Waiting = preload("res://art/witness_pose.gd")
const Cordon = preload("res://world/view3d/search_cordon.gd")
const PatrolView = preload("res://world/view3d/patrol_view.gd")
const Trace = preload("res://world/view3d/ground_traces.gd")
const PointerRay = preload("res://world/view3d/pointer_ray.gd")
const MedicineCart = preload("res://world/view3d/medicine_cart.gd")
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Traveler = preload("res://world/traveler.gd")
const Night = preload("res://world/night_watch.gd")
const Life = preload("res://world/life.gd")
const EscortFrames = preload("res://art/escort_frames.gd")
const Contacts = preload("res://art/foot_contacts.gd")
const Cast = preload("res://art/chapter_cast.gd")
const Library = preload("res://art/art_library.gd")
const Motion = preload("res://art/animation_library.gd")
const Objects = preload("res://world/view/objects.gd")
const Space3D = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")

const VISITORS := ["t0_poison_wine"]
const LEAVE_SECONDS := 1.08

var cart_lane := Rect2()
var search_area := Rect2i()
var direction_hidden := {}

var _district: District
var _hero: Traveler
var _art: Library
var _mats: Materials
var _state: Dictionary
var _watch: Night
var _pictures: Dictionary = {}
var _departures: Array[Dictionary] = []

var _hero_sprite: Sprite3D
var _hero_ring: MeshInstance3D
var _hero_shadow: MeshInstance3D
var _sheltered := false

var _pool: Array[Dictionary] = []
var _pool_used := 0
var _sparkles: Array[MeshInstance3D] = []
var _sparkle_used := 0
var _prison_seat := Vector2.INF
var _held: Waiting
var _vehicle: MedicineCart
var _traces := {}
var _guards: Array[PatrolView] = []
var _fence_root: Node3D
var _last_search := Rect2i()

var _quad_shadow: QuadMesh
var _quad_ring: QuadMesh
var _diamond_mesh: SphereMesh


func configure(district: District, hero: Traveler, art: Library, mats: Materials,
		state: Dictionary, watch: Night) -> void:
	_district = district
	_hero = hero
	_art = art
	_mats = mats
	_state = state
	_watch = watch
	_pictures.clear()
	_departures.clear()
	_traces.clear()
	_vehicle = null
	_held = null
	_prison_seat = Vector2.INF
	for entry in district.landmarks:
		if entry.site == "t4_prison_view" or entry.kind == "prison_cart":
			_prison_seat = Grid.bounds(entry.area).get_center()
			if entry.site == "t4_prison_view":
				_held = Waiting.new(art.sheets, "t4_chain")
	_last_search = Rect2i()
	for child in get_children():
		child.queue_free()
	_pool.clear()
	_sparkles.clear()
	_guards.clear()

	_quad_shadow = QuadMesh.new()
	_quad_shadow.size = Vector2(0.95, 0.55)
	_quad_ring = QuadMesh.new()
	_quad_ring.size = Vector2(1.25, 1.25)
	_diamond_mesh = SphereMesh.new()
	_diamond_mesh.radius = 0.038
	_diamond_mesh.height = 0.125
	_diamond_mesh.radial_segments = 4
	_diamond_mesh.rings = 1

	_build_hero_nodes()
	_fence_root = Node3D.new()
	_fence_root.name = "SearchFence3D"
	add_child(_fence_root)


func sync(points: Array[Dictionary], time: float) -> void:
	for id in VISITORS:
		if _pictures.has(id) and not points.any(func(p): return p.id == id):
			var here: Vector2 = _pictures[id].position
			_departures.append({"id": id, "start": time, "origin": here, "pos": here, "departure": 0.0})
	_pictures.clear()
	for actor in points:
		if actor.has("portal") or actor.id in _district.scene_props:
			continue
		var style := Objects.illustration(actor, _art)
		if not style.item:
			var identity := Cast.identity(actor)
			var idle := _art.sprite(actor, true)
			if actor.id in Waiting.ROW:
				style.waiting = Waiting.new(_art.sheets, actor.id)
			style.other = idle
			style.height = Objects.height(actor)
			style.facing = Grid.Facing.EAST
			if identity in Motion.Walk.SHEETS and not style.has("waiting"):
				style.walk_id = identity
			style.pivot = Cast.pivot(identity, style.texture, false)
			style.idle_pivot = Cast.pivot(identity, idle, true)
		style.position = actor.pos
		style.phase = float(actor.id.hash() % 1477) / 113.0
		_pictures[actor.id] = style


func advance(view_rect: Rect2, time: float, points: Array[Dictionary], life: Life) -> void:
	if not _district or not _hero:
		return
	var cull := view_rect.grow(220.0)
	_pool_used = 0
	_sparkle_used = 0

	_update_hero(time)
	_update_search_fence()
	if _district.id == "meiwu":
		_show_prisoner(cull, time)
	elif _held:
		_show_court(cull, time)

	for trace: Trace in _traces.values():
		trace.hide()

	for actor in points:
		if actor.has("portal") or direction_hidden.get(actor.id, false) or actor.id in _district.scene_props:
			continue
		if not cull.has_point(actor.pos):
			continue
		if actor.badge == "探寻" and _hero.position.distance_to(actor.pos) >= 165.0:
			continue
		_draw_site(actor, time)

	for i in range(_departures.size() - 1, -1, -1):
		var visitor := _departures[i]
		var age: float = (time - visitor.start) / LEAVE_SECONDS
		if age >= 1.0:
			_departures.remove_at(i)
			continue
		visitor.departure = age
		visitor.pos = visitor.origin + Vector2(0, Grid.TILE * smoothstep(0.02, 1.0, age))
		var fade := 1.0 - smoothstep(0.25, 1.0, age)
		var frame: int = [0, 1, 0, 3][floori(age * 8.0) % 4]
		var tex := _art.sheets.tile("locals", Library.LOCALS[visitor.id] * 4 + frame)
		_place_billboard(visitor.pos, tex, 1.60, true, 0.0, Color(1, 1, 1, fade))

	if life and life.town:
		for person in life.town.people:
			if not cull.has_point(person.pos) or _on_stage(person.pos):
				continue
			if _watch and _watch.restricted(person.pos):
				continue
			var speaks: bool = not person.speech.is_empty()
			var gesture := Motion.gestures(time, person.phase) or (speaks and sin(time * 4.0) > -0.3)
			var frame := _art.motion.villager(person.resident, person.facing, person.stride, person.walking, gesture)
			var h := Objects.height(person)
			var hop := 0.021 * maxf(0.0, sin(person.stride * TAU * 2.0)) if person.walking else 0.0
			_place_billboard(person.pos, frame, h, person.facing == Grid.Facing.WEST, hop, Color.WHITE, 0.955, 0.5, person.id)

	var towing := false
	if life and life.escort:
		for follower in life.escort.people:
			if not cull.has_point(follower.pos):
				continue
			if follower.get("vehicle", false):
				towing = true
				if not _vehicle:
					_vehicle = MedicineCart.new()
					add_child(_vehicle)
					_vehicle.build(_mats, false, follower.get("cargo", "medicine"))
				_vehicle.follow(_district, follower)
				continue
			if not direction_hidden.is_empty() or _pictures.has(follower.source_id):
				continue
			var gait := EscortFrames.pose(follower, time, _art)
			_place_billboard(follower.pos, gait.texture, follower.height, gait.left, gait.lift,
				Color.WHITE, gait.contact, gait.support)

	if _vehicle:
		_vehicle.visible = towing

	if life and life.wildlife:
		for animal in life.wildlife.animals:
			if not cull.has_point(animal.pos) or _on_stage(animal.pos):
				continue
			var pose := _art.motion.animal(animal.species, animal.frame, animal.facing)
			var h := clampf(float(animal.height) / 42.0, 0.52, 1.65)
			var contact := Motion.animal_contact(animal.species, animal.frame, animal.facing)
			# 静态呼吸与迈步起伏只作用于微幅垂直抬升，保持蹄爪稳稳踩在地面影子上。
			var lift := maxf(0.0, float(animal.bob)) * 0.012
			_place_billboard(animal.pos, pose, h, animal.facing == Grid.Facing.WEST, lift, Color.WHITE, contact)

	_update_patrols(time, cull)

	for i in range(_pool_used, _pool.size()):
		_pool[i].root.visible = false
	for i in range(_sparkle_used, _sparkles.size()):
		_sparkles[i].visible = false


## 徐庶在听过案情后出现在囚笼内。救场、退让与战后解绑各沿原有剧情分支。
func _show_court(cull: Rect2, time: float) -> void:
	var flags: Dictionary = _state.worldFlags
	if not flags.get("FLAG_T4_COURT_REACHED", false) or not cull.has_point(_prison_seat):
		return
	if flags.get("FLAG_T4_EXECUTION_DOWN", false) or flags.get("FLAG_T4_COURT_DONE", false):
		return
	if direction_hidden.has("xu_shu") or direction_hidden.has("t4_chain"):
		return
	var frame := _held.picture(time)
	var pivot := Cast.pivot("xu_shu", frame, false)
	_place_billboard(_prison_seat, frame, Waiting.METRES, _hero.position.x < _prison_seat.x, Cage.DECK, Color.WHITE, pivot.y, pivot.x)


## 已推开玄铁门时能看见囚徒。交互权限仍取决于裴无咎战后的剧情点。
func _show_prisoner(cull: Rect2, time: float) -> void:
	var flags: Dictionary = _state.worldFlags
	if not flags.get("FLAG_T7_CELL_OPEN", false) or flags.get("FLAG_T7_MASTER_RESCUED", false):
		return
	if direction_hidden.has("gu_chenzhou") or direction_hidden.has("t7_master"):
		return
	var foot := Grid.middle(_district.point("t7_master"))
	if not cull.has_point(foot):
		return
	var frame := Library.Wardrobe.CAPTIVE + (1 if sin(time * 1.1) < -0.77 else 0)
	var texture := _art.sheets.tile(Library.Wardrobe.SHEET, frame)
	var pivot := Cast.pivot("gu_chenzhou", texture, false)
	_place_billboard(foot, texture, 1.63, _hero.position.x < foot.x, 0.0, Color.WHITE, pivot.y, pivot.x, "t7_master")


func _on_stage(point: Vector2) -> bool:
	if cart_lane.has_point(point):
		return true
	if not direction_hidden.has("@feet"):
		return false
	for actor_pos: Vector2 in direction_hidden["@feet"]:
		if actor_pos.distance_squared_to(point) < (Grid.TILE * 1.22) ** 2:
			return true
	return false


func _build_hero_nodes() -> void:
	_hero_sprite = _make_sprite3d()
	_hero_sprite.name = "HeroSprite3D"
	add_child(_hero_sprite)

	_hero_ring = MeshInstance3D.new()
	_sheltered = false
	_hero_ring.mesh = _quad_ring
	_hero_ring.material_override = _mats.material("hero_ring")
	_hero_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_hero_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hero_ring)

	_hero_shadow = MeshInstance3D.new()
	_hero_shadow.mesh = _quad_shadow
	_hero_shadow.material_override = _mats.material("shadow_disc")
	_hero_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_hero_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hero_shadow)



func _update_hero(_time: float) -> void:
	var hide_player: bool = direction_hidden.get("player", false)
	_hero_sprite.visible = not hide_player
	_hero_ring.visible = not hide_player
	_hero_shadow.visible = not hide_player
	if hide_player:
		return
	var covered: bool = _watch != null and _watch.in_cover(_hero.position)
	if covered != _sheltered:
		_sheltered = covered
		_hero_ring.material_override = _mats.material("shelter_ring" if covered else "hero_ring")
	var gy := Space3D.ground_y(_district, _hero.position)
	var pos3 := Space3D.to_3d(_hero.position, gy)
	var tex := _art.motion.hero(_hero.facing, _hero.frame)
	var pivot: Vector2 = Motion.PIVOTS[_hero.facing]
	_apply_sprite_tex(_hero_sprite, tex, Motion.HERO_METRES, false, Color.WHITE, pivot.y, pivot.x)
	_hero_sprite.position = pos3
	_hero_ring.position = Vector3(pos3.x, gy + 0.03, pos3.z)
	_hero_shadow.position = Vector3(pos3.x, gy + 0.02, pos3.z)


func _draw_site(actor: Dictionary, time: float) -> void:
	var style: Dictionary = _pictures.get(actor.id, {})
	if style.is_empty() or not style.texture:
		return
	if not style.item:
		if actor.id == "t7_master":
			return # 囚徒立像已跟随铁门而显示。解救点只额外提供交互。
		var actor_pos: Vector2 = actor.pos
		var carriage: bool = actor.id == "t3_cage" and _prison_seat.is_finite()
		if carriage:
			actor_pos = _prison_seat
		var toward := _hero.position - actor_pos
		var gesture := Motion.gestures(time, style.phase)
		var frame: Texture2D = style.other if gesture else style.texture
		var pivot: Vector2 = style.idle_pivot if gesture else style.pivot
		var h: float = style.height
		if toward.length_squared() >= 0.16 * Grid.TILE * Grid.TILE:
			if style.has("walk_id") and toward.length_squared() <= (Grid.TILE * 3.6) ** 2:
				style.facing = Grid.steady_facing(toward, style.facing)
			else:
				style.facing = Grid.Facing.WEST if toward.x < -8.0 else Grid.Facing.EAST
		if style.has("waiting"):
			frame = style.waiting.picture(time + style.phase)
			pivot = Cast.pivot(actor.id, frame, false)
		elif style.facing in [Grid.Facing.NORTH, Grid.Facing.SOUTH]:
			frame = _art.motion.walking_figure(style.walk_id, style.facing, 0.50 if gesture else 0.0)
			pivot = Motion.Walk.pivot(style.walk_id, style.facing, frame)
		var seat := Cage.DECK + Cage.AXLE if carriage else 0.0
		_place_billboard(actor_pos, frame, h, style.facing == Grid.Facing.WEST, seat, Color.WHITE, pivot.y, pivot.x, actor.id)
		if actor.id == "t6_family":
			var girl := _art.sprite({"id": "t6_little_girl"}, gesture)
			var offset := Vector2.LEFT * Grid.TILE * 0.87
			_place_billboard(actor_pos + offset, girl, 1.12, false, 0.0, Color.WHITE, 0.96, 0.5, actor.id)
		if actor.id == "t1_cook" or (actor.id == "t1_dongming" and actor.badge == "对质"):
			_place_sparkle(actor.pos, h + 0.25, time)
		return
	var tall := Objects.height(actor)
	if actor.id in Objects.TRACE_SIZE:
		if not _traces.has(actor.id):
			var trace := Trace.new()
			trace.lay(_district, actor.pos, Objects.TRACE_SIZE[actor.id], style.texture)
			add_child(trace)
			_traces[actor.id] = trace
		_traces[actor.id].show()
	elif actor.id == "t1_seed_thief":
		var pose := 2 if fposmod(time, 5.37) < 1.88 else 0
		var donkey := _art.motion.animal("donkey", pose)
		_place_billboard(actor.pos, donkey, tall, true, 0.0, Color.WHITE, Motion.animal_contact("donkey", pose), 0.5, actor.id)
	else:
		var prop_contact: float = style.get("contact", Objects.CONTACT.get(Objects.prop_key(actor), 0.94))
		_place_billboard(actor.pos, style.texture, tall, false, 0.0, Color.WHITE, prop_contact, 0.5, actor.id)
	if not actor.get("hidden", false):
		_place_sparkle(actor.pos, tall + 0.28, time)


func _update_patrols(time: float, cull: Rect2) -> void:
	var guards: Array = _watch.visible_guards if _watch and not direction_hidden.get("patrol", false) else []
	while _guards.size() < guards.size():
		var patrol := PatrolView.new()
		add_child(patrol)
		patrol.build(_district, _mats, _art, _guards.size())
		_guards.append(patrol)
	for i in _guards.size():
		if i < guards.size() and cull.has_point(guards[i].pos):
			_guards[i].present(guards[i], time, _place_billboard)
		else:
			_guards[i].hide()


func _update_search_fence() -> void:
	if search_area == _last_search:
		return
	_last_search = search_area
	for child in _fence_root.get_children():
		child.queue_free()
	if not search_area.has_area():
		return
	var cordon := Cordon.new()
	_fence_root.add_child(cordon)
	cordon.build(_district, search_area, _mats)


func sample_figures(ray: PointerRay) -> void:
	ray.occlude(_hero_sprite)
	for i in _pool_used:
		var slot := _pool[i]
		if slot.site.is_empty():
			ray.occlude(slot.sprite)
		else:
			ray.figure(slot.site, slot.sprite)


func _place_billboard(logical_pos: Vector2, tex: Texture2D, height_m: float,
		flip_h: bool, lift_m: float, tint: Color = Color.WHITE, contact: float = 0.96,
		support: float = 0.5, site := "") -> void:
	if not tex:
		return
	var slot := _acquire_slot()
	slot.site = site
	var gy := Space3D.ground_y(_district, logical_pos)
	var pos3 := Space3D.to_3d(logical_pos, gy)
	slot.root.visible = true
	slot.root.position = pos3
	var sp: Sprite3D = slot.sprite
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if tint.a < 0.999 else SpriteBase3D.ALPHA_CUT_DISCARD
	_apply_sprite_tex(sp, tex, height_m, flip_h, tint, contact, support)
	sp.position = Vector3(0, lift_m, 0)
	slot.shadow.position = Vector3(0, 0.02, 0)
	var sh_s := clampf(height_m / 1.45, 0.42, 1.35) * sqrt(tint.a)
	slot.shadow.scale = Vector3(sh_s, sh_s, 1.0)


func _place_sparkle(logical_pos: Vector2, height_m: float, time: float) -> void:
	if _sparkle_used >= _sparkles.size():
		var m := MeshInstance3D.new()
		m.mesh = _diamond_mesh
		m.material_override = _mats.material("gold_trim")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_sparkles.append(m)
	var node := _sparkles[_sparkle_used]
	_sparkle_used += 1
	var gy := Space3D.ground_y(_district, logical_pos)
	var pos3 := Space3D.to_3d(logical_pos, gy + height_m + sin(time * 4.2 + logical_pos.x) * 0.08)
	node.visible = true
	node.position = pos3
	node.rotation_degrees = Vector3(0.0, time * 95.0, 0.0)


func _acquire_slot() -> Dictionary:
	if _pool_used >= _pool.size():
		var root := Node3D.new()
		var sp := _make_sprite3d()
		root.add_child(sp)
		var sh := MeshInstance3D.new()
		sh.mesh = _quad_shadow
		sh.material_override = _mats.material("shadow_disc")
		sh.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sh)
		add_child(root)
		_pool.append({"root": root, "sprite": sp, "shadow": sh})
	var entry := _pool[_pool_used]
	_pool_used += 1
	return entry


static func _make_sprite3d() -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.centered = false
	# 严格直立纸片人（0° 倾角），避免上半身向北后仰穿入墙体。
	sp.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	return sp


static func _apply_sprite_tex(sp: Sprite3D, tex: Texture2D, height_m: float,
		flip_h: bool, tint: Color, contact: float = 0.96, support: float = 0.5) -> void:
	sp.texture = tex
	sp.flip_h = flip_h
	sp.modulate = tint
	var sz := tex.get_size()
	sp.pixel_size = height_m / maxf(1.0, sz.y)
	# 按贴图实测脚底/蹄底比例 contact 下沉透明底边，让脚掌与蹄爪精确踩实地面阴影。
	var sole := Contacts.read(tex, contact)
	sp.offset = Vector2(-sz.x * (1.0 - support if flip_h else support), -(1.0 - sole) * sz.y)
