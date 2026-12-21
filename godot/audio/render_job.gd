extends RefCounted
## 一个任务只处理一段声音。后台只写自己的 PackedByteArray，不读场景树或共享播放器。
const Clips = preload("res://audio/clips.gd")
const Instruments = preload("res://audio/instruments.gd")
const Air = preload("res://audio/airbeds.gd")

var key: String
var _music := false
var _looped := false
var _pcm := PackedByteArray()


func _init(id: String) -> void:
	key = id
	_looped = key in Air.NAMES
	_music = _looped or Instruments.VOICES.has(key)


func render() -> void:
	_pcm = Instruments.render(key) if _music else Clips.render(key)


## 仅主线程在完成通知后包装音频资源。
func stream() -> AudioStreamWAV:
	if _pcm.is_empty():
		return null
	var sound := AudioStreamWAV.new()
	sound.mix_rate = Instruments.RATE if _music else Clips.RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.stereo = _music
	sound.data = _pcm
	if _looped:
		sound.loop_begin = 0
		sound.loop_end = Air.LOOP_FRAMES
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return sound
