extends Control
## 组装战斗画面。各区域只读取棋盘和选中状态，不写入战斗单位或存档。

const Rules = preload("res://battle/rules.gd")
const Header = preload("res://battle/view/header.gd")
const Board = preload("res://battle/view/board.gd")
const CenterPanel = preload("res://battle/view/center.gd")
const ActionBar = preload("res://battle/view/action_bar.gd")
const Effects = preload("res://battle/view/effects.gd")
const Guide = preload("res://battle/view/guide.gd")
const Result = preload("res://battle/view/result.gd")
const Record = preload("res://battle/view/record.gd")
const RetreatPrompt = preload("res://battle/view/retreat_prompt.gd")
const ChargeCues = preload("res://battle/view/charge_cues.gd")
const Banter = preload("res://battle/view/banter.gd")
const Inspector = preload("res://battle/view/unit_inspection.gd")
const Brief = preload("res://battle/view/action_brief.gd")
const Atmosphere = preload("res://battle/view/atmosphere.gd")
const HAZARDS := {
	"t2_boss_yingchuan": "arrows", "t3_boss_wancheng": "burn", "t4_xushu_rescue": "arrows",
	"t4_boss_peiwujiu_1": "blades", "t7_boss_peiwujiu_final": "arrows"
}

@onready var atmosphere: Atmosphere = $Atmosphere
@onready var header: Header = $Main/Header
@onready var board: Board = $Main/Board
@onready var center: CenterPanel = $Main/Board/Sides/Center
@onready var action_bar: ActionBar = $Main/ActionBar
@onready var inspector: Inspector = $Main/Board/StrokeBounds/Inspection
@onready var effects: Effects = $Main/Board/StrokeBounds/Effects
@onready var guide: Guide = $FormationGuide
@onready var result: Result = $BattleResult
@onready var record: Record = $BattleRecord
@onready var prompt: RetreatPrompt = $RetreatPrompt
var _banter: Banter
var _host
var _rules: Rules


func setup(host, battle_rules: Rules) -> void:
	_host = host
	_rules = battle_rules
	_banter = Banter.new(_rules)
	var id: String = _rules.encounter.id
	var count: int = _rules.encounter.get("reconCount", -1)
	# 巡哨与波才共用同一片草营。只复用画面火势，不把破局分档套进巡哨战。
	if id in ["t2_boss_bocai", "t2_grass_patrol"]:
		count = atmosphere.read_fires(_host.db.ENCOUNTERS.t2_boss_bocai.recon.flags, _host.state.worldFlags)
	$Backdrop.texture = _host.battle_backdrop(id, count)
	atmosphere.configure(_host.battle_key(id, count), _rules.encounter, _host.state.worldFlags)
	for widget in [header, center, guide, record, prompt]:
		widget.setup(_host, _rules)
	board.setup(_host, _rules, effects)
	board.forecast_changed.connect(center.show_forecast)
	effects.setup(board, _host.heading_font)
	action_bar.setup(_host, _rules, inspector, $Main/Board/StrokeBounds/Explanation/Slot)
	action_bar.preview.connect(board.preview_skill)
	action_bar.inspection_changed.connect(_on_inspection)


func covered() -> bool:
	return guide.visible or record.visible or prompt.visible


func set_gamepad(enabled: bool) -> void:
	if enabled:
		release_pointer()
	for part in [board, header, center, action_bar, inspector, guide, result, record, prompt]:
		part.set_gamepad(enabled)


func release_pointer() -> void:
	board.release_pointer()
	action_bar.release_pointer()
	center.release_pointer()
	header.release_pointer()


func _on_inspection(unit: Dictionary) -> void:
	var reading := not unit.is_empty()
	board.reading(unit)
	center.set_reading(reading)
	header.set_reading(reading)


func refresh(inspect: Dictionary, selection: Dictionary, speed: int) -> void:
	var opening: Array = _rules.tactics.opening_order() if _rules.phase == "prep" else []
	header.opening = opening
	header.refresh(speed)
	center.refresh()
	var subject := inspect if _rules.phase == "prep" else _rules.active
	board.refresh(subject, selection, opening)
	effects.place_speakers(_rules.units)
	action_bar.refresh(subject)
	if _rules.phase == "result" and not result.visible:
		effects.finish()
		result.setup(_host, _rules)
		result.show()


func present(events: Array[Dictionary], speed: int) -> void:
	if events.is_empty():
		return
	var brief := Brief.new()
	for event in events:
		brief.add(event)
		_play(event, speed)
	for line in brief.lines():
		center.note(line.text, line.tone)


func _play(event: Dictionary, speed: int) -> void:
	var actor := _rules.active
	match event.kind:
		"opening":
			record.begin()
			if not _rules.tactics.banners.is_empty():
				var first := _rules.tactics.banners[0]
				effects.announce(first.text, "red" if first.warning else "gold")
		"log":
			record.log_entry(event.text, event.tone)
		"break":
			effects.announce(event.text, event.tone, true)
		"cast":
			board.lunge(actor, speed)
			effects.launch(actor, event.skill, event.aim, event.points)
		"charge":
			effects.reaction("charge", actor)
			effects.announce(event.text, event.tone)
			if not actor.shouts.is_empty():
				effects.shout(actor, actor.shouts[0])
			_xuanfu_warning()
		"float":
			effects.float_text(event)
			if event.flash:
				board.flinch(event.side, event.point, speed, event.get("unit_id", ""))
		"mirror", "reflect", "dispel":
			effects.reaction(event.kind, _rules.field.by_id(event.text))
		"reaction":
			var key: String = event.effect
			if key == "hazard":
				key = HAZARDS.get(_rules.encounter.id, "")
			if not key.is_empty():
				effects.reaction(key, _rules.field.by_id(event.target))
		"impact":
			record.count_impact(event)
			effects.confirm_impact(event)
			if event.absorbed > 0 and event.loss == 0:
				effects.reaction("ward", _rules.field.by_id(event.target))
	for line in _banter.react(event):
		effects.shout(line.unit, line.text, 2.25, true)
		var tone := "jade" if line.unit.side == "player" else "red"
		record.log_entry("%s · “%s”" % [line.unit.name, line.text], tone)


func _xuanfu_warning() -> void:
	var cost: int = _host.db.SKILLS[ChargeCues.ACUPOINT].cost
	var cue := ChargeCues.xuanfu_warning(_rules, _host.state.unlockedSkills, cost)
	if not cue.is_empty():
		effects.shout(cue.unit, cue.text, 2.5, true)
		record.log_entry("苏清漪 · “%s”" % cue.text, "jade")
