extends RefCounted
## 由里程决定步相，速度改变时脚步疏密随之变化。低头和抬头各自计时。
const Species = preload("res://fauna/species.gd")
const Grid = preload("res://world/grid.gd")
const STEPS := [0, 1, 0, 3]

var _rng: RandomNumberGenerator
var _traits: Dictionary
var _stride: float
var _phase: float
var _breath: float
var _pulse: float
var _bird: bool
var _nose_down := false
var _bite_in := 0.0
var _turn_in := 0.0


func _init(id: String, rng: RandomNumberGenerator, size_factor: float) -> void:
	_rng = rng
	_traits = Species.traits(id)
	_bird = id in Species.BIRDS
	_stride = _traits.stride * size_factor * _rng.randf_range(0.94, 1.06)
	_phase = _rng.randf()
	_breath = _rng.randf_range(0.0, TAU)
	_pulse = _rng.randf_range(2.7, 4.3) if _bird else _rng.randf_range(1.7, 2.6)


func sample(view: Dictionary, delta: float, offset: Vector2, grazing: bool) -> void:
	_turn_in -= delta
	_breath = fposmod(_breath + delta * _pulse, TAU)
	view.moving = offset.length_squared() > 0.0001
	if view.moving:
		_walk(view, delta, offset)
	else:
		_rest(view, delta, grazing)


func face(view: Dictionary, offset: Vector2) -> void:
	var next := Grid.facing(offset, view.facing)
	if next == view.facing or _turn_in > 0.0:
		return
	# 斜着转弯时，先等新方向占优，避免因同群让步在相邻两排姿态之间闪动。
	var previous: Vector2 = Grid.BEARINGS[view.facing]
	var desired: Vector2 = Grid.BEARINGS[next]
	if offset.dot(desired - previous) < 0.10 * offset.length():
		return
	_turn_in = 0.12
	view.facing = next
	if next in [Grid.Facing.EAST, Grid.Facing.WEST]:
		view.left = next == Grid.Facing.WEST


func _walk(view: Dictionary, delta: float, offset: Vector2) -> void:
	face(view, offset)
	_nose_down = false
	_bite_in = 0.0
	var relative := offset.length() / maxf(delta * _traits.pace, 0.001)
	var running_stride := _stride * lerpf(1.0, 1.62, smoothstep(1.0, 2.65, relative))
	_phase = fposmod(_phase + offset.length() / running_stride, 1.0)
	view.frame = STEPS[floori(_phase * STEPS.size())]
	var pace := clampf(relative, 0.22, 1.4)
	var lift := 0.5 - 0.5 * cos(TAU * 2.0 * _phase)
	view.bob = _traits.lift * lift * pace


func _rest(view: Dictionary, delta: float, grazing: bool) -> void:
	if not grazing:
		_nose_down = false
		_bite_in = 0.0
	else:
		_bite_in -= delta
		if _bite_in <= 0.0:
			_nose_down = not _nose_down
			if _nose_down:
				_bite_in = Species.sample(_rng, _traits.dip)
			else:
				_bite_in = _rng.randf_range(0.09, 0.35) if _bird else _rng.randf_range(0.46, 1.18)
	view.frame = 2 if _nose_down else 0
	view.bob = (0.32 if _bird else 0.65) * sin(_breath) - (0.32 if _nose_down else 0.0)
