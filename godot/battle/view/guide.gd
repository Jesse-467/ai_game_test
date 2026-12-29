extends MarginContainer
## 说明页同步列出本场可用阵图，便于在交锋中随时回看。

const Ink = preload("res://ui/ink.gd")
const Style = preload("res://battle/view/command_style.gd")
const Entries = preload("res://battle/view/entry_list.gd")
const Paint = preload("res://battle/view/paint.gd")
const Rules = preload("res://battle/rules.gd")
const Benefits = preload("res://core/benefits.gd")
const NOTES = [
	["布阵", "拖动或点选换位。方向键移动，空格选人或落位。Tab 预览阵图，F 入阵，Z 撤销，Y 重做，回车开战。"],
	["辨阵", "阵图中的实心青点已有同伴，空心金点还缺人。地面金光显示所选阵图，开战以我方铭牌上的阵法为准。"],
	["先后", "布阵时脚边圆签是首轮次序，已计入先手与当前阵效。每轮开始再排一次，当轮变动不插队。"],
	["查阅", "未选招时按 I 看详情。Q / E 换人，左右或 Tab 换页，上下翻读，I 或 Esc 收起。查阅时交锋暂停。"],
	["共鸣", "存活侠客中最高的阵法造诣每 %d 点提升 %s 共鸣。阵眼失守，又无别阵可接，便会破阵。"],
	["选招", "未选招时点人可看详情。按 1–4 选招，再点人施放。再选同招、右键或 Esc 可取消。"],
	["看招", "菱形标明能选的人物。血线上的金段为平击预计损血，碧段为预计回血，短线标明上下界。数值仍是当前气血。"],
	["估算", "平击看主目标，已计护盾。闪避、会心、追加伤害与反震另算。回春看范围内所有人，已扣除溢出的疗量。"],
	["调息", "轮到己方，可点击调息或按 R 回复 2 点真气，至多回满。用去本次行动，不占招式位，不增加造诣。"],
	["应敌", "方向键或 Tab 选人，回车确认。点穴能打断蓄力。回春能净除毒、灼烧、封招与破甲。"],
	["战场", "L 查看战报，V 切换倍速。Shift + Esc 撤回休整，开战后须再次确认。"]
]
const GAMEPAD_TIPS := {
	"布阵": "方向键移动，A 选人或落位。LB / RB 预览阵图，RT 入阵，LT 撤销，Menu 开战。",
	"查阅": "未选招时按 X 看详情。LB / RB 换人，左右换页，上下翻读，B 收起。查阅时交锋暂停。",
	"选招": "战中按 LB / RB / LT / RT 选择相应招式。再选同招或按 B 收招。",
	"调息": "轮到己方，按 R3 回复 2 点真气，至多回满。用去本次行动，不占招式位，不增加造诣。",
	"应敌": "方向键选人，A 确认。点穴能打断蓄力。回春能净除毒、灼烧、封招与破甲。",
	"战场": "Y 查看战报，L3 切换倍速，View 查看按键表。开战中途撤回须再次确认。"
}

signal dismissed

@onready var _conditions: RichTextLabel = %Situation
@onready var _lessons: HBoxContainer = %Lessons
@onready var _atlas: Entries = %Formations
@onready var _notes: Entries = %Notes
@onready var _switch: Button = %Switch

var _host
var _rules: Rules
var _gamepad := false


func setup(host, battle_rules: Rules) -> void:
	_host = host
	_rules = battle_rules
	%Page.add_theme_stylebox_override("panel", Style.paper(0.80, 24))
	Style.headline(%Caption, host.heading_font)
	Style.bind_action(%Close, dismissed.emit, true)
	Style.bind_action(_switch, switch_page)
	Style.transparent_text(_conditions)
	%Hint.add_theme_color_override("font_color", Ink.MUTED)
	var details := _rules.tactics.details
	_conditions.text = "\n\n".join(details)
	_switch.visible = not details.is_empty()
	_conditions.visible = _switch.visible
	set_gamepad(false)


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	%Hint.text = "B 返回战场    ·    上下翻阅" if enabled else "H / Esc 返回战场    ·    PgUp / PgDn 翻阅"
	if _switch.visible:
		%Hint.text += "    ·    左右换页" if enabled else "    ·    Tab 换页"
	_show_tactics(_conditions.visible)
	_tips()


func open() -> void:
	_atlas.reset()
	var active: String = _rules.field.formations.player.get("id", "")
	for form in _host.db.FORMATIONS:
		if form.id in _rules.field.unlocked and not form.get("enemyOnly", false):
			_atlas.next().formation(form, form.id == active)
	show()


func _tips() -> void:
	_notes.reset()
	for row in NOTES:
		var note: String = GAMEPAD_TIPS.get(row[0], row[1]) if _gamepad else row[1]
		if row[0] == "共鸣":
			var resonance: Dictionary = _rules.field.tuning.formation
			note = note % [resonance.artStep, Benefits.percent(resonance.bonusPerStep)]
		_notes.next().line(row[0], note)
	if _host.state.currentSeason not in ["T0", "T1"]:
		_notes.next().line("反震", "直接命中会受到反震，护盾吸收的部分也算。毒发、灼烧与碰撞不会引起反震。", Ink.BLUE)
		_notes.next().line("破法", "选破法招式时，金色指示代表此人有可驱散的增益。依次驱散反震、护体、反击架势与属性增益。护体散去后，已有护盾仍可抵挡攻击。", Ink.JADE)


func switch_page() -> void:
	if _switch.visible:
		_show_tactics(not _conditions.visible)
		_host.sound("click")


func _show_tactics(active: bool) -> void:
	_conditions.visible = active
	_lessons.visible = not active
	_switch.text = ("布阵要诀" if active else "战前局势") + ("  [左右]" if _gamepad else "  [Tab]")
	%Caption.text = "战 前 局 势" if active else "布 阵 要 诀"


func on_key(key: Key) -> void:
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_H]:
		dismissed.emit()
	elif key in [KEY_TAB, KEY_LEFT, KEY_RIGHT]:
		switch_page()
	elif _conditions.visible:
		Paint.scroll(_conditions.get_v_scroll_bar(), key)
	else:
		for page: ScrollContainer in [%Atlas, %Teaching]:
			Paint.scroll(page.get_v_scroll_bar(), key)


func _draw() -> void:
	Style.wash(self, Rect2(Vector2.ZERO, size), Color("05151b24"), Color("05151b75"))
