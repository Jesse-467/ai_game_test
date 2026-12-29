extends ScrollContainer
## 卷文与封卷留影共用一处可滚动区域，不决定剧情与存档行为。
const Ink = preload("res://ui/ink.gd")
const COMPANION = preload("res://ui/scenes/FinalCompanion.tscn")
const NORMAL_SPEECH_CPS := 90.9
const BOOK_SECONDS_PER_LETTER := 0.038

signal revealed
signal overflow_changed

var cps := NORMAL_SPEECH_CPS
var more_below := false
var _reveal: Tween


func _ready() -> void:
	var bar := get_v_scroll_bar()
	bar.changed.connect(_progress)
	bar.value_changed.connect(_progress)


func _progress(_value := 0.0) -> void:
	var bar := get_v_scroll_bar()
	var unread := bar.value + bar.page + 1.0 < bar.max_value
	if more_below != unread:
		more_below = unread
		overflow_changed.emit()


func bind(body: String, note: String, animated: bool) -> void:
	Ink.clear(%Portraits)
	%Prose.text = body
	%Remains.text = note
	read(animated)


func set_company(state: Dictionary, art) -> void:
	# 与传承的 partyIds 同源，避免误列临时出战者、已离队角色或未曾相遇的人。
	for person: Dictionary in state.party:
		var stamp: VBoxContainer = COMPANION.instantiate()
		stamp.get_node("Portrait").texture = art.portrait(person)
		stamp.get_node("Name").text = person.name
		%Portraits.add_child(stamp)
	%Register.text = "封卷同行　·　共 %d 人" % state.party.size()
	%Farewell.visible = state.worldFlags.get("FLAG_T6_ZHAOYUN_LEFT", false)


func company_open() -> bool:
	return %Company.visible


func show_company() -> void:
	scroll_vertical = 0
	%Prose.hide()
	%Remains.hide()
	%Company.show()


func read(animated: bool) -> void:
	stop()
	scroll_vertical = 0
	%Company.hide()
	%Prose.show()
	%Remains.visible = not %Remains.text.is_empty()
	%Prose.visible_ratio = 1.0
	if animated and cps > 0.0:
		# 卷文比口述稍慢，按同一相对倍速调节。选择整句时没有隐藏等待。
		var duration := clampf(%Prose.text.length() * BOOK_SECONDS_PER_LETTER, 1.0, 5.5)
		%Prose.visible_ratio = 0.0
		_reveal = create_tween()
		_reveal.tween_property(%Prose, "visible_ratio", 1.0, duration * NORMAL_SPEECH_CPS / cps)
		_reveal.tween_callback(_completed)


func _completed() -> void:
	_reveal = null
	revealed.emit()


func revealing() -> bool:
	return _reveal != null


func stop() -> void:
	if _reveal:
		_reveal.kill()
		_reveal = null


func show_full_text() -> bool:
	if not revealing():
		return false
	stop()
	%Prose.visible_ratio = 1.0
	revealed.emit()
	return true


func turn(key: Key) -> void:
	show_full_text()
	var bar := get_v_scroll_bar()
	var last := maxi(0, ceili(bar.max_value - bar.page))
	var line := maxi(1, roundi(size.y * 0.14))
	var page := maxi(1, roundi(size.y * 0.85))
	match key:
		KEY_UP: scroll_vertical -= line
		KEY_DOWN: scroll_vertical += line
		KEY_HOME: scroll_vertical = 0
		KEY_END: scroll_vertical = last
		KEY_PAGEUP: scroll_vertical -= page
		KEY_PAGEDOWN: scroll_vertical += page
