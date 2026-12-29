extends RefCounted
## 每一席保有自身乐句相位、环境循环和有限数量的音符。换曲只轮换两席，旧席保留衰减中的尾音。
const Composition = preload("res://audio/composition.gd")
const Bank = preload("res://audio/sample_bank.gd")
const Instruments = preload("res://audio/instruments.gd")
const VOICES := 20
const MUSIC_TRIM := 0.40
const AIR_TRIM := 0.72
const MIN_GAIN := 0.00005

var piece: Composition
var weight := 0.0
var selected := false
var _bank: Bank
var _players: Array[AudioStreamPlayer] = []
var _velocity := PackedFloat32Array()
var _tails := PackedFloat32Array()
var _bed: AudioStreamPlayer
var _time := 0.0
var _last_tick := -1
var _index := 0
var _mix := 0.0
var _air_mix := 0.0
var _fade := 1.0
var intensity := 1.0


func _init(parent: Node, bank: Bank, label: String) -> void:
	_bank = bank
	_velocity.resize(VOICES)
	_tails.resize(VOICES)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.name = label + "Part%d" % i
		parent.add_child(player)
		_players.append(player)
	_bed = AudioStreamPlayer.new()
	_bed.name = label + "Air"
	parent.add_child(_bed)


func start(song: Composition, seconds: float, air_level: float) -> void:
	if piece != song:
		stop()
		piece = song
		if not piece.air.is_empty():
			var sample := _bank.clip(piece.air)
			if sample:
				_bed.stream = sample
				_bed.volume_db = -84.0
				_bed.play()
	intensity = air_level
	selected = true
	_fade = seconds


func release(seconds: float) -> void:
	selected = false
	_fade = seconds


func stop() -> void:
	for player in _players:
		player.stop()
	_bed.stop()
	piece = null
	selected = false
	weight = 0.0
	_mix = 0.0
	_air_mix = 0.0
	_time = 0.0
	_index = 0
	_last_tick = -1


func advance(delta: float, mix: float, current: String, music: float, effects: float) -> void:
	if not piece:
		return
	weight = move_toward(weight, 1.0 if selected else 0.0, delta / _fade)
	if weight == 0.0 and not selected:
		stop()
		return
	var audible := selected and current == piece.key
	var gain := sin(weight * PI * 0.5) * mix
	var notes := MUSIC_TRIM * gain * music
	if not audible:
		notes = minf(notes, _mix)
	if not is_equal_approx(_mix, notes):
		_mix = notes
		for i in _players.size():
			if _players[i].playing:
				_players[i].volume_db = _db(_mix * _velocity[i])
	var ambience := AIR_TRIM * gain * intensity * piece.air_gain * effects
	if not audible:
		ambience = minf(ambience, _air_mix)
	if not is_equal_approx(_air_mix, ambience) and _bed.playing:
		_air_mix = ambience
		_bed.volume_db = _db(_air_mix)
	# 挂载场景偶尔跨过一个拍点，新曲仍由第一个音符开始。
	if _last_tick >= 0:
		_time += delta
	var tick := floori(_time / piece.tick_seconds)
	if tick <= _last_tick:
		return
	# 失焦或重载后跳过已经过去的拍子，不能一帧把积下的鼓点全补出来。
	_last_tick = tick
	# 旧席只衰减已经发声的余韵。新曲尚在等样本，也不能让旧曲再敲一记鼓。
	if audible and _mix > MIN_GAIN:
		piece.play_tick(tick, _strike)


func _strike(voice: String, pitch: int, velocity: float) -> void:
	if voice == "qin":
		if pitch < 37:
			pitch += 12
		if pitch >= 57:
			voice = "qin_high"
	var sample := _bank.clip(voice)
	if not sample:
		return
	var slot := _free_voice()
	var player := _players[slot]
	player.stream = sample
	_velocity[slot] = velocity
	player.volume_db = _db(_mix * velocity)
	player.pitch_scale = Instruments.transpose(voice, pitch)
	_tails[slot] = _time + sample.get_length() / player.pitch_scale
	player.play()


func _free_voice() -> int:
	var ending := _index
	for step in VOICES:
		var n := (_index + step) % VOICES
		if not _players[n].playing:
			_index = (n + 1) % VOICES
			return n
		if _tails[n] < _tails[ending]:
			ending = n
	# 扫弦密集时只回收即将自然结束的尾音，保留尚有余韵的低琴。
	_index = (ending + 1) % VOICES
	return ending


static func _db(level: float) -> float:
	return linear_to_db(maxf(MIN_GAIN, level))
