@tool
extends Node2D
## One indexed terrain layer for the whole district. Architecture and actors
## are drawn in screen space, so their vertical edges stay upright.
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Iso = preload("res://world/iso.gd")
const Woodwork = preload("res://world/view/woodwork.gd")
const Scenery = preload("res://world/view/scenery.gd")
const Library = preload("res://art/art_library.gd")
const TERRAIN_SHADER := preload("res://world/view/surfaces.gdshader")
const S = District.Surface
const MARGIN := 18
var _area: District
var _art: Library
var _terrain: Sprite2D


func configure(area: District, art: Library) -> void:
	_area = area
	_art = art
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _terrain:
		_terrain = Sprite2D.new()
		_terrain.show_behind_parent = true
		_terrain.centered = false
		add_child(_terrain)
	var image := Image.create_from_data(Grid.SIZE.x, Grid.SIZE.y, false, Image.FORMAT_R8, area.ground)
	var surface := ShaderMaterial.new()
	surface.shader = TERRAIN_SHADER
	surface.set_shader_parameter("land", ImageTexture.create_from_image(image))
	surface.set_shader_parameter("region_size", Vector2(Grid.SIZE))
	surface.set_shader_parameter("gutter", float(MARGIN))
	surface.set_shader_parameter("biome", S.SNOW if area.winter else (S.EARTH if area.climate == "war_camp" else S.GRASS))
	_terrain.material = surface
	_terrain.texture = art.sheets.image("terrain")
	var scale_by := (Vector2(Grid.SIZE) + Vector2.ONE * MARGIN * 2) * Grid.TILE / _terrain.texture.get_size()
	var offset := -Vector2.ONE * (Grid.TILE * MARGIN)
	_terrain.transform = Iso.BASIS * Transform2D(Vector2(scale_by.x, 0), Vector2(0, scale_by.y), offset)
	queue_redraw()


func _draw() -> void:
	if not _area:
		return
	for wall in _area.walls:
		_rampart(Grid.bounds(wall))
	for bridge in _area.bridges:
		Woodwork.bridge(self, Grid.bounds(bridge))
	if _area.id == "zhuojun_inn" and Engine.is_editor_hint():
		for item in _area.objects:
			if item.behind_room:
				Scenery.render(self, item, _art)


func _rampart(rect: Rect2) -> void:
	var top := Iso.diamond(rect)
	var depth := Vector2(0, 65)
	var bricks := Color("625758") if not _area.winter else Color("484455")
	for i in [1, 2]:
		var a := top[i]
		var b := top[i+1]
		var face := PackedVector2Array([a, b, b - depth, a - depth])
		draw_colored_polygon(face, bricks if i == 1 else bricks.lightened(0.16))
		for j in [0.15, 0.4, 0.64, 0.87]:
			draw_line(a - j * depth, b - j * depth, Color("271e2390"), 2.0)
	for i in top.size():
		top[i] -= depth
	draw_colored_polygon(top, bricks.lightened(0.35))
	draw_polyline(top, Color("2a2431"), 3)
	var n := maxi(2, ceili(maxf(rect.size.x, rect.size.y) / Grid.TILE))
	var corner := 1 if rect.size.x > rect.size.y else 3
	for i in n:
		var at := top[0].lerp(top[corner], float(i) / n)
		var next := top[0].lerp(top[corner], (i + 0.57) / n)
		draw_line(at, next, Color("302936"), 20.0)
		draw_line(at + Vector2(0, -8), next + Vector2(0, -8), bricks.lightened(0.27), 14)
		draw_line(at + Vector2(0, -14), next + Vector2(0, -14), Color("cddbf9") if _area.winter else Color("cdab87"), 7)
