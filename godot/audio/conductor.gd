extends RefCounted
## 地区、台词、交锋与终卷共用一个曲目选择器。不会因为连续切对白行而重启同一首。
const Context = preload("res://audio/score_context.gd")
const Selection = preload("res://audio/music_map.gd")
const Bank = preload("res://audio/sample_bank.gd")
const Composition = preload("res://audio/composition.gd")
const Deck = preload("res://audio/music_deck.gd")

var _decks: Array[Deck] = []
var _bank: Bank
var _context: Context
var _catalog := {}
var _pending: Composition
var _needed := PackedStringArray()
var _wanted := ""
var _pinned := ""
var _scan := 0.0
var _field_gain := 1.0
var _ducks := {}
var _level := 1.0
var _pending_time := 0.0
var _hold := 0.0


func _init(owner: Node, bank: Bank, context: Context) -> void:
	_bank = bank
	_context = context
	_decks.append(Deck.new(owner, bank, "Left"))
	_decks.append(Deck.new(owner, bank, "Right"))


func refresh() -> void:
	if _context.talking or not _context.encounter.is_empty() or not _context.finale.is_empty():
		_hold = 0.0
	if _hold > 0.0:
		return
	_pinned = ""
	_request(Selection.title(_context, _wanted))
	_field_gain = Selection.foreground_gain(_context)
	for deck in _decks:
		if deck.piece and deck.piece.key == _wanted:
			deck.intensity = Selection.air_gain(_context, _wanted)
	_scan = 0.20


func hold_entrance(seconds: float) -> void:
	# 进战前对白收起至墨幕完成之间，保持当前乐句，避免短暂淡回地图音乐。
	_pinned = ""
	_hold = seconds
	_scan = 0.0


## 退场信号先于剧情的奖惩与下一段对白。同一帧等调用方完成交接，避免短暂切去旧地图。
func defer_refresh() -> void:
	hold_entrance(0.0)


func request_song(key: String) -> void:
	if Composition.SONGS.has(key):
		_pinned = key
		_request(key)


func _request(key: String) -> void:
	if key == _wanted:
		return
	_wanted = key
	_pending = null
	if key.is_empty():
		_bank.prioritize_song(PackedStringArray())
		for deck in _decks:
			deck.release(1.18)
		return
	if not Composition.SONGS.has(key):
		return
	if not _catalog.has(key):
		_catalog[key] = Composition.new(key)
	_pending = _catalog[key]
	_pending_time = 0.0
	_needed = _pending.needed()
	_bank.prioritize_song(_needed)


func duck(gain: float, length: float) -> void:
	# 深浅不同的让声各自到期，后到的一阵雷不能把先前琴亭的低音量一并延长。
	_ducks[gain] = maxf(_ducks.get(gain, 0.0), length)


func _target_gain(delta: float) -> float:
	var target := _field_gain
	if _ducks.is_empty():
		return target
	for gain in _ducks.keys():
		_ducks[gain] -= delta
		if _ducks[gain] <= 0.0:
			_ducks.erase(gain)
		else:
			target = minf(target, gain)
	return target


func stop() -> void:
	for deck in _decks:
		deck.stop()
	_pending = null
	_needed.clear()
	_wanted = ""
	_pinned = ""
	_scan = 0.0
	_hold = 0.0
	reset_mix()


func reset_mix() -> void:
	_ducks.clear()
	_level = 1.0
	_field_gain = 1.0


func advance(delta: float, music: float, ambience: float) -> void:
	_hold = maxf(0.0, _hold - delta)
	_scan -= delta
	if _scan <= 0 and _pinned.is_empty():
		refresh()
	if _pending:
		_pending_time += delta
		_cross()
	var target := _target_gain(delta)
	# 快速压低、缓慢回升，短时密集的线索不会引起连续的音量抽动。
	var rate := 15.0 if target < _level else 1.3
	_level = move_toward(_level, target, rate * delta)
	for deck in _decks:
		deck.advance(delta, _level, _wanted, music, ambience)


func _cross() -> void:
	if _pending_time < 0.08:
		return
	for voice in _needed:
		if not _bank.resolved(voice):
			return
	var incoming: Deck
	for deck in _decks:
		if deck.piece == _pending:
			incoming = deck
			break
		if not deck.piece:
			incoming = deck
	if not incoming:
		# 极短时间连续切入第三段时，先平滑让出较轻的一席，不能硬切仍在发声的琴弦。
		var quiet := _decks[0] if _decks[0].weight < _decks[1].weight else _decks[1]
		quiet.release(0.32)
		return
	var fade := 1.45 if _context.encounter.is_empty() else 0.72
	incoming.start(_pending, fade, Selection.air_gain(_context, _pending.key))
	for deck in _decks:
		if deck != incoming:
			deck.release(fade)
	_pending = null
