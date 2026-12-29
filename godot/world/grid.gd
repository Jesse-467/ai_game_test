@tool
extends RefCounted
## 世界坐标的唯一换算入口。剧情与规划按格，移动、镜头与存档按像素。
const TILE := 40
const SIZE := Vector2i(96, 72)
const EXTENT := SIZE * TILE
const BOUNDS := Rect2i(Vector2i.ZERO, SIZE)
const CENTER := Vector2.ONE * (TILE * 0.5)
## 图集行序和存档编码固定。正北为负 y，交互和行动层都不依赖摄像机投影。
enum Facing { SOUTH, EAST, NORTH, WEST }
const BEARINGS := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]


static func facing(motion: Vector2, previous: int) -> int:
	if motion.is_zero_approx():
		return previous
	if absf(motion.x) > absf(motion.y):
		return Facing.EAST if motion.x > 0.0 else Facing.WEST
	return Facing.SOUTH if motion.y > 0.0 else Facing.NORTH


## 斜向行走时贴近两轴的分界，浮点舍入和摇杆细微偏差不应使人物来回翻面。
## 只保留与当前运动同向、且仍接近主轴的上一朝向。转身与沿墙滑步仍立即响应。
static func steady_facing(motion: Vector2, previous: int) -> int:
	var main := maxf(absf(motion.x), absf(motion.y))
	if previous >= 0 and previous < BEARINGS.size() and motion.dot(BEARINGS[previous]) >= main * 0.90:
		return previous
	return facing(motion, previous)


static func cell(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE).floor())


static func middle(tile: Vector2i) -> Vector2:
	return Vector2(tile * TILE) + CENTER


static func at(x: int, y: int) -> Vector2:
	return middle(Vector2i(x, y))


static func index(tile: Vector2i) -> int:
	return tile.x + tile.y * SIZE.x


static func bounds(tiles: Rect2i) -> Rect2:
	return Rect2(tiles.position * TILE, tiles.size * TILE)
