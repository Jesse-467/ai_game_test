extends RefCounted
## height 是投影后的美术框高度，其余距离、步长与速度均以逻辑世界像素计。
## 食性影响低头时长和抬头间隔，步态由实际位移驱动，不用统一的计时器。

const BIRDS := ["chicken", "duck", "goose"]
const TRAITS := {
	"chicken": {
		"height": 29.0, "foot": 5.0, "pace": 34.0, "rush": 118.0, "stride": 22.0,
		"caution": 66.0, "wander": Vector2(28, 77), "dip": Vector2(0.10, 0.22),
		"pause": Vector2(0.33, 1.1), "reach": 0.62, "lift": 1.25
	},
	"duck": {
		"height": 31.0, "foot": 6.0, "pace": 30.0, "rush": 89.0, "stride": 25.0,
		"caution": 63.0, "wander": Vector2(42, 95), "dip": Vector2(0.17, 0.38),
		"pause": Vector2(0.55, 1.6), "reach": 0.85, "lift": 1.05
	},
	"goose": {
		"height": 38.0, "foot": 7.0, "pace": 35.0, "rush": 91.0, "stride": 30.0,
		"caution": 55.0, "wander": Vector2(48, 104), "dip": Vector2(0.23, 0.56),
		"pause": Vector2(0.68, 1.90), "reach": 0.72, "lift": 1.24
	},
	"goat": {
		"height": 55.0, "foot": 9.0, "pace": 31.0, "rush": 119.0, "stride": 38.0,
		"caution": 76.0, "wander": Vector2(48, 113), "dip": Vector2(0.55, 1.65),
		"pause": Vector2(0.75, 2.1), "reach": 0.47, "lift": 1.80
	},
	"ox": {
		"height": 84.0, "foot": 13.0, "pace": 21.0, "rush": 65.0, "stride": 53.0,
		"caution": 64.0, "wander": Vector2(43, 91), "dip": Vector2(1.25, 2.65),
		"pause": Vector2(1.05, 2.9), "reach": 0.23, "lift": 1.20
	},
	"horse": {
		"height": 94.0, "foot": 13.0, "pace": 39.0, "rush": 133.0, "stride": 58.0,
		"caution": 74.0, "wander": Vector2(62, 142), "dip": Vector2(0.68, 2.2),
		"pause": Vector2(0.84, 2.42), "reach": 0.42, "lift": 1.72
	},
	"donkey": {
		"height": 72.0, "foot": 11.0, "pace": 28.0, "rush": 91.0, "stride": 46.0,
		"caution": 62.0, "wander": Vector2(40, 105), "dip": Vector2(0.72, 1.85),
		"pause": Vector2(1.00, 2.40), "reach": 0.35, "lift": 1.46
	}
}


static func traits(id: String) -> Dictionary:
	return TRAITS["horse" if id == "white_horse" else id]


static func sample(rng: RandomNumberGenerator, interval: Vector2) -> float:
	return rng.randf_range(interval.x, interval.y)
