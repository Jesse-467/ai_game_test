extends "res://menus/views/folio.gd"
## 年表、列传与改命录按本次经历展开。尚未发生的结局、隐藏角色与密室不预告。

const Companions = preload("res://menus/domain/companions.gd")
const ChronicleIndex = preload("res://menus/domain/chronicle_index.gd")
const Lore = preload("res://menus/views/lore.gd")
const Casebook = preload("res://menus/views/casebook.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const Reader = preload("res://menus/views/chronicle_reader.gd")
const QuestCopy = preload("res://ui/quest_copy.gd")
const YEAR = preload("res://menus/scenes/TimelineLeaf.tscn")
const SHELF = preload("res://menus/scenes/ChronicleShelf.tscn")
const TABS := {
	"timeline": "时节年表", "roster": "人物列传", "flags": "改命录", "casebook": "证物袋"
}

var _book: Casebook
var _index: ChronicleIndex
var _reader: Reader
var _contents: VBoxContainer
var _now: Label
var _quest := ""


func build() -> void:
	if ui.chronicle_tab == "flags":
		_index = ChronicleIndex.new(db, state, ui.atlas)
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
	if _book:
		return _book.move_across(key, focus)
	return _reader != null and _reader.navigate(key, focus, ui)


func set_gamepad(enabled: bool) -> void:
	super.set_gamepad(enabled)
	if _book:
		_book.set_gamepad(enabled)
		return
	if _now and not _quest.is_empty():
		_now.text = "眼下所向　" + QuestCopy.for_display(_quest, enabled)
	if _reader:
		foot("方向键左回目录，选一项按 A 翻阅，上下读卷。" if enabled else
				"按 ← 回目录，选一项按 → 或回车翻阅。上下读卷，Page Up / Page Down 翻页。")


func _summary() -> String:
	match ui.chronicle_tab:
		"timeline": return "光和六年冬起　·　江湖行记"
		"roster": return "萍水相逢，亦是前缘"
		"casebook": return "过目手中物证与证词"
		_: return "已记录 %d 桩机缘" % _index.total


## 左栏始终保留跳转位置。正文是只读长卷，仍交由主卷的滚动容器保存阅读进度。
func _shelf(title: String, note: String) -> void:
	var shelf: VBoxContainer = SHELF.instantiate()
	side.add_child(shelf)
	write(shelf, "Kind", title, Ink.GOLD).add_theme_font_override("font", Ink.heading())
	write(shelf, "Depth", note, Ink.JADE)
	var roll: ScrollContainer = shelf.get_node("%Contents")
	_contents = roll.get_node("%Entries")
	_reader = Reader.new(sheet.get_node("%Scroll"), roll)


func _bookmark(title: String, note: String, paper: PanelContainer, portrait: Texture2D = null) -> void:
	var key := "read_%d" % _contents.get_child_count()
	var entry := tile(_contents, key, title, note, "", portrait, _reader.jump.bind(key, paper))
	entry.tooltip_text = title + "　·　" + note
	_reader.register(entry)


func _timeline() -> void:
	_shelf("时节索引", "自光和六年起")
	_quest = host.quest_text()
	for index in range(db.TIMELINE.size() - 1, -1, -1):
		var entry: Dictionary = db.TIMELINE[index]
		var order: int = ui.atlas.compare_season(entry.id, state.currentSeason)
		if order > 0:
			continue
		_year(entry, order == 0)


func _year(entry: Dictionary, here: bool) -> void:
	var leaf: PanelContainer = YEAR.instantiate()
	list.add_child(leaf)
	leaf.add_theme_stylebox_override("panel", Ink.box(ACTIVE if here else Color("19354182"), PINE if here else Ink.LINE, 1, 13))
	# 只取当幕开篇的实景。未走到的关隘、密室和未发生的战事不作插图。
	var plates: Array = db.ARCHIVE_ART.get(entry.id, [])
	if not plates.is_empty():
		image(leaf, "Print", host.painting(plates.front().scene))
	var era: String = Seasons.current_era(state) if here else entry.era
	var title := ChronicleIndex.title(entry, state.worldFlags)
	var completed: Dictionary = db.get("CHAPTER_MEMORIES", {}).get(entry.id, {})
	var known: bool = not completed.is_empty() and state.worldFlags.get(completed.flag, false)
	write(leaf, "Chapter", title, Ink.JADE if here else Ink.GOLD).add_theme_font_override("font", Ink.heading())
	write(leaf, "Status", "当前时节" if here else "已历", Ink.JADE if here else Ink.MUTED)
	write(leaf, "Date", "%s　·　%s" % [era, entry.year.get_slice("·", 0)], Ink.MUTED)
	write(leaf, "Places", _places(entry.id), Ink.GOLD)
	write(leaf, "Summary", Lore.text(completed.text if known else entry.summary))
	if here:
		_now = write(leaf, "Now", _quest, Ink.JADE)
	_bookmark(title, era, leaf)


func _places(season: String) -> String:
	var places := PackedStringArray()
	for region in db.MAPS.values():
		if ui.atlas.recorded(state, region.id, season):
			places.append(Regions.display_name(region, state))
	return "　/　".join(places)


func _roster() -> void:
	var entries := Companions.new(db).archive(state)
	_shelf("相识名录", "共 %d 人" % entries.size())
	text_line(_contents, "同行　%d 人" % state.party.size(), 18, Ink.JADE)
	var companions := grid(list)
	for entry in entries:
		if entry.companion:
			_portray(companions, entry)
	if entries.size() > state.party.size():
		text_line(list, "江湖故人", 21, Ink.GOLD)
		text_line(_contents, "故人　%d 人" % (entries.size() - state.party.size()), 18, Ink.GOLD)
		var old_friends := grid(list)
		for entry in entries:
			if not entry.companion:
				_portray(old_friends, entry)


func _portray(group: GridContainer, entry: Dictionary) -> void:
	var portrait: Texture2D = host.portrait(entry.person) if not entry.person.id.is_empty() else null
	var status := Lore.text(entry.status)
	var page := card(group, entry.name, portrait, Ink.GOLD, status, Lore.text(entry.place),
			Lore.text(entry.detail), Lore.text(entry.note), entry.companion)
	_bookmark(entry.name, status, page, portrait)


func _flags() -> void:
	_shelf("往事分卷", "共 %d 桩" % _index.total)
	for id: String in _index.books:
		var book: Dictionary = _index.books[id]
		var key := "volume_" + id
		var entry := tile(_contents, key, book.heading, book.date, "%d 桩" % book.entries.size(),
				null, _open_volume.bind(id))
		entry.tooltip_text = book.heading + "　·　" + book.date
		_reader.register(entry)
	_open_volume(state.currentSeason)


## 每次只排印所选一卷。改命摘录能集中回读已改变的往事，不预告其余分支与数量。
func _open_volume(id: String) -> void:
	if not is_instance_valid(sheet) or not sheet.is_visible_in_tree() or not _index.books.has(id):
		return
	_reader.highlight("volume_" + id)
	Ink.clear(list)
	ui.scroller.scroll_vertical = 0
	var book: Dictionary = _index.books[id]
	text_line(list, book.heading, 24, Ink.GOLD)
	if id == state.currentSeason:
		for clue in _index.notes:
			card(list, clue.title, null, Ink.GOLD, "待察", "", "", Lore.text(clue.text))
	if book.entries.is_empty():
		body_text(list, "这一卷尚未落笔。途中的选择，会在此留下回响。", 19, Ink.MUTED)
	for event in book.entries:
		var major: bool = event.get("major", false)
		card(list, event.label, null, Ink.GOLD if major else Ink.JADE, "改命" if major else "行迹",
				event.date, "", Lore.text(event.desc), major)
