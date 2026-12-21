extends RefCounted
## 每位居民的职业行程和台词。动线使用地图格，实际行走交给地图的寻路器。

var id: String
var name: String
var title: String
var sprite: int
var places: Array[Vector2i] = []
var zone: String
var callout: String
var line: String
var companion: String
var exchange: String
var opens: bool
var urgent := false
var shelter := false
var alternate: String


func _init(who: String, role: String, look: int, schedule: Array,
		passing: String, direct: String, other: String = "") -> void:
	name = who
	title = role
	sprite = look
	places.assign(schedule)
	callout = passing
	alternate = other
	line = direct


func identify(key: String, district: String, peer: String, remark: String, first: bool) -> void:
	id = key
	zone = district
	companion = peer
	exchange = remark
	opens = first


func speed() -> float:
	match sprite:
		2, 13, 15, 19:
			return 42.0
		3, 4:
			return 82.0
		6, 10, 14, 16, 17, 18, 21:
			return 72.0
		_:
			return 56.0


func rest() -> float:
	match sprite:
		2, 7, 12, 13, 15, 19:
			return 6.0
		3, 4, 6, 14, 16, 18, 21:
			return 2.7
		_:
			return 4.3
