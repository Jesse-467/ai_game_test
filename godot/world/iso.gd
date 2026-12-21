@tool
extends RefCounted
## Game rules, NPC schedules and saves operate in an upright 40 px grid.
## Only this adapter knows the 112×50 diamond used by the illustrations.
const Grid = preload("res://world/grid.gd")
const ACROSS := Vector2(56.0, 25.0)
const DOWN := Vector2(-ACROSS.x, ACROSS.y)
const SLOPE := ACROSS.y / ACROSS.x
const BASIS := Transform2D(ACROSS / Grid.TILE, DOWN / Grid.TILE, Vector2.ZERO)
const ACTOR_HEIGHT := 71.0
## 正、右、背、左四行与 journey.png 的行序一致。
enum Facing { SOUTH, EAST, NORTH, WEST }


static func facing(screen_motion: Vector2, previous: int) -> int:
	if screen_motion.length_squared() < 0.00001:
		return previous
	if absf(screen_motion.x) > absf(screen_motion.y):
		return Facing.EAST if screen_motion.x > 0.0 else Facing.WEST
	return Facing.SOUTH if screen_motion.y > 0.0 else Facing.NORTH


static func project(point: Vector2) -> Vector2:
	return BASIS * point


static func unproject(point: Vector2) -> Vector2:
	var along := point.x / (ACROSS.x * 2.0)
	var across := point.y / (ACROSS.y * 2.0)
	return Vector2(along + across, across - along) * Grid.TILE


static func tile(x: float, y: float) -> Vector2:
	return ACROSS * x + DOWN * y


static func diamond(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([project(rect.position), project(Vector2(rect.end.x, rect.position.y)),
			project(rect.end), project(Vector2(rect.position.x, rect.end.y))])


static func screen_box(rect: Rect2) -> Rect2:
	var points := diamond(rect)
	return Rect2(points[3].x, points[0].y, points[1].x - points[3].x, points[2].y - points[0].y)
