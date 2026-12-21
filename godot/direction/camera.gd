extends RefCounted
## 相机绝对位置、变焦与冲击偏移分开记录，抖动结束不会积累位移。
## 适配 HD-2D CameraRig3D：沿逻辑脚点驱动 3D 镜头平移、变焦与抖动。

const Timeline = preload("res://direction/timeline.gd")
const FRAMING_LOGICAL := Vector2(0, 32)
var _rig
var _base := Vector2.ZERO
var _zoom_val := 1.08
var _pan := {}
var _zoom := {}
var _shakes: Array[Dictionary] = []


func take(rig) -> void:
	_rig = rig
	_rig.directed = true
	_base = rig.target_logical
	# 遭遇战与剧情演出统一拉至视角可调范围的正中 50%（与默认视角高度一致），不拉到最高或最低。
	_zoom_val = rig.DEFAULT_ZOOM
	_pan.clear()
	_zoom = {"from": rig.zoom.x, "to": rig.DEFAULT_ZOOM, "start": -1.0, "duration": 320.0}
	_shakes.clear()


func release() -> void:
	if is_instance_valid(_rig):
		_rig.clear_shake()
		_rig.directed = false
		_rig.release()
	_rig = null
	_shakes.clear()


func command(item: Dictionary, target: Vector2, now: float) -> void:
	match item.op:
		"camera_pan":
			var offset: Vector2 = item.get("offset", Vector2.ZERO)
			var logical_goal := target + offset + FRAMING_LOGICAL
			_pan = {"from": _base, "to": logical_goal,
				"start": now, "duration": item.durationMs}
		"camera_zoom":
			# 所有镜头共用同一高度，推近感由舞台演员和焦点移动承担。
			_zoom = {"from": _rig.zoom.x, "to": _rig.DEFAULT_ZOOM,
				"start": now, "duration": item.durationMs}
		"camera_shake", "camera_sway":
			var preset: Vector3 = Timeline.SHAKES.get(item.get("strength", "light"), Timeline.SHAKES.light)
			_shakes.append({"power": preset.x, "cycles": preset.z, "start": now, "duration": item.durationMs,
				"slow": item.op == "camera_sway"})


func advance(now: float) -> void:
	if not _rig:
		return
	if not _pan.is_empty():
		var p := _amount(_pan, now)
		_base = _pan["from"].lerp(_pan.to, p)
	if not _zoom.is_empty():
		if _zoom.start < 0.0:
			_zoom.start = now
		_zoom_val = lerpf(_zoom["from"], _zoom.to, _amount(_zoom, now))
	var jitter := Vector2.ZERO
	for i in range(_shakes.size() - 1, -1, -1):
		var effect := _shakes[i]
		var t: float = (now - effect.start) / maxf(1, effect.duration)
		if t >= 1:
			_shakes.remove_at(i)
			continue
		if effect.slow:
			jitter.x += 11.0 * sin(t * TAU * 1.5) * sin(t * PI)
		else:
			# 短促反冲，随后连续衰减。副轴错相，波谷也不会突然反向跳变。
			var wave: float = TAU * effect.cycles * t
			var x := cos(wave) * 0.91 + cos(wave * 0.5) * 0.09
			var y := sin(wave * 0.78 - 0.65) * 0.67 + sin(wave * 1.14) * 0.18
			var decay := (1.0 - smoothstep(0.16, 1.0, t)) * (1.0 - t * 0.26)
			jitter += Vector2(x, y) * effect.power * decay
	_rig.set_directed(_base, _zoom_val, jitter.limit_length(22.0))


static func _amount(track: Dictionary, now: float) -> float:
	return smoothstep(0.0, 1.0, clampf((now - track.start) / maxf(1, track.duration), 0, 1))
