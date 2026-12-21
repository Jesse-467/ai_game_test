@tool
extends RefCounted
## 松下残局同一角的特写和现场共用交点，北为首行，西为首列。落子由剧情确认。
const SIZE := 9
const HOSHI := [Vector2i(2, 2), Vector2i(6, 2), Vector2i(2, 6), Vector2i(6, 6), Vector2i(4, 4)]
const DARK := [
	Vector2i(1,2), Vector2i(2,2), Vector2i(3,2), Vector2i(3,3), Vector2i(4,3),
	Vector2i(4,5), Vector2i(5,5), Vector2i(6,5), Vector2i(6,4),
	Vector2i(7,6), Vector2i(7,7), Vector2i(3,7)
]
const LIGHT := [
	Vector2i(1,3), Vector2i(2,3), Vector2i(3,4), Vector2i(3,5), Vector2i(4,6),
	Vector2i(5,6), Vector2i(5,3), Vector2i(6,3), Vector2i(7,4),
	Vector2i(2,5), Vector2i(2,6), Vector2i(6,7)
]
const LINK := Vector2i(4, 4)
