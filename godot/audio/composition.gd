extends RefCounted
## 每首依次为每分钟拍数、主音 MIDI、调式、主奏、旋律、鼓法、应答、环境与环境音量。
## 音色只渲染一次。乐句按拍触发这些短样本，不提前渲染长篇乐曲。
const Melodies = preload("res://audio/melodies.gd")
const SONGS := {
	"BGM_SPRING_OMINOUS": [63, 55, "yu", "zheng", "spring", "quiet", "thunder", "wind", 0.38],
	"BGM_HEROIC_CLASH": [112, 57, "zhi", "zheng", "ford", "duel", "iron", "water", 0.29],
	"BGM_BOSS_ZHANGLIANG": [120, 50, "jue", "zhu", "storm", "army", "thunder", "wind", 0.45],
	"BGM_OPEN_ROAD": [74, 55, "gong", "qin", "road", "walk", "xiao", "wind", 0.30],
	"BGM_WIND_FIRE_SNEAK": [72, 50, "shang", "qin", "hay", "sneak", "wood", "wind", 0.60],
	"BGM_CHANGSHE_FIRE": [126, 55, "shang", "zheng", "fire", "army", "iron", "embers", 0.46],
	"BGM_RAIN_CONFESSION": [51, 53, "yu", "qin", "grief", "quiet", "xiao", "rain", 0.67],
	"BGM_ACADEMY": [61, 57, "gong", "qin", "scroll", "quiet", "bell", "", 0.0],
	"BGM_MARKET": [84, 55, "zhi", "zheng", "street", "walk", "xiao", "", 0.0],
	"BGM_SECRET_PATH": [63, 50, "jue", "qin", "pit", "sneak", "grind", "wind", 0.21],
	"BGM_BOSS_YINGCHUAN": [138, 55, "jue", "zheng", "judge", "iron", "grind", "", 0.0],
	"BGM_TIGER_GORGE": [107, 50, "shang", "zhu", "tiger", "heavy", "wood", "water", 0.31],
	"BGM_POST_ROAD": [66, 52, "yu", "qin", "post", "quiet", "thunder", "rain", 0.51],
	"BGM_INTERCEPT": [113, 52, "yu", "zheng", "post", "march", "iron", "rain", 0.40],
	"BGM_MERCY": [69, 53, "shang", "qin", "mercy", "walk", "xiao", "wind", 0.26],
	"BGM_MUSTER": [87, 50, "zhi", "zhu", "march", "walk", "wood", "wind", 0.31],
	"BGM_REUNION": [60, 55, "zhi", "qin", "oath", "quiet", "xiao", "", 0.0],
	"BGM_NIGHT_PATROL": [82, 52, "yu", "zhu", "tread", "sneak", "bell", "wind", 0.35],
	"BGM_CAVALRY": [126, 52, "shang", "zhu", "cavalry", "march", "iron", "wind", 0.32],
	"BGM_RED_HARE": [135, 50, "yu", "zheng", "scarlet", "heavy", "iron", "wind", 0.51],
	"BGM_BURNING_CAPITAL": [57, 53, "jue", "qin", "ashes", "quiet", "iron", "embers", 0.58],
	"BGM_DUEL": [116, 57, "shang", "zheng", "sword", "duel", "zhu", "", 0.0],
	"BGM_RESCUE": [110, 55, "yu", "zheng", "mercy", "march", "xiao", "", 0.0],
	"BGM_FORT": [118, 50, "zhi", "zhu", "march", "army", "iron", "wind", 0.30],
	"BGM_HEAVY_GUARD": [99, 50, "shang", "zhu", "tread", "heavy", "grind", "", 0.0],
	"BGM_ESCAPE": [132, 55, "yu", "zheng", "shadow", "march", "wood", "", 0.0],
	"BGM_PEIWUJIU": [122, 52, "jue", "zheng", "shadow", "iron", "bell", "", 0.0],
	"BGM_MEIWU_FINALE": [140, 52, "jue", "zheng", "last", "iron", "grind", "", 0.0],
	"BGM_VERMILION_GATE": [116, 55, "zhi", "zhu", "gate", "army", "zheng", "embers", 0.38],
	"BGM_BROKEN_SWORD": [104, 57, "yu", "qin", "sword", "duel", "iron", "water", 0.41],
	"BGM_TAISHAN": [91, 48, "zhi", "zhu", "stone", "heavy", "qin", "wind", 0.26],
	"BGM_IMPERIAL_CLINIC": [118, 59, "shang", "zheng", "needle", "sneak", "bell", "", 0.0],
	"BGM_YISHUI_PATH": [68, 55, "gong", "zhu", "zither", "quiet", "qin", "wind", 0.19],
	"BGM_JINGKE_PAVILION": [105, 55, "gong", "zhu", "zither", "duel", "zheng", "wind", 0.26],
	"BGM_TAIJI": [76, 55, "zhi", "qin", "cloud", "walk", "xiao", "water", 0.25],
	"BGM_SWORD_TOMB": [102, 52, "yu", "zheng", "echo", "sneak", "iron", "wind", 0.30],
	"BGM_HAN_VAULT": [113, 50, "gong", "zhu", "banner", "iron", "bell", "", 0.0],
	"BGM_END_GUHONG": [78, 55, "gong", "zheng", "guhong", "walk", "xiao", "wind", 0.18],
	"BGM_END_QINGNANG": [56, 57, "zhi", "qin", "qingnang", "quiet", "xiao", "water", 0.18],
	"BGM_END_QUNXIONG": [96, 55, "shang", "zhu", "qunxiong", "march", "zheng", "wind", 0.24],
	"BGM_END_CANYANG": [49, 48, "jue", "qin", "canyang", "quiet", "bell", "embers", 0.29]
}
const DRUMS := {
	"quiet": {},
	"walk": {0:"d", 6:"w", 12:"w"},
	"sneak": {0:"d", 7:"w", 10:"d", 14:"w"},
	"duel": {0:"D", 4:"w", 6:"d", 10:"D", 12:"w"},
	"march": {0:"D", 3:"d", 6:"w", 8:"D", 11:"d", 14:"w"},
	"heavy": {0:"D", 2:"d", 7:"w", 8:"D", 12:"d", 13:"d"},
	"army": {0:"D", 3:"w", 4:"d", 7:"d", 8:"D", 10:"w", 12:"D", 15:"w"},
	"iron": {0:"D", 2:"d", 6:"w", 8:"D", 9:"w", 11:"d", 14:"D"}
}
const BASS := [0, -2, -1, 0, -3, -1, -2, 0]
const BEATS := 16
const BARS := 16

var key: String
var tick_seconds: float
var air: String
var air_gain: float
var _root: int
var _mode: String
var _lead: String
var _lines: Array[String]
var _rhythm: String
var _reply: String
var _quick := false


func _init(id: String) -> void:
	key = id
	var spec: Array = SONGS[id]
	tick_seconds = 15.0 / float(spec[0])
	_root = spec[1]
	_mode = spec[2]
	_lead = spec[3]
	_lines = Melodies.prepare(spec[4])
	_rhythm = spec[5]
	_reply = spec[6]
	air = spec[7]
	air_gain = spec[8]
	_quick = _rhythm in ["duel", "march", "heavy", "army", "iron"]


func needed() -> PackedStringArray:
	var list := PackedStringArray(["qin", _lead])
	for voice in [_reply, air, "qin_high", "wood", "drum"]:
		if voice.is_empty() or (voice in ["wood", "drum"] and _rhythm == "quiet"):
			continue
		if voice not in list:
			list.append(voice)
	return list


## 一拍细分四份。第一遍交代旋律，第二遍加回声、扫弦与收句鼓花。
func play_tick(tick: int, strike: Callable) -> void:
	var bar := floori(float(tick) / BEATS) % BARS
	var offset := tick % BEATS
	var bass: int = BASS[bar % BASS.size()]
	if offset == 0 or (offset == 10 and _quick):
		var degree := bass - 5 if offset == 0 else bass - 2
		strike.call("qin", _pitch(degree), 0.43 if offset == 0 else 0.26)
	if offset == 8 and bar % 2 == 0 and _rhythm != "quiet":
		strike.call("qin", _pitch(bass + 2), 0.26)
	_percussion(bar, offset, strike)
	_melody(bar, offset, strike)
	_answer(bar, offset, bass, strike)


func _pitch(degree: int) -> int:
	return Melodies.pitch(_root, _mode, degree)


func _melody(bar: int, offset: int, strike: Callable) -> void:
	var phrase: String = _lines[floori(bar / 4.0) % 2]
	var i := (bar % 4) * 8 + floori(offset * 0.5)
	var token := phrase.substr(i, 1)
	if token.is_empty() or token == ".":
		return
	var degree := int(token)
	var velocity := 0.70 if offset % 8 == 0 else 0.53
	velocity += 0.06 * sin(bar * 3.8 + offset * 2.03)
	if offset % 2 == 0:
		if bar >= 8 and offset == 0:
			strike.call("qin", _pitch(degree - 5), 0.24)
		strike.call(_lead, _pitch(degree), velocity)
	elif _lead == "zheng" and _quick and (bar + offset) % 5 == 0:
		strike.call("zheng", _pitch(degree + 1), 0.27)


func _percussion(bar: int, offset: int, strike: Callable) -> void:
	var stroke: String = DRUMS[_rhythm].get(offset, "")
	match stroke:
		"D": strike.call("drum", -1, 0.66 if offset == 0 else 0.49)
		"d": strike.call("drum", -1, 0.25 if not _quick else 0.36)
		"w": strike.call("wood", -1, 0.22 if not _quick else 0.32)
	if _quick and bar % 4 == 3 and offset in [12, 13, 14, 15] and stroke.is_empty():
		strike.call("drum", -1, 0.28 + 0.05 * (offset - 12))


func _answer(bar: int, offset: int, bass: int, strike: Callable) -> void:
	if key == "BGM_SPRING_OMINOUS" and bar == 1 and offset == 0:
		strike.call("thunder", -1, 0.35)
		return
	if _reply in ["iron", "grind", "thunder", "bell", "wood"]:
		var interval := 2 if _quick else 4
		if bar % interval == interval - 1 and offset == 8:
			var note := _pitch(8) if _reply == "bell" else -1
			strike.call(_reply, note, 0.52 if _quick else 0.36)
		return
	if _reply == "xiao":
		if offset == 4 and bar % 2 == 1:
			strike.call("xiao", _pitch(6 + bass), 0.41 if bar < 8 else 0.50)
		return
	if bar % 4 in [1, 3] and offset in [4, 10, 12]:
		var answer := 4 + bass + (1 if offset == 10 else 0)
		strike.call(_reply, _pitch(answer), 0.38)
