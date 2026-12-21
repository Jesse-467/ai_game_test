extends RefCounted
## 行囊、商铺、山河志和饮食共用的容器控件。交互交由原生按钮负责，
## 标题、纸纹、图标和排版容器一律不拦截鼠标。

const Ink = preload("res://ui/ink.gd")
const CARD = preload("res://menus/scenes/LedgerCard.tscn")
const TILE = preload("res://menus/scenes/RosterTile.tscn")
const INDEX_ROLL = preload("res://menus/scenes/IndexRoll.tscn")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const ACTIVE := Color("214d43c4")
const PINE := Color("548678")
const SEAL := Color("9a3e31")
const TIER_COLOR := {
	"low": Ink.TEXT, "mid": Ink.BLUE, "epic": Color("e3b9ff"), "high": Ink.GOLD
}

var ui
var host
var db: Dictionary
var state: Dictionary
var sheet: Control
var side: VBoxContainer
var tools: VBoxContainer
var list: VBoxContainer
var tray: HBoxContainer


func setup(controller, page: Control = null) -> void:
	ui = controller
	host = ui.host
	db = host.db
	state = host.state
	if page:
		_bind_sheet(page)


func _bind_sheet(page: Control) -> void:
	sheet = page
	side = page.get_node("%Side")
	tools = page.get_node("%Tools")
	list = page.get_node("%List")
	tray = page.get_node("%Tray")


func landscape() -> Texture2D:
	var location: Dictionary = db.MAPS[state.currentMapId]
	var area: String = location.get("parentMap", location.id)
	for entry in db.ARCHIVE_ART.get(state.currentSeason, []):
		if entry.get("map", "") == area:
			return host.painting(entry.scene)
	return host.backdrop("oil_lamp")


func foot(message: String, color := Ink.MUTED) -> void:
	write(sheet, "Foot", message, color)


## 左侧名录单独滚动。页码和焦点均以真实列表为准，长目录不改变右页宽度。
func index_roll() -> VBoxContainer:
	var roll: ScrollContainer = INDEX_ROLL.instantiate()
	side.add_child(roll)
	ui.scroller = roll
	return roll.get_node("%Entries") as VBoxContainer


static func write(node: Node, field: String, value: String, tint := Ink.TEXT) -> Label:
	var label: Label = node.get_node("%" + field)
	label.visible = not value.is_empty()
	label.add_theme_color_override("font_color", tint)
	label.text = value
	return label


static func image(node: Node, field: String, texture: Texture2D) -> TextureRect:
	var icon: TextureRect = node.get_node("%" + field)
	icon.visible = texture != null
	icon.texture = texture
	return icon


static func action_button(b: Button, handler: Callable, primary := false, px := 17) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = b.custom_minimum_size.max(Vector2(44, 44))
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", px)
	Ink.style_button(b, primary)
	if handler.is_valid():
		b.pressed.connect(handler)
	else:
		b.disabled = true
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW


static func button(parent: Control, id: String, caption: String, handler: Callable,
		primary := false, px := 17) -> Button:
	var b := Button.new()
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_button(b, handler, primary, px)
	parent.add_child(b)
	b.text = caption
	return b


static func text_line(parent: Control, value: String, px := 17, color := Ink.TEXT,
		align: HorizontalAlignment = LEFT, expand := false) -> Label:
	var label := Ink.label("", px, color, align)
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	label.text = value
	return label


static func body_text(parent: Control, value: String, px := 17, tint := Ink.TEXT) -> Label:
	var label := Ink.label("", px, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 2)
	parent.add_child(label)
	label.text = value
	return label


static func row(parent: Control, gap := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h


static func grid(parent: Control, columns := 2) -> GridContainer:
	var layout := GridContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.columns = columns
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("h_separation", 12)
	layout.add_theme_constant_override("v_separation", 12)
	parent.add_child(layout)
	return layout


## 卡片一律让容器根据正文和按钮实际最小尺寸计算行高。
static func card(parent: Control, title: String, art: Texture2D, color: Color,
		tag: String, byline: String, highlight: String, description: String, active := false) -> PanelContainer:
	var block: PanelContainer = CARD.instantiate()
	var edge := PINE if active else Color(color, 0.29)
	var fill := ACTIVE if active else Color("19354182")
	block.add_theme_stylebox_override("panel", Ink.box(fill, edge, 1, 13))
	parent.add_child(block)
	image(block, "Image", art)
	write(block, "Heading", title, color)
	write(block, "Tag", tag, Ink.JADE if active else Ink.MUTED)
	write(block, "Byline", byline, Ink.BLUE)
	write(block, "Highlight", highlight, Ink.GOLD)
	write(block, "Description", description)
	block.get_node("%Actions").hide()
	return block


static func actions(block: Control) -> HBoxContainer:
	var area: HBoxContainer = block.get_node("%Actions")
	area.show()
	return area


static func tile(parent: Control, id: String, title: String, note: String, badge: String,
		art: Texture2D, handler: Callable, active := false, color := Ink.TEXT) -> Button:
	var b: Button = TILE.instantiate()
	b.name = id
	action_button(b, handler, active)
	parent.add_child(b)
	image(b, "Image", art)
	write(b, "Title", title, Ink.GOLD if active else color)
	write(b, "Caption", note, Ink.MUTED)
	write(b, "Tag", badge, Ink.JADE if active else Ink.BLUE)
	return b
