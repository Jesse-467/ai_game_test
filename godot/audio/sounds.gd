extends Node
## 进程级声音入口。仅调整本游戏持有的播放器，静音不改写分轨音量。
const Context = preload("res://audio/score_context.gd")
const Bank = preload("res://audio/sample_bank.gd")
const Conductor = preload("res://audio/conductor.gd")
const Composition = preload("res://audio/composition.gd")
const Selection = preload("res://audio/music_map.gd")
const VOICES := 8
const CLOSE_VOICES := 3
const SPRING := "BGM_WAR_SPRING"
const SPRING_FADE := 0.34
const SCENE_INDEPENDENT := ["click", "arrayActivate", "victory", "levelUp"]
## 近处声音来自剧情已有的距离判定。此处只降低配乐，绝不另做一次相同的距离触发。
const FOREGROUND := {
	"grass_rustle": 0.27, "rock_fall": 0.25, "cabinet_search": 0.22,
	"guqin_distant": 0.13, "brook_distant": 0.12, "sword_distant": 0.23, "dog_bark": 0.21,
	"zhu_rally": 0.32, "thunder_rain": 0.42, "forest_tiger": 0.32
}

var muted := false:
	set(value):
		if muted == value:
			return
		muted = value
		if _music:
			_set_playback()
var _context := Context.new()
var _bank := Bank.new()
var _music: Conductor
var _voices: Array[AudioStreamPlayer] = []
var _near: Array[AudioStreamPlayer] = []
var _spring := AudioStreamPlayer.new()
var _spring_left := 0.0
var _song_gain := 1.0
var _cue_gain := 1.0
var _queued := {}
var _recent := {}


func _ready() -> void:
	_spring.name = "SpringScroll"
	add_child(_spring)
	for i in VOICES + CLOSE_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Cue%d" % i
		voice.volume_db = _db(_cue_gain)
		add_child(voice)
		if i < VOICES:
			_voices.append(voice)
		else:
			_near.append(voice)
	_music = Conductor.new(self, _bank, _context)
	_bank.warm_up()
	_set_playback()


func _exit_tree() -> void:
	_bank.shutdown()


func explore(state: Dictionary, location: Dictionary) -> void:
	if not _context.region.is_empty() and (_context.region.id != location.id or _context.season != state.currentSeason):
		# 已响的短声保留尾音，未开始的异地音效不跟过门。
		_discard_pending()
	if _music:
		_music.hold_entrance(0.0)
	_context.explore(state, location)
	_select()


func dialogue(step: Dictionary) -> void:
	var entering := not _context.lead_in.is_empty()
	_context.dialogue(step)
	if step.is_empty() and _music and not muted:
		# 连续的提问、举证和对白会先收起旧段再立刻打开新段。等接力完成再回地图曲。
		_music.hold_entrance(0.96 if entering else 0.0)
		return
	_select()


func battle(encounter_id: String, recon_count := -1) -> void:
	_discard_pending()
	_context.battle(encounter_id, recon_count)
	if encounter_id.is_empty() and _music:
		_music.defer_refresh()
		return
	_select()


func ending(ending_id: String) -> void:
	_discard_pending()
	_context.ending(ending_id)
	_select()


func reset_music() -> void:
	_context.reset()
	_clear_cues()
	if _music:
		_music.defer_refresh()
		_music.reset_mix()
	_select()


func _select() -> void:
	if _music and not muted:
		_music.refresh()


func set_mix(music: int, effects: int, silent: bool) -> void:
	_song_gain = clampf(music * 0.01, 0.0, 1.0)
	_cue_gain = clampf(effects * 0.01, 0.0, 1.0)
	for group in [_voices, _near]:
		for voice in group:
			voice.volume_db = _db(_cue_gain)
	if _spring.playing:
		_spring.volume_db = _db(_song_gain * (_spring_left / SPRING_FADE if _spring_left > 0.0 else 1.0))
	if is_zero_approx(_cue_gain):
		_queued.clear()
		_recent.clear()
	muted = silent


static func _db(gain: float) -> float:
	return linear_to_db(maxf(gain, 0.00001))


func _set_playback() -> void:
	if muted:
		_clear_cues()
		_music.stop()
		# 至多收尾静音前已提交的一项，随后不再逐帧轮询。
		set_process(_bank.busy())
	else:
		set_process(true)
		if _context.state.is_empty():
			_bank.prefetch("click", true)
			_bank.prefetch("arrayActivate", true)
		_select()


func _discard_pending(all := false) -> void:
	_bank.discard_requests(all)
	if all:
		_queued.clear()
		return
	if _spring.playing and _spring_left <= 0.0:
		_spring_left = SPRING_FADE
	for key in _queued.keys():
		if key in SCENE_INDEPENDENT:
			_bank.prefetch(key, true)
		else:
			_queued.erase(key)


func _clear_cues() -> void:
	_discard_pending(true)
	_recent.clear()
	_spring.stop()
	_spring_left = 0.0
	for group in [_voices, _near]:
		for voice in group:
			if is_instance_valid(voice):
				voice.stop()


func _process(delta: float) -> void:
	_bank.poll(not muted, not _context.state.is_empty())
	if muted:
		if not _bank.busy():
			set_process(false)
		return
	if not _queued.is_empty():
		_flush_cues()
	if _spring_left > 0.0:
		_spring_left = maxf(0.0, _spring_left - delta)
		if _spring_left <= 0.0:
			_spring.stop()
		else:
			_spring.volume_db = _db(_song_gain * _spring_left / SPRING_FADE)
	_music.advance(delta, _song_gain, _cue_gain)


func play(key: String) -> void:
	if muted or key.is_empty() or not _music:
		return
	if Composition.SONGS.has(key):
		_music.request_song(key)
		return
	if key == SPRING and _context.state.get("currentSeason", "") in Selection.TRAVEL:
		# T1 保留原短曲。后续转场卷轴按目的地循环，自然接入新一幕。
		_select()
		return
	if is_zero_approx(_song_gain if key == SPRING else _cue_gain):
		return
	if key == "gong":
		key = "SFX_ALARM_GONG"
	var sample := _bank.clip(key)
	if sample:
		_queued.erase(key)
		_play_clip(key, sample)
		return
	_bank.prefetch(key, true)
	# 首次触发尚在后台准备时，短时保留最后一次。超时则不在离开现场后迟发旧声。
	var limit := 1400 if key in FOREGROUND or key == SPRING else (180 if key == "click" else 450)
	_queued[key] = Time.get_ticks_msec() + limit


func _flush_cues() -> void:
	var now := Time.get_ticks_msec()
	for key in _queued.keys():
		if now > _queued[key]:
			_queued.erase(key)
			continue
		var clip := _bank.clip(key)
		if clip:
			_queued.erase(key)
			_play_clip(key, clip)


## 有空位时不截断长音。全部在响时才回收尾音最短的一路。
static func _choose_voice(group: Array[AudioStreamPlayer]) -> AudioStreamPlayer:
	var nearest := group[0]
	var shortest := INF
	for voice in group:
		if not voice.playing:
			return voice
		var tail := voice.stream.get_length() - voice.get_playback_position()
		if tail < shortest:
			shortest = tail
			nearest = voice
	return nearest


func _play_clip(key: String, clip: AudioStreamWAV) -> void:
	if key == SPRING:
		# 首幕原有短曲独占转场卷轴。提前落地就收尾，不把长达数秒的压低量带进交锋。
		if not _spring.playing:
			_spring.stream = clip
			_spring.volume_db = _db(_song_gain)
			_spring_left = 0.0
			_spring.play()
		return
	var now := Time.get_ticks_msec()
	if now < _recent.get(key, 0):
		return
	var voice: AudioStreamPlayer
	if key in FOREGROUND:
		for playing in _near:
			if playing.playing and playing.stream == clip:
				return
		_recent[key] = now + ceili(clip.get_length() * 1000)
		voice = _choose_voice(_near)
		_music.duck(FOREGROUND[key], clip.get_length())
	else:
		# 台词 cue 和导演可能在同一落点同时发声。保留多堆火依次燃起及连续按键。
		if key not in SCENE_INDEPENDENT and key != "beacon":
			_recent[key] = now + 90
		voice = _choose_voice(_voices)
		if key in ["victory", "levelUp"]:
			_music.duck(0.31, clip.get_length() + 0.14)
		elif key in ["SFX_ALARM_GONG", "SFX_EVIDENCE_BREAK", "SFX_THUNDER", "SFX_ALERT"]:
			_music.duck(0.43, minf(0.92, clip.get_length()))
	voice.stream = clip
	voice.play()
