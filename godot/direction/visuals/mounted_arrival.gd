extends RefCounted
## 骑都尉和陷阵营统领各用一组八帧。实景落脚点由排位层给出，短途来路只读通行面。
const Paint = preload("res://direction/visuals/actor_paint.gd")
const Cast = preload("res://art/chapter_cast.gd")
const Footing = preload("res://direction/footing.gd")
const Grid = preload("res://world/grid.gd")
const Actor = preload("res://direction/actor.gd")
const PROFILES := {"T2_MEET_CAO": "cao_cao_t2", "T7_REPLY": "gao_shun_ally"}
const ATLAS := "rein_and_saddle"
const HEIGHT := 102.0

var rider: Actor
var _start: Vector2
var _stop: Vector2
var _at: float
var _halt: float
var _off := INF
var _release: float
var _frames: Array[Texture2D] = []
var _flip: bool


func _init(world, art, actors: Dictionary, profile: String, now: float) -> void:
	var reinforcement := profile == "T7_REPLY"
	rider = actors[PROFILES[profile]]
	for i in 8:
		_frames.append(art.sheets.tile(ATLAS, i + (8 if reinforcement else 0)))
	_at = now
	_halt = 247.0 if reinforcement else 416.0
	_release = 365.0 if reinforcement else 592.0
	if reinforcement:
		_off = now + _halt
	_stop = rider.pos
	var others := PackedVector2Array()
	for actor: Actor in actors.values():
		if actor != rider:
			others.append(actor.pos)
	var side := Vector2.LEFT if rider.pos.x <= world.hero.position.x else Vector2.RIGHT
	_flip = side.x > 0.0
	var span := 2.08 if reinforcement else 2.81
	_start = Footing.approach(world.navigation, _stop, _stop + side * span * Grid.TILE, others, span, 0.0)


func line(beat: int, now: float) -> void:
	if is_inf(_off) and beat >= 2:
		_off = now


## 画完离鞍的最后一帧后，将正身交回 Actor。空鞍留在身后，逐步隐去。
func paint(canvas: Control, camera, now: float) -> bool:
	var approach := clampf((now - _at) / _halt, 0.0, 1.0)
	var foot := _start.lerp(_stop, 1.0 - pow(1.0 - approach, 1.58))
	var release := (now - _off) / _release
	var pose := 3
	var alpha := 1.0
	var airborne := 0.0
	if release >= 1.0:
		var leaving := smoothstep(0.0, 535.0, now - _off - _release)
		if leaving >= 1.0:
			return false
		pose = 7
		foot = _stop.lerp(_start, minf(0.28, leaving * 0.36))
		alpha = 1.0 - leaving
	elif release >= 0.0:
		pose = 2 if release < 0.1 else (5 if release < 0.56 else 6)
	elif approach < 1.0:
		pose = 2 if approach > 0.70 else floori(approach * 4.0) % 2
		airborne = maxf(0.0, sin(TAU * approach)) * 3.6
	elif fposmod(now - _at - _halt, 2_800.0) < 832:
		pose = 4
	var texture := _frames[pose]
	var pivot := Cast.pivot(rider.art_id, texture, false)
	var scale: float = camera.actor_scale(foot)
	var point: Vector2 = camera.project(foot)
	var size := Vector2(texture.get_width() / float(texture.get_height()), 1.0) * HEIGHT * scale
	var anchor := Vector2(1.0 - pivot.x if _flip else pivot.x, pivot.y)
	var corner := point - size * anchor + Vector2.UP * airborne * scale
	Paint.shadow(canvas, point, size.x * 0.69 * alpha)
	Paint.draw_image(canvas, texture, Rect2(corner, size), _flip, Color(1, 1, 1, alpha))
	return release < 1.0
