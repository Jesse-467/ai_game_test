extends "res://menus/views/folio.gd"
## 同行名册始终保留所有成员。出战顺序独立于点开的角色与当前分页。

const Skills = preload("res://menus/views/skills.gd")
const Internal = preload("res://menus/views/internal.gd")
const Meridian = preload("res://menus/views/meridian.gd")
const Gear = preload("res://menus/views/gear.gd")
const Roster = preload("res://menus/views/roster.gd")
const Lineup = preload("res://menus/domain/lineup.gd")
const Benefits = preload("res://core/benefits.gd")
const CharacterNotes = preload("res://menus/views/character_notes.gd")
const PROFILE = preload("res://menus/scenes/Companion.tscn")
const TABS := {
	"lineup": "同行编队", "skills": "外功精进", "neigong": "内功心法",
	"meridians": "经脉贯通", "equipment": "装备行囊"
}
const PAGES := {
	"lineup": Roster, "skills": Skills, "neigong": Internal, "meridians": Meridian, "equipment": Gear
}

var _section
var _profile: VBoxContainer
var _notes := CharacterNotes.new()


func build() -> void:
	var hero: Dictionary = host.member(ui.hero_id)
	var stats: Dictionary = host.stats(hero)
	var order := Lineup.ids(state)
	frame("武学行囊", "武", "", true)
	var options := TABS.duplicate()
	options.merge({"chronicle": "山河志", "map": "行脚图"})
	tabs(options, ui.training_tab)
	_profile = PROFILE.instantiate()
	side.add_child(_profile)
	_notes.setup(ui)
	_identity(hero, stats)
	_party(order)
	_summary(stats)
	_section = PAGES[ui.training_tab].new()
	_section.setup(ui, sheet)
	_section.build(hero, stats)
	seal_page()


func set_gamepad(enabled: bool) -> void:
	super.set_gamepad(enabled)
	var caption := "同行 %d 人　·　出阵 %d 人" % [state.party.size(), Lineup.ids(state).size()]
	if state.party.size() > 1:
		caption += "　·　X / Y 换人" if enabled else "　·　Q / E 换人"
	write(sheet, "Subtitle", caption, Ink.MUTED)
	if _section and _section.has_method("set_gamepad"):
		_section.set_gamepad(enabled)


func _identity(hero: Dictionary, stats: Dictionary) -> void:
	image(_profile, "Portrait", host.portrait(hero))
	write(_profile, "Character", hero.name, Ink.GOLD).add_theme_font_override("font", Ink.heading())
	write(_profile, "Title", hero.get("title", hero.role))
	write(_profile, "Nature", hero.get("personality", ""), Ink.MUTED)
	write(_profile, "Story", hero.get("bio", ""))
	var perk: Dictionary = hero.get("bond", {})
	var points: int = hero.get("affinity", 0)
	var active: bool = stats.get("bondActive", false)
	var tint := Ink.JADE if active else Ink.GOLD
	var gauge: ProgressBar = _profile.get_node("%Bond")
	gauge.value = points
	gauge.add_theme_stylebox_override("background", Ink.box(Color("06131aaa"), Color.TRANSPARENT, 0, 3))
	gauge.add_theme_stylebox_override("fill", Ink.box(Color(tint, 0.92), Color.TRANSPARENT, 0, 3))
	var progress := "已生效" if active else "还差 %d" % maxi(0, int(perk.get("threshold", 0)) - points)
	write(_profile, "Affinity", "%s　·　羁绊 %d　%s" % [perk.get("name", "同行"), points, progress], tint)
	write(_profile, "Perk", perk.get("desc", ""), Ink.MUTED)
	var origins: Button = _profile.get_node("%Origins")
	action_button(origins, ui.review_action(_notes.present.bind(hero.id)))
	origins.tooltip_text = "查看主修心法、羁绊、经脉和装备带来的实际变化。"


func _party(order: Array[String]) -> void:
	var crew: VBoxContainer = _profile.get_node("%Crew")
	var roll: ScrollContainer = _profile.get_node("%Roll")
	for person in state.party:
		var selected: bool = person.id == ui.hero_id
		var index := order.find(person.id)
		var mark := "出阵 %d" % (index + 1) if index >= 0 else "候阵"
		var row_button := tile(crew, "hero_" + person.id, person.name, person.role, mark,
				host.portrait(person), ui.select_hero.bind(person.id), selected)
		row_button.tooltip_text = person.role
		if selected:
			roll.ensure_control_visible.call_deferred(row_button)


func _summary(stats: Dictionary) -> void:
	var a: Dictionary = stats.attrs
	var w: Dictionary = stats.weapons
	var arts: Dictionary = stats.arts
	var first := row(tools)
	var base := "臂力 %d　体质 %d　身法 %d　内力 %d　悟性 %d" % [a.str, a.con, a.agi, a.nei, a["int"]]
	var combat := "气血 %d　外防 %s　轻功 %d　会心 %s　闪避 %s" % [
			stats.hp, String.num(stats.def, 2), stats.spd, Benefits.percent(stats.critRate), Benefits.percent(stats.dodgeRate)]
	text_line(first, base, 16, Ink.TEXT, LEFT, true)
	text_line(first, combat, 16, Ink.BLUE, RIGHT, true)
	var second := row(tools)
	var arms := "剑 %d　刀 %d　枪 %d　拳 %d　暗 %d" % [
			w.get("sword", 0), w.get("blade", 0), w.get("spear", 0), w.get("fist", 0), w.get("dart", 0)]
	var craft := "医术 %d　毒术 %d　机关 %d　阵法 %d　真气 %d / %d" % [
			arts.get("medical", 0), arts.get("poison", 0), arts.get("mechanism", 0), arts.get("formation", 0),
			stats.startQi, stats.maxQi]
	text_line(second, arms, 16, Ink.MUTED, LEFT, true)
	text_line(second, craft, 16, Ink.JADE, RIGHT, true)
