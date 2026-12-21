@tool
extends "res://world/view3d/beacons/plume.gd"
## 火光根部只在原来占用的草垛内。烟向西北走，支线与战前档位不在此处计算。
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
var _flag := ""
var _second: MeshInstance3D
var _lamp: OmniLight3D


func ignite_on(paint: Palette, at: Vector3, site: String) -> void:
	_flag = Changshe.FIRE_SITES[site]
	var east := site == "t2_fire_east"
	build(paint, at, Kind.HAY, -1.53 if east else -1.0)
	_smoke = Color("615047")
	if east:
		_shape.y *= 1.19
		_second = paint.hearth(self, _phase + 2.39, 0.168)
		_second.position = Vector3(-0.241, 0.0, -0.218)
		_second.hide()
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ff9649")
	_lamp.omni_range = 8.2 if east else 5.67
	_lamp.omni_attenuation = 1.284
	_lamp.shadow_enabled = false
	_lamp.position = Vector3(-0.13, 1.04, -0.046)
	add_child(_lamp)


func _intensity(flags: Dictionary, _weather: String) -> float:
	if flags.get("FLAG_T2_BOCAI_DEFEATED", false) or not flags.get("FLAG_T2_ROAD_CLEAR", false):
		return 0.0
	return 1.0 if flags.get(_flag, false) else 0.0


func _refresh_fire() -> void:
	var pulse := 1.0 + 0.10 * sin(_step * 8.27) + 0.079 * cos(_step * 13.7)
	# 只有本次引燃时产生迸发。已经起火的存档直接显示持续火势。
	var burst := sin(PI * _flare) if _goal > 0.0 and _second else 0.0
	var height := _shape.z * (_flare + burst * 0.361) * pulse * _clarity
	_lamp.visible = _flare > 0.015
	_lamp.light_energy = (2.18 + burst + (0.9 if _second else 0.0)) * _flare * pulse
	_shape_flame(_fire, height, 1.32)
	if _second:
		_shape_flame(_second, height * (0.841 + 0.125 * sin(_step * 5.14)), 1.096)


static func _shape_flame(plane: MeshInstance3D, height: float, width: float) -> void:
	plane.visible = height > 0.04
	if not plane.visible:
		return
	plane.scale = Vector3(minf(width, height), height, 1.0)
	plane.position.y = height * 0.471
