extends RefCounted
## 同伴结对编排。二人各自工作，靠近时才有机会说完一来一回的闲话。

const Resident = preload("res://town/resident.gd")

var members: Array[Resident] = []
var winter: bool
var state: Dictionary
var grounds: Dictionary
var _prefix: String
var _pairs: Dictionary = {}


func _init(map_id: String, run: Dictionary, areas: Dictionary = {}) -> void:
	_prefix = "town_" + map_id + "_"
	state = run
	grounds = areas
	winter = run.get("currentSeason", "T0") == "T0"


func has(flag: String) -> bool:
	return state.get("worldFlags", {}).get(flag, false)


func pair(district: String, key: String, first: Resident, second: Resident,
		question: String, response: String) -> void:
	var a := _prefix + key + "_a"
	var b := _prefix + key + "_b"
	first.identify(a, district, b, question, true)
	second.identify(b, district, a, response, false)
	members.append(first)
	members.append(second)
	_pairs[key] = [first, second]


## 警情中不再闲聊，两人改为奔走呼告。结束后重建的是声口和神态，不移动人物。
func alarm(key: String, call_a: String, call_b: String, direct_a: String, direct_b: String,
		to_shelter: bool = false) -> void:
	quiet(key, call_a, call_b, direct_a, direct_b, to_shelter)
	for person: Resident in _pairs[key]:
		person.urgent = true


## 事后收拾、看护时仍不闲聊，但不用以警情的速度奔走、呼喊。
func quiet(key: String, call_a: String, call_b: String, direct_a: String, direct_b: String,
		to_shelter: bool = false) -> void:
	var first: Resident = _pairs[key][0]
	var second: Resident = _pairs[key][1]
	for person: Resident in [first, second]:
		person.urgent = false
		person.opens = false
		person.alternate = ""
	first.shelter = to_shelter
	second.shelter = to_shelter
	first.callout = call_a
	second.callout = call_b
	first.line = direct_a
	second.line = direct_b
