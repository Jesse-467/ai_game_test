extends Node2D
## Lighting, steam, tracks and weather accents are separate from collision.
const Grid = preload("res://world/grid.gd")
const Iso = preload("res://world/iso.gd")
const District = preload("res://world/district.gd")
const Library = preload("res://art/art_library.gd")

var view := Rect2()
var time := 0.0
var _land: District
var _state: Dictionary
var _glow: GradientTexture2D
var _art: Library


func configure(area: District, state: Dictionary, art: Library) -> void:
	_land = area
	_state = state
	_art = art
	_glow = GradientTexture2D.new()
	_glow.width = 160
	_glow.height = 160
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.gradient = Gradient.new()
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_glow.gradient.colors = PackedColorArray([Color("ffd47a99"), Color("ffae4f3c"), Color("ffa34200")])


func _draw() -> void:
	if not _land:
		return
	var flags: Dictionary = _state.worldFlags
	if _land.climate == "war_camp":
		if flags.get("FLAG_T1_NIGHT_ALERT", false) and not flags.get("FLAG_T1_BOSS_WON", false):
			draw_rect(view.grow(12), Color("07132d80"))
			_fog()
		elif not flags.get("FLAG_T1_ZHANGLIANG_DEFEATED", false):
			draw_rect(view.grow(8), Color("41233229"))
		if flags.get("FLAG_T1_GRANARY_FIRE", false) and not flags.get("FLAG_T1_MOHENG_JOINED", false):
			for x in [22, 25, 28]:
				_fire(Iso.project(Grid.at(x, 28)))
				smoke(Iso.project(Grid.at(x, 27)), Color("263039"), 2.2)
		if flags.get("FLAG_T1_SEARCH_BROTHER", false) and not flags.get("FLAG_T1_SIBLINGS_DONE", false):
			smoke(Iso.tile(13.85, 62.0), Color("f3efe3"), 1.3)
		if flags.get("FLAG_T1_NIGHT_ALERT", false) and not flags.get("FLAG_T1_BOSS_WON", false):
			_rites(flags)
	for light in _land.lights:
		var center := Iso.project(light)
		if view.grow(130).has_point(center):
			glow(center, 85 + 5 * sin(time * 5.5 + light.x))


func _rites(flags: Dictionary) -> void:
	var lamp := Iso.project(Grid.at(79, 21))
	if not flags.get("FLAG_T1_SABOTAGE_LAMP", false):
		glow(lamp + Vector2(0, -45), 115 + 12 * sin(time * 4))
	else:
		draw_texture_rect(_art.sheets.tile("traces", 4), Rect2(lamp - Vector2(37, 71), Vector2(74, 74)), false, Color("515571"))
	var incense := Iso.project(Grid.at(85, 15))
	if not flags.get("FLAG_T1_SABOTAGE_INCENSE", false):
		smoke(incense + Vector2(0, -31), Color("9037d2"), 1.75)
	else:
		smoke(incense + Vector2(0, -14), Color("fffff8"), 0.55)
	if flags.get("FLAG_T1_SABOTAGE_FLAG", false):
		draw_set_transform(Iso.project(Grid.at(91, 22)), 1.35)
		draw_texture_rect(_art.sheets.tile("traces", 6), Rect2(-78, -95, 98, 81), false, Color("8f8f9b"))
		draw_set_transform(Vector2.ZERO)
	for off in [Vector2(-122, -60), Vector2(-120, 49), Vector2(0, 74), Vector2(110, 38), Vector2(126, -63)]:
		var altar: Vector2 = Iso.project(Grid.at(82, 36)) + off
		glow(altar, 48 + 5 * sin(time * 5 + off.y))
		draw_set_transform(altar, 0.0, Vector2(1, 0.5))
		draw_arc(Vector2.ZERO, 29, 0, TAU, 16, Color("f7cb66ae"), 2)
		draw_set_transform(Vector2.ZERO)


func glow(at: Vector2, radius: float) -> void:
	draw_texture_rect(_glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)


func _fire(at: Vector2) -> void:
	if not view.grow(250).has_point(at):
		return
	glow(at, 110.0)
	for i in 32:
		var t := fposmod(time * 0.7 + i * 0.381, 1)
		var p := at + Vector2(sin(i * 17.0) * 42 + 9 * t, -t * 74)
		draw_rect(Rect2(p.round(), Vector2.ONE * (2 + (1 - t) * 7)), Color(1, 0.25 + t * 0.6, 0.1, 1.0 - t))


func smoke(at: Vector2, color: Color, factor: float = 1.0) -> void:
	if not view.grow(260).has_point(at):
		return
	for i in 23:
		var t := fposmod(time * 0.33 + i * 0.081, 1.0)
		var center := at + Vector2(t * 28 + sin(time * 2 + i) * 6, -t * 92) * factor
		draw_circle(center.round(), (3 + 13 * t) * factor, Color(color, (1 - t) * 0.28))


func _fog() -> void:
	for i in 16:
		var p := Iso.project(Grid.at(79 + i % 12, 8 + (i * 7) % 21))
		p.x += 58 * sin(time * 0.37 + i)
		if view.grow(200).has_point(p):
			draw_set_transform(p, 0, Vector2(1, 0.22))
			for r in [140, 110, 80]:
				draw_circle(Vector2.ZERO, r, Color("adc9d717"))
	draw_set_transform(Vector2.ZERO)
