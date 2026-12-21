extends RefCounted
## 演出围绕玩家与事发地点排位。只查询导航，不改主角碰撞体、不提交路径。
const Footing = preload("res://direction/footing.gd")
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const FILM_RADIUS := Footing.RADIUS

var player: Vector2
var enemy: Vector2
var center: Vector2
var face: Vector2
var across: Vector2
var _footing: Footing


func _init(hero: Vector2, anchor: Vector2, land: Navigation) -> void:
	_footing = Footing.new(hero, land)
	player = hero
	var bearing := hero.direction_to(anchor)
	if bearing.is_zero_approx():
		bearing = Vector2.RIGHT
	var distance := clampf(hero.distance_to(anchor), Grid.TILE * 1.9, Grid.TILE * 3.7)
	enemy = take(hero + bearing * distance)
	center = player.lerp(enemy, 0.5)
	face = player.direction_to(enemy)
	across = face.rotated(PI * 0.5)
	if across.y < 0.0:
		across *= -1.0


func ally() -> Vector2:
	return take(player - (across * 1.35 + face * 0.54) * Grid.TILE)


func wing(front: bool) -> Vector2:
	var sign_y := 1.0 if front else -1.0
	return take(enemy + (across * 1.39 * sign_y + face * 0.55) * Grid.TILE)


func take(preferred: Vector2) -> Vector2:
	return _footing.take(preferred)
