extends RefCounted
## 北向、步长和脚底动画共用一份更新逻辑。调用方先完成碰撞和场景许可检查。
const Grid = preload("res://world/grid.gd")
const MAX_STEP := Grid.TILE * 0.25
const STRIDE := 39.0


static func face(view: Dictionary, target: Vector2) -> void:
	view.facing = Grid.facing(target - view.pos, view.facing)


static func move(view: Dictionary, next: Vector2) -> void:
	var offset: Vector2 = next - view.pos
	view.walking = not offset.is_zero_approx()
	if view.walking:
		view.stride = fposmod(view.stride + offset.length() / STRIDE, 1.0)
		view.facing = Grid.facing(offset, view.facing)
	view.pos = next
