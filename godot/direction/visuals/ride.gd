extends RefCounted
## 陈留送别。骑者与马是同一套逐帧原画。只移动演出角色，不更改桥梁、存档或主角位置。
const Paint = preload("res://direction/visuals/actor_paint.gd")
const Escort = preload("res://art/escort_frames.gd")
const Grid = preload("res://world/grid.gd")
const NAV_START := 535.0
const NAV_TIME := 1440.0
const HEIGHT := 111.0

var start: Vector2
var finish: Vector2
var on_bridge: bool
var _at: float


func _init(world, now: float) -> void:
	_at = now
	var lead: Vector2 = world.hero.position
	var deck := Grid.bounds(world.district.grounds.deck)
	on_bridge = deck.grow(Grid.TILE * 2).has_point(lead)
	if on_bridge:
		var line := deck.get_center().y
		start = Vector2(maxf(lead.x + 1.52 * Grid.TILE, deck.position.x + Grid.TILE), line)
		finish = Vector2(deck.end.x + 1.25 * Grid.TILE, line)
	else:
		# 在上游被察觉时只见孟德挥别离去，不把人物和桥搬到同一张水面。
		start = world.navigation.stand(Grid.cell(lead) + Vector2i.RIGHT * 2)
		finish = start + Vector2.RIGHT * Grid.TILE * 6
	while not world.navigation.clear_segment(start, finish) and finish.x > start.x:
		finish.x = maxf(start.x, finish.x - Grid.TILE * 0.25)


func position(now: float) -> Vector2:
	var p := clampf((now - _at - NAV_START) / NAV_TIME, 0.0, 1.0)
	return start.lerp(finish, p * (0.42 + 0.58 * p))


func paint(canvas: Control, camera, art, now: float) -> void:
	var elapsed := now - _at
	var alpha := 1.0 - smoothstep(NAV_START + NAV_TIME * 0.79, NAV_START + NAV_TIME, elapsed)
	if alpha <= 0.0:
		return
	var spot := position(now)
	var moving := elapsed > NAV_START
	var stride := spot.distance_to(start) / (Grid.TILE * 2.91)
	var slot := 8 + posmod(floori(stride * 4.0), 4) if moving else 12 + clampi(floori(elapsed / 144.0), 0, 3)
	var frame: AtlasTexture = art.sheets.tile("cao_journey", slot)
	var support := Escort.support_y(frame, "cao_journey", slot)
	var scale: float = camera.actor_scale(spot)
	var size := HEIGHT * scale
	var contact: Vector2 = camera.project(spot)
	var lift := 0.045 * size * maxf(0, cos(stride * TAU)) if moving else 0.0
	Paint.shadow(canvas, contact, size * 0.76 * alpha)
	var rect := Rect2(contact - Vector2(size * 0.5, size * support + lift), Vector2.ONE * size)
	Paint.draw_image(canvas, frame, rect, false, Color(1.0, 1.0, 1.0, alpha))
