extends RefCounted
## 一次只投递一个任务，避免标题加载与切图同时占满所有工作线程。
## 首个需要的音效优先于当前乐器，其余素材在空闲时预制。
const Job = preload("res://audio/render_job.gd")
const Score = preload("res://audio/score.gd")
const Instruments = preload("res://audio/instruments.gd")
const Air = preload("res://audio/airbeds.gd")
const OPENING := ["click", "arrayActivate", "SFX_FIRE_CRACKLE", "slash", "heal", "heavyHit",
	"arrayBreak", "victory", "levelUp", "qin", "qin_high", "zheng", "drum", "wood", "wind"]
const FAMILIAR := ["grass_rustle", "rock_fall", "cabinet_search", "guqin_distant", "brook_distant",
	"thunder_rain", "forest_tiger", "distant_hoof", "gate_chain", "beacon", "BGM_WAR_SPRING"]

var _cache: Dictionary = {}
var _queue: Array[String] = []
var _music: Array[String] = []
var _priority: Array[String] = []
var _worker: Job
var _ticket := -1
var _blocked := {}
var _prepared := false


func warm_up() -> void:
	if _prepared:
		return
	_prepared = true
	for group in [OPENING, Score.NOTES.keys(), FAMILIAR, Instruments.VOICES.keys(), Air.NAMES]:
		for key in group:
			if key not in _queue:
				_queue.append(key)


func discard_requests(include_music: bool) -> void:
	# 跨场短声失效。同曲从对白接入交锋时，尚在等候的乐器应继续优先制作。
	_priority.clear()
	if include_music:
		_music.clear()


func busy() -> bool:
	return _ticket >= 0


func clip(key: String) -> AudioStreamWAV:
	return _cache.get(key)


func resolved(key: String) -> bool:
	return _cache.has(key) or _blocked.has(key)


func prioritize_song(instruments: PackedStringArray) -> void:
	# 切区时尚未开工的旧乐器退回常规预制队列，让新曲所需的音色先到。
	_music.clear()
	for voice in instruments:
		prefetch(voice)


func prefetch(key: String, immediate := false) -> void:
	if key.is_empty() or _cache.has(key) or _blocked.has(key):
		return
	if (_worker and _worker.key == key) or key in _priority:
		return
	if immediate:
		_music.erase(key)
		_priority.append(key)
	elif key not in _music:
		_music.append(key)


func poll(enabled: bool, in_campaign: bool) -> void:
	if _ticket >= 0:
		if not WorkerThreadPool.is_task_completed(_ticket):
			return
		WorkerThreadPool.wait_for_task_completion(_ticket)
		var sound := _worker.stream()
		if sound:
			_cache[_worker.key] = sound
		else:
			_blocked[_worker.key] = true
		_worker = null
		_ticket = -1
	# 静音只收回上一项。标题只需按钮和启程声，其余预热留待进入地区再开始。
	if not enabled or (_priority.is_empty() and _music.is_empty() and (not in_campaign or _queue.is_empty())):
		return
	var requests := [_priority, _music, _queue] if in_campaign else [_priority, _music]
	for group in requests:
		while not group.is_empty():
			var key: String = group.pop_front()
			if _cache.has(key) or _blocked.has(key):
				continue
			_worker = Job.new(key)
			_ticket = WorkerThreadPool.add_task(_worker.render, false, "境内声景 · " + key)
			if _ticket < 0:
				_blocked[key] = true
				_worker = null
			return


func shutdown() -> void:
	# 整个进程关停时收回最后一个任务。日常切场和更换乐句不走这条路径。
	if _ticket >= 0:
		WorkerThreadPool.wait_for_task_completion(_ticket)
	_ticket = -1
	_worker = null
	_queue.clear()
	_priority.clear()
	_music.clear()
	_cache.clear()
	_blocked.clear()
	_prepared = false
