@tool
extends Node3D
## Builds the 3D terrain mesh, recessed animated creek with stone banks,
## elevated arched timber bridges, and Han-dynasty perimeter walls from District.

const PondLife = preload("res://world/view3d/pond_life.gd")
const Outcrop = preload("res://world/view3d/outcrop.gd")
const Reeds = preload("res://world/view3d/reed_beds.gd")
const Span = preload("res://world/view3d/bridge3d.gd")
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Space3D = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const WALL_BAY := 5
const WALL_HIGH := 2.30
const WALL_FOOT := 0.15
const COPING_LIP := 0.09

const SURFACE = District.Surface
const DIRECTIONS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const SURFACE_KEYS := {
	District.Surface.GRASS: "grass",
	District.Surface.SNOW: "snow",
	District.Surface.EARTH: "earth",
	District.Surface.PATH: "path",
	District.Surface.STONE: "stone",
	District.Surface.WATER: "earth",
	District.Surface.BOARD: "board",
	District.Surface.FIELD: "earth",
	District.Surface.GRAIN: "earth"
}

var _reeds: Reeds
var _fish: PondLife
var _responsive: Array[Dictionary] = []


func build(district: District, mats: Materials) -> void:
	_responsive.clear()
	for child in get_children():
		child.queue_free()
	_build_ground(district, mats)
	_build_water(district, mats)
	_build_bridges(district, mats)
	_build_walls(district, mats)
	Outcrop.build(self, district, mats)
	_reeds = Reeds.new()
	add_child(_reeds)
	_reeds.cultivate(district)
	_fish = null
	if district.id == "yingchuan_academy":
		_fish = PondLife.new()
		add_child(_fish)
		_fish.build(district)


func _build_ground(district: District, mats: Materials) -> void:
	var builders := {}

	var bank_st := SurfaceTool.new()
	bank_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_banks := false

	for y in range(-14, Grid.SIZE.y + 14):
		for x in range(-14, Grid.SIZE.x + 14):
			var tile := Vector2i(x, y)
			var surf := district.bed(tile.clamp(Vector2i.ZERO, Grid.SIZE - Vector2i.ONE))
			if not builders.has(surf):
				var batch := SurfaceTool.new()
				batch.begin(Mesh.PRIMITIVE_TRIANGLES)
				builders[surf] = batch
			var st: SurfaceTool = builders[surf]
			if surf in [SURFACE.PATH, SURFACE.STONE, SURFACE.EARTH, SURFACE.FIELD, SURFACE.GRAIN]:
				st.set_color(_margin(district, tile, surf))
			if surf == SURFACE.WATER:
				# 水底不是步道，禁用地面接缝的逐格颜色权重。
				st.set_color(Color(0, 0, 0, 0))
				_add_quad_top(st, tile, Vector4.ONE * Space3D.RIVERBED)
				for dir: Vector2i in DIRECTIONS:
					var nb := tile + dir
					if Grid.BOUNDS.has_point(nb) and district.bed(nb) != SURFACE.WATER:
						var high := Space3D.surface_y(district.bed(nb))
						_add_bank_wall(bank_st, x, y, dir, Space3D.RIVERBED, high)
						has_banks = true
			else:
				_add_quad_top(st, tile, Space3D.corners(district, tile))
	for surf in builders:
		var st: SurfaceTool = builders[surf]
		st.generate_normals()
		var mesh := st.commit()
		if mesh.get_surface_count() == 0:
			continue
		var inst := MeshInstance3D.new()
		inst.name = "Ground_%d" % surf
		inst.mesh = mesh
		inst.material_override = mats.terrain(district.ground_skins.get(surf, SURFACE_KEYS[surf]))
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)

	if has_banks:
		bank_st.generate_normals()
		var bank_inst := MeshInstance3D.new()
		bank_inst.name = "RiverBanks"
		bank_inst.mesh = bank_st.commit()
		bank_inst.material_override = mats.material("stone_wall")
		add_child(bank_inst)


static func _margin(district: District, tile: Vector2i, current: int) -> Color:
	var sides := Color(0, 0, 0, 0)
	for i in 4:
		var other := district.bed(tile + DIRECTIONS[i])
		if other == current:
			continue
		if current == SURFACE.WATER:
			sides[i] = 1.0 if other != SURFACE.BOARD else 0.0
		elif other == SURFACE.GRASS:
			sides[i] = 0.25
		elif other == SURFACE.SNOW:
			sides[i] = 0.5
		elif other == SURFACE.EARTH:
			sides[i] = 0.75
		elif other == SURFACE.PATH and current in [SURFACE.STONE, SURFACE.FIELD, SURFACE.GRAIN]:
			sides[i] = 1.0
	return sides


func _build_water(district: District, mats: Materials) -> void:
	if district.river_cells.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in district.river_cells:
		st.set_color(_margin(district, cell, SURFACE.WATER))
		_add_quad_top(st, cell, Vector4.ONE * Space3D.WATER_LEVEL)
	st.generate_normals()
	var water := MeshInstance3D.new()
	water.name = "RiverSurface"
	water.mesh = st.commit()
	var surface := mats.material("water").duplicate() as ShaderMaterial
	surface.set_shader_parameter("opacity", district.water_opacity)
	water.material_override = surface
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func _build_bridges(district: District, mats: Materials) -> void:
	for area in district.bridges:
		var span := Span.new()
		span.name = "Bridge_%d_%d" % [area.position.x, area.position.y]
		add_child(span)
		var near_break: Dictionary = district.breakaways.get(area, {})
		span.build(area, mats, near_break, district)
		if not near_break.is_empty():
			_responsive.append({"span": span, "record": near_break})


## 引信燃尽的表演先行。此时仍在不可行走的对白段，通行与存档只在收束回调更新。
func release_deck() -> void:
	for entry in _responsive:
		entry.span.sync(true)


func sync(wind: bool) -> void:
	_reeds.gust(wind)
	for entry in _responsive:
		entry.span.sync(entry.record.broken)


func advance(delta: float, walker: Vector2) -> void:
	_reeds.brush_past(walker)
	if _fish:
		_fish.advance(delta)
	for entry in _responsive:
		entry.span.advance(delta)


func _build_walls(district: District, mats: Materials) -> void:
	if district.walls.is_empty():
		return
	# 长墙的石缝与积雪跨段连续。只在真正挡住人物的一跨淡出，墙根仍标明实体边界。
	var wall := mats.material("stone_wall").duplicate() as StandardMaterial3D
	var top := mats.material("snow_coping" if district.winter else "stone_coping").duplicate() as StandardMaterial3D
	wall.uv1_world_triplanar = true
	top.uv1_world_triplanar = true
	var foot := wall.duplicate() as StandardMaterial3D
	foot.albedo_color = Color("b4aba0")
	for rect: Rect2i in district.walls:
		_wall_span(rect, wall, top, foot)


func _wall_span(rect: Rect2i, wall: Material, top: Material, foot: Material) -> void:
	if not rect.has_area():
		return
	var horizontal := rect.size.x >= rect.size.y
	var axis := Vector3.RIGHT if horizontal else Vector3.BACK
	var across := Vector3.BACK if horizontal else Vector3.RIGHT
	var length := maxi(rect.size.x, rect.size.y)
	var width := mini(rect.size.x, rect.size.y)
	var origin := Space3D.rect_center(rect)
	_wall_block(self, origin + Vector3.UP * (WALL_FOOT * 0.5),
		Vector3(rect.size.x, WALL_FOOT, rect.size.y), foot)
	var bays := ceili(float(length) / WALL_BAY)
	var span := float(length) / bays
	for i in bays:
		var section := Node3D.new()
		section.set_meta(&"curtain", true)
		section.position = origin + axis * ((i + 0.5) * span - length * 0.5)
		add_child(section)
		var base := axis * span + across * width
		_wall_block(section, Vector3.UP * ((WALL_HIGH + WALL_FOOT) * 0.5),
			base + Vector3.UP * (WALL_HIGH - WALL_FOOT), wall)
		var start := COPING_LIP if i == 0 else 0.0
		var end := COPING_LIP if i == bays - 1 else 0.0
		var edge := across * (2.0 * COPING_LIP) + axis * (start + end)
		_wall_block(section, Vector3.UP * (WALL_HIGH + 0.08) + axis * ((end - start) * 0.5),
			base + edge + Vector3.UP * 0.24, top)


static func _wall_block(parent: Node3D, center: Vector3, extent: Vector3, surface: Material) -> void:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = extent
	part.mesh = shape
	part.material_override = surface
	part.position = center
	parent.add_child(part)


static func _add_quad_top(st: SurfaceTool, tile: Vector2i, levels: Vector4) -> void:
	var a := Vector3(tile.x, levels.x, tile.y)
	var b := Vector3(tile.x + 1, levels.y, tile.y)
	var c := Vector3(tile.x + 1, levels.z, tile.y + 1)
	var d := Vector3(tile.x, levels.w, tile.y + 1)
	for point: Vector3 in [a, b, c, a, c, d]:
		st.set_uv(Vector2(point.x, point.z) * 0.5)
		st.add_vertex(point)


static func _add_bank_wall(st: SurfaceTool, x: int, z: int, dir: Vector2i, y_bot: float, y_top: float) -> void:
	var fx := float(x)
	var fz := float(z)
	var p0: Vector3
	var p1: Vector3
	if dir == Vector2i.UP:
		p0 = Vector3(fx, y_top, fz); p1 = Vector3(fx + 1.0, y_top, fz)
	elif dir == Vector2i.DOWN:
		p0 = Vector3(fx + 1.0, y_top, fz + 1.0); p1 = Vector3(fx, y_top, fz + 1.0)
	elif dir == Vector2i.LEFT:
		p0 = Vector3(fx, y_top, fz + 1.0); p1 = Vector3(fx, y_top, fz)
	else:
		p0 = Vector3(fx + 1.0, y_top, fz); p1 = Vector3(fx + 1.0, y_top, fz + 1.0)
	var b0 := Vector3(p0.x, y_bot, p0.z)
	var b1 := Vector3(p1.x, y_bot, p1.z)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(1, 0)); st.add_vertex(p1)
	st.set_uv(Vector2(1, 0.5)); st.add_vertex(b1)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(1, 0.5)); st.add_vertex(b1)
	st.set_uv(Vector2(0, 0.5)); st.add_vertex(b0)
