extends "res://menus/views/folio.gd"
## 年表、列传与改命录按本次经历展开。尚未发生的结局、隐藏角色与密室不预告。

const Companions = preload("res://menus/domain/companions.gd")
const Lore = preload("res://menus/views/lore.gd")
const Casebook = preload("res://menus/views/casebook.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const YEAR = preload("res://menus/scenes/TimelineLeaf.tscn")
const TABS := {
	"timeline": "时节年表", "roster": "人物列传", "flags": "改命录", "casebook": "证物袋"
}

var _book: Casebook


func build() -> void:
	frame("山河志", "志", _summary())
	var options := TABS.duplicate()
	options.merge({"cultivation": "武学行囊", "map": "行脚图"})
	tabs(options, ui.chronicle_tab)
	match ui.chronicle_tab:
		"timeline": _timeline()
		"roster": _roster()
		"flags": _flags()
		"casebook":
			_book = Casebook.new()
			_book.setup(ui, sheet)
			_book.build()
	seal_page()


func move_across(key: Key, focus: PageFocus) -> bool:
	return _book != null and _book.move_across(key, focus)


func _summary() -> String:
	match ui.chronicle_tab:
		"timeline": return "光和六年冬起　·　江湖行记"
		"roster": return "萍水相逢，亦是前缘"
		"casebook": return "过目手中物证与证词"
		_:
			var count := 0
			for event in db.WORLD_FLAGS_META:
				if state.worldFlags.get(event.key, false):
					count += 1
			return "已记录 %d 桩机缘" % count


func _timeline() -> void:
	for index in range(db.TIMELINE.size() - 1, -1, -1):
		var entry: Dictionary = db.TIMELINE[index]
		var order: int = ui.atlas.compare_season(entry.id, state.currentSeason)
		if order > 0:
			continue
		_year(entry, order == 0)
	foot("新近时节列在前面，向下翻阅往事。年表只记此行见闻。")


func _year(entry: Dictionary, here: bool) -> void:
	var leaf: PanelContainer = YEAR.instantiate()
	list.add_child(leaf)
	leaf.add_theme_stylebox_override("panel", Ink.box(ACTIVE if here else Color("19354182"), PINE if here else Ink.LINE, 1, 13))
	# 只取当幕开篇的实景。未走到的关隘、密室和未发生的战事不作插图。
	var plates: Array = db.ARCHIVE_ART.get(entry.id, [])
	if not plates.is_empty():
		image(leaf, "Print", host.painting(plates.front().scene))
	var era: String = Seasons.current_era(state) if here else entry.era
	var title: String = entry.title
	if here and entry.has("titleFlag") and not state.worldFlags.get(entry.titleFlag, false):
		title = entry.openingTitle
	var completed: Dictionary = db.get("CHAPTER_MEMORIES", {}).get(entry.id, {})
	var known: bool = not completed.is_empty() and state.worldFlags.get(completed.flag, false)
	write(leaf, "Chapter", title, Ink.JADE if here else Ink.GOLD).add_theme_font_override("font", Ink.heading())
	write(leaf, "Status", "当前时节" if here else "已历", Ink.JADE if here else Ink.MUTED)
	write(leaf, "Date", "%s　·　%s" % [era, entry.year.get_slice("·", 0)], Ink.MUTED)
	write(leaf, "Places", _places(entry.id), Ink.GOLD)
	write(leaf, "Summary", Lore.text(completed.text if known else entry.summary))


func _places(season: String) -> String:
	var places := PackedStringArray()
	for region in db.MAPS.values():
		if ui.atlas.recorded(state, region.id, season):
			places.append(Regions.display_name(region, state))
	return "　/　".join(places)


func _roster() -> void:
	var entries := Companions.new(db).archive(state)
	var companions := grid(list)
	for entry in entries:
		if entry.companion:
			_portray(companions, entry)
	if entries.size() > state.party.size():
		text_line(list, "江湖故人", 21, Ink.GOLD)
		var old_friends := grid(list)
		for entry in entries:
			if not entry.companion:
				_portray(old_friends, entry)
	foot("出阵与候阵同伴都在册。换人、换装和修习，请翻到武学行囊。")


func _portray(group: GridContainer, entry: Dictionary) -> void:
	var portrait: Texture2D = host.portrait(entry.person) if not entry.person.id.is_empty() else null
	card(group, entry.name, portrait, Ink.GOLD, entry.status, entry.place,
			Lore.text(entry.detail), Lore.text(entry.note), entry.companion)


func _known(entry: Dictionary) -> bool:
	for key in entry.get("flags", []):
		if state.worldFlags.get(key, false):
			return true
	return false


## 按实际完成时节分卷。旧卷若只记下已办、不知是在冬夜还是春日，保留地名。
func _memories() -> Array[Dictionary]:
	var groups := {}
	for event in db.WORLD_FLAGS_META:
		if not state.worldFlags.get(event.key, false):
			continue
		var entry: Dictionary = event.duplicate()
		var season: String = event.season
		var date := ""
		if event.has("springFlag") and state.currentSeason != "T0":
			if not state.worldFlags.has(event.springFlag):
				date = "涿郡旧事"
			elif state.worldFlags[event.springFlag]:
				season = "T1"
		if event.key in ["FLAG_GAOSHUN_BOND", "FLAG_CHANGAN_SAVED"]:
			date = Seasons.current_era(state)
		entry.date = date if not date.is_empty() else ui.atlas.era(season)
		if not groups.has(season):
			groups[season] = []
		groups[season].append(entry)
	var entries: Array[Dictionary] = []
	for chapter in db.TIMELINE:
		entries.append_array(groups.get(chapter.id, []))
	return entries


func _flags() -> void:
	var entries := _memories()
	var hints := 0
	for clue in db.get("MOMENT_HINTS", []):
		if clue.season != state.currentSeason or state.worldFlags.get(clue.key, false):
			continue
		if not _known(clue) or state.worldFlags.get(clue.get("closed", ""), false):
			continue
		hints += 1
		var note: String = clue.text
		for update in clue.get("updates", []):
			if state.worldFlags.get(update.flag, false):
				note = update.text
		card(side, clue.title, null, Ink.GOLD, "待察", "", "", note)
	if hints == 0:
		body_text(side, "行经此间，一言一行皆有回响。途中遇到的机缘，会随你的选择记在这里。", 18)
		card(side, "此行所历", null, Ink.GOLD, "", Seasons.current_era(state),
				"%d 桩机缘" % entries.size(), "")
	if entries.is_empty():
		body_text(list, "卷首尚空，旅途才刚开始。", 20, Ink.MUTED)
	for i in range(entries.size() - 1, -1, -1):
		var event: Dictionary = entries[i]
		var major: bool = event.get("major", false)
		card(list, event.label, null, Ink.GOLD if major else Ink.JADE, "改命" if major else "行迹",
				event.date, "", Lore.text(event.desc), major)
	foot("已历之事按卷次倒列。眼前尚有转机的，只留一笔见闻。")
