extends Control
## 交锋入口。隔离宿主、规则状态机与演出；每次开战独立实例化，无跨场定时器。

const Ink = preload("res://ui/ink.gd")
const Rules = preload("res://battle/rules.gd")
const DeploymentHistory = preload("res://battle/deployment_history.gd")
const Battlefield = preload("res://battle/view/battlefield.gd")
const STAGE: PackedScene = preload("res://battle/BattleStage.tscn")
const Cursor = preload("res://battle/view/board_cursor.gd")
const Cues = preload("res://battle/view/skill_cues.gd")
const Dining = preload("res://dining/effects.gd")
const Preparations = preload("res://story/preparations.gd")
const MAX_STEP_SECONDS := 0.10

signal score_requested(encounter_id: String, recon_count: int)

var rules: Rules
var _host
var _view: Battlefield
var _callback: Callable
var _speed := 1
var _wait := 0.0
var _inspected: Dictionary = {}
var _selected: Dictionary = {}
var _deployment: DeploymentHistory
var _shake := 1.0
var _flash := 1.0
var _gamepad := false
var _just_closed_page := false


func setup(host) -> void:
	_host = host
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	set_process_input(false)
	set_process(false)
	hide()


## 偏好由行程统一下发，场景尚未创建时也可设置；换战不恢复默认强度。
func set_effect_intensity(shake: float, flash: float) -> void:
	_shake = clampf(shake, 0.0, 1.0)
	_flash = clampf(flash, 0.0, 1.0)
	if _view:
		_view.board.set_effect_intensity(_shake, _flash)


## 只切换提示。输入设备变化不能重置战斗时钟、已选招式或正在查阅的页码。
func set_gamepad(enabled: bool) -> void:
	if _gamepad == enabled:
		return
	_gamepad = enabled
	if _view:
		_view.set_gamepad(enabled)


func start(encounter_id: String, party: Array, formations: Array,
		levels: Dictionary, callback: Callable) -> void:
	if rules:
		return
	if party.is_empty() or not _host.db.ENCOUNTERS.has(encounter_id):
		if callback.is_valid():
			# 入口不能成立时按原场次撤回，不能给剧情留下一个无法核销的空编号。
			callback.call(false, {"id": encounter_id, "roundCount": 0, "rewards": {},
				"usedRevival": false, "alarmRaised": false}, true, [])
		return
	_callback = callback
	var food := Dining.for_battle(_host.state, _host.db, encounter_id)
	rules = Rules.new(_host.db, encounter_id, party, formations, levels,
		_host.stats, _host.power, _host.state.worldFlags, _host.state.get("preparations", {}), food)
	_deployment = DeploymentHistory.new(rules, _host.member)
	_inspected = rules.units.player[0]
	_selected = {}
	_just_closed_page = false
	_view = STAGE.instantiate() as Battlefield
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.setup(_host, rules)
	_view.board.set_effect_intensity(_shake, _flash)
	if _gamepad:
		_view.set_gamepad(true)
	_connect_view()
	score_requested.emit(encounter_id, rules.encounter.get("reconCount", -1))
	show()
	set_process_input(true)
	set_process(true)
	_refresh()


func _connect_view() -> void:
	for page: Control in [_view.inspector, _view.record, _view.guide, _view.prompt]:
		page.visibility_changed.connect(_on_page_change.bind(page))
	_view.effects.missile_released.connect(_host.sound)
	_view.header.retreat_pressed.connect(retreat)
	_view.header.speed_pressed.connect(_toggle_speed)
	_view.header.help_pressed.connect(_toggle_help)
	_view.header.record_pressed.connect(_toggle_record)
	_view.header.person_pressed.connect(_inspect_live)
	_view.guide.dismissed.connect(_toggle_help)
	_view.record.dismissed.connect(_toggle_record)
	_view.prompt.dismissed.connect(_dismiss_retreat)
	_view.prompt.confirmed.connect(_confirm_retreat)
	_view.center.started.connect(start_combat)
	_view.center.aligned.connect(auto_align)
	_view.center.history_requested.connect(_recall_formation)
	_view.center.preview_chosen.connect(_preview_formation)
	_view.board.chosen.connect(cell_pressed)
	_view.board.inspected.connect(_inspect)
	_view.board.moved.connect(_move_by_drag)
	_view.action_bar.skill_chosen.connect(select_skill)
	_view.center.rest_requested.connect(rest)
	_view.result.confirmed.connect(confirm_result)
	_view.result.record_requested.connect(_toggle_record)


func _on_page_change(page: Control) -> void:
	if not page.visible:
		_just_closed_page = true


func _process(delta: float) -> void:
	if not rules or _view.covered() or _view.action_bar.inspection_open() or rules.phase == "result":
		return
	# 将跨越命中拍的帧拆为两段。起手和收势共用同一时间预算，换倍速时不重置计时。
	# 长时间失焦后也不会一帧扫过整招，让玩家看不到出手结果。
	var remaining := minf(delta, MAX_STEP_SECONDS) * _speed
	while remaining > 0.0:
		if _wait <= 0.0:
			_animate(remaining)
			return
		var elapsed := minf(remaining, _wait)
		_animate(elapsed)
		remaining -= elapsed
		_wait -= elapsed
		if _wait > 0.0:
			return
		rules.advance()
		_refresh()
		if not rules or rules.phase == "result":
			return


func _animate(elapsed: float) -> void:
	_view.atmosphere.advance(elapsed)
	_view.board.advance(elapsed)
	_view.effects.advance(elapsed)


func _input(event: InputEvent) -> void:
	if not rules or not is_visible_in_tree() or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		# 只拦合页后在同处紧跟的双击第二下。普通单击不受延迟。
		var blocked: bool = _just_closed_page and event.double_click
		_just_closed_page = false
		if blocked:
			get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		_cancel()


## 输入桥与键盘共用前景层优先级。busy 时只允许查阅或调整演出，不转交出招。
func control_context() -> String:
	if not rules or not _view:
		return "busy"
	if _view.prompt.visible:
		return "prompt"
	if _view.record.visible:
		return "log"
	if _view.guide.visible:
		return "guide"
	if rules.phase == "result":
		return "result"
	if _view.inspector.visible:
		return "inspect"
	if rules.phase == "prep":
		return "prep"
	if rules.phase == "player":
		return "target" if rules.aiming() else "turn"
	return "busy"


func on_key(event: InputEventKey) -> void:
	if not rules or not event.pressed or event.echo:
		return
	var key := event.keycode
	var enter := key in [KEY_ENTER, KEY_KP_ENTER]
	var context := control_context()
	match context:
		"prompt":
			_view.prompt.on_key(key)
			return
		"log":
			_view.record.on_key(key)
			return
		"guide":
			_view.guide.on_key(key)
			return
	if key == KEY_L:
		_toggle_record()
		return
	if context == "result":
		_view.result.on_key(key)
		return
	if context == "inspect":
		if key == KEY_H:
			_toggle_help()
		else:
			_view.inspector.on_key(key, event.shift_pressed)
		return
	if key == KEY_I:
		if rules.aiming():
			_host.toast("按 B 收招，再按 X 查阅人物。" if _gamepad else "按 Esc 收招，再按 I 查阅人物。")
		else:
			_inspect_live(_view.board.pointed_unit())
	elif key == KEY_H:
		_toggle_help()
	elif key == KEY_V:
		_toggle_speed()
	elif key == KEY_ESCAPE and event.shift_pressed:
		retreat()
	elif key == KEY_ESCAPE:
		_cancel()
	elif key in Cursor.AXES:
		_view.release_pointer()
		_view.board.move_cursor(key)
	elif context == "prep":
		_deployment_key(key, event.shift_pressed)
	elif context == "busy":
		return
	elif key == KEY_R:
		rest()
	elif key >= KEY_1 and key <= KEY_4:
		select_skill(key - KEY_1)
	elif key >= KEY_KP_1 and key <= KEY_KP_4:
		select_skill(key - KEY_KP_1)
	elif key == KEY_TAB:
		_view.release_pointer()
		_view.board.move_cursor(key, event.shift_pressed)
	elif enter or key == KEY_SPACE:
		_view.board.confirm_cursor()


func _accepts_orders() -> bool:
	return rules != null and not _view.covered() and not _view.inspector.visible and rules.phase != "result"


func _deployment_key(key: int, reverse: bool) -> void:
	match key:
		KEY_ENTER, KEY_KP_ENTER:
			start_combat()
		KEY_SPACE:
			_view.board.confirm_cursor()
		KEY_TAB:
			_view.center.cycle_formation(reverse)
		KEY_F:
			auto_align()
		KEY_Z:
			_recall_formation(1 if reverse else -1)
		KEY_Y:
			_recall_formation(1)


func _cancel() -> void:
	if _view.prompt.visible:
		_dismiss_retreat()
		return
	if _view.record.visible:
		_toggle_record()
		return
	if _view.guide.visible:
		_toggle_help()
		return
	if rules.phase == "result":
		return
	if _view.action_bar.close_inspection():
		_host.sound("click")
		return
	var dropped := _view.board.cancel_drag() if rules.phase == "prep" else false
	_view.release_pointer()
	if dropped or rules.cancel_selection() or (rules.phase == "prep" and not _selected.is_empty()):
		_selected = {}
		_view.board.clear_cursor()
		_refresh()
		_host.sound("click")


func _toggle_speed() -> void:
	if not _accepts_orders():
		return
	_speed = 2 if _speed == 1 else 1
	_view.header.refresh(_speed)
	_host.sound("click")


func _toggle_help() -> void:
	if rules and not _view.prompt.visible and not _view.record.visible and rules.phase != "result":
		if _view.guide.visible:
			_view.guide.hide()
		else:
			_view.release_pointer()
			_view.guide.open()
		_host.sound("click")


func _toggle_record() -> void:
	if not rules or _view.guide.visible or _view.prompt.visible:
		return
	if _view.record.visible:
		_view.record.hide()
	else:
		_view.release_pointer()
		_view.record.open()
	_host.sound("click")


func _preview_formation(id: String) -> void:
	if _accepts_orders() and rules.phase == "prep":
		_view.board.cancel_drag()
		rules.preview(id)
		_refresh()


func auto_align() -> void:
	if _accepts_orders() and rules.phase == "prep":
		_view.board.cancel_drag()
		if rules.auto_align():
			_selected = {}
			_view.board.clear_cursor()
		_refresh()


func _recall_formation(step: int) -> void:
	if not _accepts_orders() or not _deployment.can_step(step):
		return
	_view.release_pointer()
	if _deployment.step_by(step):
		_selected = {}
		_view.board.clear_cursor()
		_refresh()
		_host.sound("click")


func _inspect(unit: Dictionary) -> void:
	if _accepts_orders() and rules.phase == "prep" and not unit.is_empty():
		_inspected = unit
		_view.board.focus_person(_inspected)
		_view.action_bar.refresh(_inspected)


func _inspect_live(unit: Dictionary) -> void:
	if not rules or _view.covered() or not rules.can_inspect():
		return
	if not unit.is_empty() and unit.hp > 0:
		_view.action_bar.inspect(unit)


func _move_by_drag(origin: Vector2i, dest: Vector2i, id: String) -> void:
	if not _accepts_orders() or rules.phase != "prep":
		return
	var unit := rules.field.occupant("player", origin)
	# 拖拽中若已按 F 重排，源格可能已是另一位队友，不能替新占位者移动。
	if unit.get("id", "") == id and rules.move_player(unit, dest):
		_selected = {}
		_inspected = unit
		_view.board.clear_cursor()
		_refresh()


func cell_pressed(side: String, row: int, col: int) -> void:
	if not rules or _view.covered():
		return
	var point := Vector2i(col, row)
	if _view.inspector.visible:
		_inspect_live(rules.field.occupant(side, point))
	elif rules.phase == "prep":
		_click_formation(side, point)
	elif rules.can_inspect():
		_inspect_live(rules.field.occupant(side, point))
	elif rules.phase == "player":
		rules.cast(side, point)
		_refresh()


func _click_formation(side: String, point: Vector2i) -> void:
	var unit := rules.field.occupant(side, point)
	if side == "player" and not _selected.is_empty() and unit != _selected:
		if rules.move_player(_selected, point):
			_inspected = _selected
			_selected = {}
	elif not unit.is_empty():
		_host.sound("click")
		_inspected = unit
		_selected = unit if side == "player" and unit != _selected else {}
	_view.board.clear_cursor()
	_refresh()


func start_combat() -> void:
	if not _accepts_orders() or rules.phase != "prep":
		return
	_view.board.cancel_drag()
	_selected = {}
	rules.begin()
	_refresh()


func select_skill(index: int) -> void:
	if not _accepts_orders() or rules.phase != "player":
		return
	if index < 0 or index >= rules.active.skills.size():
		return
	var id: String = rules.active.skills[index]
	if rules.select(id):
		_host.sound("click")
		_refresh()
	else:
		var skill: Dictionary = _host.db.SKILLS[id]
		_host.toast("【%s】还差 %d 气。按 %s 调息。" % [skill.name, skill.cost - rules.active.qi, "R3" if _gamepad else "R"])


func rest() -> void:
	if _accepts_orders() and rules.rest():
		_host.sound("click")
		_refresh()


func _refresh() -> void:
	_wait = rules.wait_ms * 0.001
	var events := rules.events.take()
	if rules.phase == "prep":
		_deployment.record(events)
		_view.center.set_history(_deployment.can_step(-1), _deployment.can_step(1))
	var first_loss := rules.phase == "result" and not rules.victory and not _view.result.visible
	_view.refresh(_inspected, _selected, _speed)
	if first_loss and Preparations.keep_after_loss(_host.db, rules.encounter.id):
		_view.result.note_retained(_retained_supplies())
	for cue in Cues.batch(events, rules.active):
		_host.sound(cue)
	var visible_events: Array[Dictionary] = []
	for event in events:
		match event.kind:
			"placement", "sound":
				continue
			"toast":
				_host.toast(event.text)
			_:
				visible_events.append(event)
	_view.present(visible_events, _speed)


## 只把当场已有的药名和自身食补名传给战果页。投给对方的药不在保留之列。
func _retained_supplies() -> PackedStringArray:
	var kept := rules.tactics.medicines.duplicate()
	var gifts: Dictionary = _host.db.get("DINING", {}).get("gifts", {})
	for flag: String in [Dining.WARM, Dining.ENERGY]:
		if _host.state.worldFlags.get(flag, false) and gifts.has(flag):
			kept.append(gifts[flag].name)
	return kept


func retreat() -> void:
	if not _accepts_orders():
		return
	if rules.phase == "prep":
		_close(false, true, [])
		return
	_view.release_pointer()
	_view.prompt.open(rules)
	_host.sound("click")


func _dismiss_retreat() -> void:
	if rules and _view.prompt.visible:
		_view.prompt.hide()
		_host.sound("click")


func _confirm_retreat() -> void:
	if rules and _view.prompt.visible and rules.phase != "result":
		_close(false, true, [])


func confirm_result() -> void:
	if rules and rules.phase == "result" and not _view.covered():
		_close(rules.victory, false, rules.growth_report())


func _close(won: bool, retreated: bool, growth: Array) -> void:
	# 回调可能马上开启下一段剧情或另一场战斗；先断开旧场次的全部输入。
	var callback := _callback
	_view.board.cancel_drag()
	var encounter := rules.tactics.report(rules.round_no, won and not retreated)
	if won and not retreated and not _deployment.guest_seats.is_empty():
		# 只有剧情确认当场正式入队的人才会采用临时阵位，其他来客不写入存档。
		encounter.joiningSeats = _deployment.guest_seats
	_deployment = null
	_callback = Callable()
	set_process_input(false)
	set_process(false)
	score_requested.emit("", -1)
	hide()
	_wait = 0.0
	_inspected = {}
	_selected = {}
	rules = null
	_view = null
	Ink.clear(self)
	if callback.is_valid():
		callback.call(won, encounter, retreated, growth)
