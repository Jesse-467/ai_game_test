extends Control
## CutsceneDirector
## 每条对白产生一组同拍命令，所有并行轨道共用一个局部时钟。
## busy 只覆盖不可跳过的动作段；对白停留期间仍保留演员姿态与镜头。

const Metadata = preload("res://direction/metadata.gd")
const Timeline = preload("res://direction/timeline.gd")
const Cast = preload("res://direction/cast.gd")
const Layouts = preload("res://direction/layouts.gd")
const Lens = preload("res://direction/camera.gd")
const Storyboard = preload("res://direction/shots/storyboard.gd")
const Entrance = preload("res://direction/shots/entrance.gd")
const StageEffects = preload("res://direction/visuals/stage_effects.gd")
const Paint = preload("res://direction/visuals/pigment.gd")
const Wipe = preload("res://direction/visuals/ink_wipe.gd")
const AUDIO := {
	"actor_draw_weapon": "SFX_SWORD_DRAW", "actor_dash": "SFX_DASH", "formation": "SFX_FORMATION_ON",
	"slash_arc": "slash", "spear_thrust": "slash", "arrow_volley": "SFX_ARROW",
	"fire_pot": "SFX_FIRE_CRACKLE", "thunder_pillar": "SFX_THUNDER"
}

signal busy_changed

var busy := false
var _world
var _art
var _sound: Callable
var _lens := Lens.new()
var _stage: Cast
var _effects: StageEffects
var _queue: Array[Dictionary] = []
var _index := 0
var _time := 0.0
var _origin := 0.0
var _freeze := 0.0
var _hold_until := 0.0
var _animate_until := 0.0
var _last_cues := {}
var _transition := false
var _swapped := false
var _ready_callback: Callable
var _ink := Color.WHITE


func setup(world, art, sound: Callable) -> void:
	_world = world
	_art = art
	_sound = sound
	_effects = StageEffects.new()
	process_priority = -10
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	hide()


func set_flash_strength(strength: float) -> void:
	_effects.flash_strength = clampf(strength, 0.0, 1.0)


func beat(step: Dictionary) -> void:
	if _transition:
		return
	Metadata.extract(step)
	var company := Layouts.company_for(step, _world.direction_flags)
	var profile := Layouts.key_for(step, company)
	var ambient := Storyboard.ambient(step)
	if profile.is_empty() and (ambient or step.has("director")):
		profile = "local_" + str(step.get("id", ""))
	if profile.is_empty():
		clear_stage()
		return
	var fresh := _mount(profile, step.get("id", "player"), step.get("skin", ""), company, step.get("stage_cast", {}))
	_stage.cue_line(int(step.get("beat", 0)), _time)
	var track := Storyboard.plan(step, _world.direction_flags, fresh, not company.is_empty())
	if ambient:
		Storyboard.detail(track, step)
	_play(track)


func transition(encounter_id: String, ready: Callable) -> void:
	if _transition:
		return
	var profile := encounter_id if Layouts.has_stage(encounter_id) else "arena_test"
	var fresh := _mount(profile, "player")
	_transition = true
	_swapped = false
	_ready_callback = ready
	z_index = 100
	var track := Timeline.new()
	if fresh:
		track.pan(0, "center", 191)
	_ink = Paint.tone(Entrance.record(track, profile, _world.direction_flags))
	_play(track)


func _mount(profile: String, speaker: String, skin := "", company: Array[String] = [], styles: Dictionary = {}) -> bool:
	if _stage and _stage.profile == profile:
		_stage.speaker = speaker
		return false
	_drop_cast()
	_lens.take(_world.camera)
	_stage = Cast.new(_world, _art, profile, speaker, _time, skin, company, styles)
	return true


func _play(track: Timeline) -> void:
	_origin = _time
	_queue = track.sorted()
	_index = 0
	_hold_until = _origin + track.hold_ms
	for item in _queue:
		_hold_until = maxf(_hold_until, _origin + item.atMs)
		_animate_until = maxf(_animate_until, _origin + item.atMs + item.durationMs + 105.0)
	show()
	set_process(true)
	_set_busy(_transition or _hold_until > _time)
	_advance(0.0)


func _process(delta: float) -> void:
	var ms := delta * 1000.0
	# 等候下一句时，仍按显示节奏绘制演员与风中旗帜，已完成的演出指令不重放。
	if not busy and _time >= _animate_until and _effects.entries.is_empty():
		_time += ms
		queue_redraw()
		return
	if _freeze > 0.0:
		var consumed := minf(ms, _freeze)
		_freeze -= consumed
		ms -= consumed
		if _freeze > 0.0:
			return
		_world.direction_frozen = false
	_advance(ms)


func _advance(ms: float) -> void:
	var target := _time + ms
	while _index < _queue.size():
		var item := _queue[_index]
		var due: float = _origin + item.atMs
		if due > target:
			break
		_time = due
		_index += 1
		_dispatch(item)
		if _freeze > 0.0:
			target = _time
			break
	_time = target
	if _stage:
		_lens.advance(_time)
		_effects.advance(_time, _stage)
	if _transition:
		_cut()
	elif _time >= _hold_until and _freeze <= 0 and _index == _queue.size():
		_set_busy(false)
	queue_redraw()


func _dispatch(cmd: Dictionary) -> void:
	match cmd.op:
		"camera_pan", "camera_zoom", "camera_shake", "camera_sway":
			var aim := _stage.point(cmd.get("targetPos", cmd.actor), _time)
			_lens.command(cmd, aim, _time)
		"collapse":
			_world.stage_cue("T5_BRIDGE_FALL")
		"hitstop":
			_freeze = cmd.durationMs
			_world.direction_frozen = _freeze > 0
		"sound":
			_audio(cmd.key)
		"toggle":
			_stage.props[cmd.key] = cmd.enabled
		_:
			_stage.perform(cmd, _time)
			if cmd.op in ["actor_draw_weapon", "actor_attack_fx", "emote", "screen_flash", "spark_fx",
					"formation", "burst", "ambience", "prop", "caption"]:
				_effects.spawn(cmd, _stage, _time)
			if cmd.op == "emote" and cmd.get("symbol") == "!":
				_audio("SFX_ALERT")
			var cue: String = AUDIO.get(cmd.get("effect", cmd.op), "")
			_audio(cue)


func _audio(key: String) -> void:
	if key.is_empty() or not _sound.is_valid():
		return
	if _time - float(_last_cues.get(key, -1000.0)) < 102.0:
		return
	_last_cues[key] = _time
	_sound.call(key)


func _cut() -> void:
	var elapsed := _time - _origin
	var swap := Entrance.WIPE_START + Entrance.WIPE_LENGTH * 0.60
	if not _swapped and elapsed >= swap:
		# 即使低帧率跨过中点，也保证换场当帧有完整墨幕且回调只触发一次。
		_time = _origin + swap
		_swapped = true
		var ready := _ready_callback
		_ready_callback = Callable()
		_drop_cast()
		if ready.is_valid():
			ready.call()
	elif _swapped and elapsed >= Entrance.END:
		_transition = false
		clear_stage()


func _draw() -> void:
	if _stage:
		_effects.render(self, _world.camera, _art, _stage, _time)
	if _transition:
		var p := (_time - _origin - Entrance.WIPE_START) / Entrance.WIPE_LENGTH
		if p > 0:
			Wipe.render(self, clampf(p, 0.0, 1.0), _ink, _effects.flash_strength)


func _set_busy(value: bool) -> void:
	if busy == value:
		return
	busy = value
	busy_changed.emit()


func _drop_cast() -> void:
	if not _stage:
		return
	_stage = null
	_effects.entries.clear()
	_lens.release()
	_world.direction_hidden.clear()
	_world.direction_frozen = false
	_freeze = 0.0
	_last_cues.clear()


func clear_stage() -> void:
	if _transition:
		return
	_drop_cast()
	_queue.clear()
	_index = 0
	_animate_until = _time
	z_index = 0
	hide()
	set_process(false)
	_set_busy(false)
