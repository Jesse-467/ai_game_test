@tool
extends "res://world/view3d/contraptions/ridge_piece.gd"
## 东崖高旗。帅字是缝在旗面上的深色笔画，随横杆、垂穗一起落下，也随实物受遮挡。
const JOINT := 0.739
const SPAR := 2.674
var _mast: Node3D
var _bar: Node3D
var _silk: Node3D
var _tails: Array[Node3D] = []
var _splinters: Node3D


func build_fixture() -> void:
	peak_height = 3.102
	duration = 1.045
	kit.drum(frame, Vector3.UP * 0.33, 0.304, 0.238, "bronze")
	kit.drum(frame, Vector3.UP * 0.519, 0.131, 0.442, "wood_dark")
	kit.band(frame, Vector3.UP * 0.619, 0.173, 0.057, "bronze")
	_splinters = pivot(frame, Vector3.UP * JOINT)
	kit.strip(_splinters, Vector3(-0.026, -0.04, 0), Vector3(-0.048, 0.139, 0), 0.043, "wood_warm")
	kit.strip(_splinters, Vector3(0.035, -0.04, 0), Vector3(0.064, 0.051, -0.008), 0.021, "wood_warm")
	_mast = pivot(frame)
	kit.drum(_mast, Vector3.UP * 0.5, 0.119, 1.0, "wood_dark")
	_bar = pivot(frame)
	kit.drum(_bar, Vector3.ZERO, 0.102, 0.971, "wood_warm", Vector3.FORWARD * PI * 0.5)
	kit.drum(_bar, Vector3.UP * 0.076, 0.129, 0.215, "bronze")
	kit.bead(_bar, Vector3.UP * 0.231, Vector3(0.159, 0.244, 0.159), "gold_trim")
	for x: float in [-0.392, 0.392]:
		kit.band(_bar, Vector3(x, 0, 0), 0.168, 0.045, "bronze", Vector3.FORWARD * PI * 0.5)
	_silk = pivot(_bar, Vector3(0, -0.034, 0.059))
	_fabric()


func _fabric() -> void:
	kit.box(_silk, Vector3(0, -0.543, 0), Vector3(0.758, 1.109, 0.018), "saffron")
	for x: float in [-0.349, 0.349]:
		kit.box(_silk, Vector3(x, -0.551, 0.008), Vector3(0.049, 1.121, 0.017), "banner_red")
	for y: float in [-0.075, -1.054]:
		kit.box(_silk, Vector3(0, y, 0.009), Vector3(0.667, 0.044, 0.014), "banner_red")
	# 左竖、长撇、巾部。沿旗面向外多留一层薄墨，避免斜视时撞面。
	_stroke(-0.241, -0.366, -0.241, -0.632)
	_stroke(-0.137, -0.213, -0.137, -0.661)
	_stroke(-0.137, -0.643, -0.233, -0.891)
	_stroke(-0.019, -0.405, -0.019, -0.758)
	_stroke(-0.019, -0.414, 0.236, -0.397)
	_stroke(0.225, -0.379, 0.212, -0.743)
	_stroke(0.223, -0.742, 0.159, -0.713)
	_stroke(0.104, -0.231, 0.094, -0.887)
	for i in 5:
		var tail := pivot(_silk, Vector3((i - 2) * 0.149, -1.093, 0))
		var length := 0.353 - 0.053 * (i % 3)
		kit.box(tail, Vector3(0, -length * 0.5, 0), Vector3(0.118, length, 0.022),
			"banner_red" if i in [0, 4] else "saffron")
		_tails.append(tail)


func _stroke(x1: float, y1: float, x2: float, y2: float) -> void:
	kit.strip(_silk, Vector3(x1, y1, 0.016), Vector3(x2, y2, 0.016), 0.046, "dark_ink")


func pose(progress: float, time: float) -> void:
	var gust := (1.0 - smoothstep(0.013, 0.52, progress)) if watch_active() else 0.0
	var cut := smoothstep(0.014, 0.247, progress)
	var fall := smoothstep(0.117, 0.808, progress)
	var rest := smoothstep(0.63, 0.986, progress)
	var impact := sin(PI * rest) * 0.061
	_splinters.visible = cut > 0.32
	# 折下的上半截顺着墩面滑落。长杆藏进褶子里，残木、旗布均收在石墩范围。
	var foot := Vector3(0.132 * cut, JOINT - 0.478 * fall, -0.293 * cut)
	_bar.position = Vector3(0.066 * cut, SPAR - 2.323 * fall + impact, 0.154 * fall)
	var axis := _bar.position - foot
	var aim := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_mast.transform = Transform3D(aim.scaled_local(Vector3(1, axis.length(), 1)), foot)
	_bar.rotation = Vector3(0.902 * fall, -0.127 * fall, -0.21 * sin(PI * fall) + 0.057 * rest)
	_silk.rotation.x = -0.087 + 0.084 * sin(4.894 * time) * gust + 0.579 * fall
	_silk.rotation.z = 0.051 * sin(5.176 * time + 1.056) * gust
	_silk.scale.y = 1.0 - 0.623 * fall
	for i in _tails.size():
		_tails[i].rotation.x = 0.147 * sin(7.036 * time + 0.973 * i) * gust + rest * 1.228
		_tails[i].rotation.z = sin(5.046 * time + 0.707 * i) * 0.179 * gust
