extends Control
## 武学行囊、行脚图、山河志、商店的统一入口。
## 页面只组装控件与意图，菜单在收到成功回执后统一处理存档和界面反馈。

const Ink = preload("res://ui/ink.gd")
const Training = preload("res://menus/domain/training.gd")
const Inventory = preload("res://menus/domain/inventory.gd")
const Market = preload("res://menus/domain/market.gd")
const Atlas = preload("res://menus/domain/atlas.gd")
const Outcome = preload("res://menus/domain/outcome.gd")
const Comparison = preload("res://menus/domain/comparison.gd")
const Stock = preload("res://dining/stock.gd")
const Cultivation = preload("res://menus/views/cultivation.gd")
const Shop = preload("res://menus/views/shop.gd")
const Chronicle = preload("res://menus/views/chronicle.gd")
const Routes = preload("res://menus/views/routes.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const Review = preload("res://menus/views/review.gd")
const REVIEW_SHEET = preload("res://menus/scenes/MenuReview.tscn")

const PAGES := {
	"cultivation": Cultivation,
	"shop": Shop,
	"chronicle": Chronicle,
	"map": Routes,
}

var host
var kind := ""
var shop_id := ""
var hero_id := "protagonist"
var training_tab := "skills"
var chronicle_tab := "timeline"
var last_journal_tab := "timeline"
var evidence_id := ""
var evidence_filter := "all"
var pinned_evidence := ""
var bag_filter := "all"
var skill_filter := "all"
var shop_filter: String:
	get: return _shelves.get(shop_id, "all")
var returning_to_shop: bool:
	get: return not _return_vendor.is_empty()
var riding: bool:
	get: return not _destination.is_empty()
var training: Training
var bag: Inventory
var market: Market
var atlas: Atlas
var compare: Comparison
var scroller: ScrollContainer

var _page
var _revision := 0
var _pressed_revision := -1
var _origin := ""
var _destination := ""
var _season := ""
var _return_vendor := ""
var _vendor_focus := ""
var _scrolls := {}
var _shelves := {}
var _display_region := ""
var _display_season := ""
var _pending_focus := ""
var _keys := PageFocus.new()
var _review: Review
var _review_origin := ""
var _browsed: PanelContainer
var _browsed_id := ""
var _resting: StyleBox


func _same_page(revision: int) -> bool:
	return revision == _revision and _display_region == host.state.currentMapId \
			and _display_season == host.state.currentSeason and host.state.get("pendingStory", "").is_empty()


func blocks_shortcuts() -> bool:
	return _review != null


func control_context() -> String:
	if blocks_shortcuts():
		return "review"
	if riding:
		return "riding"
	match kind:
		"cultivation": return "roster"
		"shop": return "shop"
	return "pages"


## 设备切换只更新文案。原选择、试穿人、弹窗上下文和卷动位置都保留。
func set_gamepad(enabled: bool) -> void:
	if _page and _page.has_method("set_gamepad"):
		_page.set_gamepad(enabled)
	if _review:
		_review.set_gamepad(enabled)


func _ready() -> void:
	set_process(false)
	visibility_changed.connect(_visibility_changed)
	get_window().focus_exited.connect(_interrupt)


func setup(port) -> void:
	host = port
	training = Training.new(port.db)
	bag = Inventory.new(port.db)
	market = Market.new(port.db, bag)
	atlas = Atlas.new(port.db)
	compare = Comparison.new(port.stats)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func open(section: String, vendor: String = "") -> void:
	if _review:
		return
	if section == "map" and not atlas.can_unroll(host.state):
		if atlas.is_interior(host.state.currentMapId):
			host.toast("先从南门回到涿郡街上，再展开行脚图。")
		return
	_remember()
	if section == "casebook":
		section = "chronicle"
		chronicle_tab = "casebook"
	elif section == "chronicle":
		chronicle_tab = last_journal_tab
	elif section == "lineup":
		section = "cultivation"
		training_tab = "lineup"
	if not PAGES.has(section):
		return
	if section == "shop" and not _vendor_here(vendor):
		return
	_return_vendor = ""
	_vendor_focus = ""
	if section == "chronicle":
		evidence_id = ""
		evidence_filter = "all"
		pinned_evidence = ""
		_scrolls.erase("chronicle/casebook")
	if section == "cultivation":
		if host.state.party.is_empty():
			return
		if host.member(hero_id).is_empty():
			hero_id = host.state.party[0].id
		if kind == "shop":
			_return_vendor = shop_id
			_vendor_focus = _keys.current_name()
			training_tab = "equipment"
			bag_filter = "supply" if shop_id == "shadow_shop" else "all"
	kind = section
	shop_id = vendor
	show()
	_render()


func on_key(event: InputEventKey) -> void:
	if kind.is_empty() or riding or not is_visible_in_tree() or not event.pressed or event.echo:
		return
	if _review:
		_review.on_key(event)
		return
	if not _pending_focus.is_empty():
		_restore_focus(_revision)
	if kind == "cultivation" and event.keycode in [KEY_Q, KEY_E]:
		_cycle_hero(-1 if event.keycode == KEY_Q else 1)
		return
	if kind == "cultivation" and training_tab == "skills" and _browse_shortcut(event.keycode):
		return
	var version := _revision
	var section := kind
	var target := _keys.current_name()
	var first := "shop_bag" if kind == "shop" else "Tabs"
	if kind != "chronicle" or not _page.move_across(event.keycode, _keys):
		_keys.handle(self, event, first, scroller)
	# 动作可能重新装订整页。按稳定控件名接续，不把回车转交给同处的另一件商品。
	if _revision != version and kind == section:
		_resume_focus(_after_change(target))


## 和战斗保持同一顺序，只翻看招式，不调用精进、穿脱或出招。
func _browse_shortcut(key: Key) -> bool:
	if key == KEY_DOWN:
		# 快捷招位和两列功法卡片的横向位置无关。向下时只落到该招的携带键。
		var target := _keys.current_name()
		var id := target.trim_prefix("ready_") if target.begins_with("ready_") else ""
		if target.is_empty():
			id = _browsed_id
		_clear_mark()
		if not id.is_empty():
			if _keys.restore(self, "equip_" + id) == null:
				reveal_carried(id, true)
			return true
	elif key == KEY_TAB or PageFocus.AXIS.has(key) or key in PageFocus.PAGES:
		_clear_mark()
	var slot := -1
	if key >= KEY_1 and key <= KEY_4:
		slot = key - KEY_1
	elif key >= KEY_KP_1 and key <= KEY_KP_4:
		slot = key - KEY_KP_1
	if slot < 0:
		return false
	var moves: Array = host.member(hero_id).get("equippedSkills", [])
	if slot >= moves.size():
		_clear_mark()
		_keys.clear()
		host.toast("第 %d 招位尚空。" % (slot + 1))
		return true
	var quick := _keys.restore(self, "ready_" + moves[slot]) as Button
	if quick:
		quick.pressed.emit()
	return true


## 旧位置变为反向指令时，焦点回到人物、书签或分类。撤回对照页没有变更，仍回原按钮。
func _after_change(target: String) -> String:
	if kind != "cultivation":
		return target
	if target.begins_with("roster_") or target.begins_with("replace_"):
		return "hero_" + hero_id
	if target.begins_with("equip_"):
		var id := target.trim_prefix("equip_")
		return "ready_" + id if id in host.member(hero_id).equippedSkills else "skills_" + skill_filter
	if target.begins_with("trade_"):
		return "bag_" + bag_filter
	return target


func _resume_focus(target: String) -> void:
	if not target.is_empty():
		_pending_focus = target
		_restore_focus.call_deferred(_revision)


func _restore_focus(revision: int) -> void:
	if not _same_page(revision) or _pending_focus.is_empty():
		return
	var control_name := _pending_focus
	_pending_focus = ""
	if _keys.active() or not is_visible_in_tree():
		return
	if _keys.restore(self, control_name) != null:
		return
	# 原物品已穿戴入槽或秘方已耗尽。停在当前分类，下一键仍能从这里浏览行囊。
	if kind == "cultivation" and training_tab == "equipment":
		_keys.restore(self, "bag_" + bag_filter)
	elif kind == "cultivation" and training_tab == "skills":
		_keys.restore(self, "skills_" + skill_filter)
	elif kind == "shop":
		# 可能已售罄或被筛掉。焦点只给原分类或行囊，不能转交给另一项交易。
		if _keys.restore(self, "stock_" + shop_filter) == null:
			_keys.restore(self, "shop_bag")
	else:
		_keys.restore(self, "Tabs")


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# 地名预览只认一种输入。移动指针后解除键盘目的地，避免按回车走到另一个地方。
	if kind == "map" and not riding and event is InputEventMouseMotion and not event.relative.is_zero_approx():
		var focus := _keys.current_name()
		if focus.begins_with("travel_") or focus.begins_with("remember_"):
			_keys.clear()
	if event is InputEventMouseButton and event.pressed:
		if _review:
			_review.clear_focus()
			if event.button_index == MOUSE_BUTTON_RIGHT:
				get_viewport().set_input_as_handled()
				dismiss()
				return
		# 鼠标已改选或开始翻页，不能让尚在等待容器排版的旧请求抢回焦点。
		_pending_focus = ""
		_keys.clear()
		_clear_mark()
		if event.button_index == MOUSE_BUTTON_LEFT:
			# 首次点击可能已经扣费、换人或穿戴。双击的第二下不能操作新一页同位置的指令。
			if event.double_click and _pressed_revision != _revision:
				get_viewport().set_input_as_handled()
			_pressed_revision = _revision


func close() -> void:
	_remember()
	_stop_ride()
	_return_vendor = ""
	_vendor_focus = ""
	kind = ""
	shop_id = ""
	hide()
	_clear()


func dismiss() -> void:
	host.sound("click")
	if _review:
		var target := _review_origin
		_release_review()
		_resume_focus(target)
		return
	if kind == "cultivation" and returning_to_shop and _vendor_here(_return_vendor):
		var focus := _vendor_focus
		open("shop", _return_vendor)
		_resume_focus(focus)
		return
	close()


func view_bag() -> void:
	if kind == "shop":
		host.sound("click")
		open("cultivation")


func filter_bag(key: String) -> void:
	if kind != "cultivation" or training_tab != "equipment" or key == bag_filter:
		return
	host.sound("click")
	_remember()
	bag_filter = key
	_render()


func filter_shop(key: String) -> void:
	if kind != "shop" or key == shop_filter:
		return
	host.sound("click")
	_remember()
	_shelves[shop_id] = key
	_render()


func filter_skills(key: String) -> void:
	if kind != "cultivation" or training_tab != "skills" or key == skill_filter:
		return
	host.sound("click")
	_remember()
	skill_filter = key
	_render()


## 当前筛选没有这门随身武学时，先翻回携带页，再让新一页的同名书签定位。
func reveal_carried(id: String, reach_action := false) -> void:
	if kind != "cultivation" or training_tab != "skills" or skill_filter == "ready":
		return
	_remember()
	skill_filter = "ready"
	_render(0)
	_reveal_carried.call_deferred(id, _revision, reach_action)


func _reveal_carried(id: String, revision: int, reach_action: bool) -> void:
	if not _same_page(revision) or _review or not is_visible_in_tree():
		return
	if reach_action:
		_keys.restore(self, "equip_" + id)
		return
	var quick := _keys.restore(self, "ready_" + id) as Button
	if quick:
		quick.pressed.emit()


func _clear_mark() -> void:
	if is_instance_valid(_browsed) and _resting:
		_browsed.add_theme_stylebox_override("panel", _resting)
	_browsed = null
	_resting = null
	_browsed_id = ""


func browse_skill(id: String, card: PanelContainer) -> void:
	if kind != "cultivation" or training_tab != "skills" or not is_instance_valid(scroller):
		return
	if not is_instance_valid(card) or not scroller.is_ancestor_of(card):
		return
	_clear_mark()
	_browsed = card
	_browsed_id = id
	_resting = card.get_theme_stylebox("panel")
	var ink := _resting.duplicate() as StyleBoxFlat
	if ink:
		ink.border_color = Ink.GOLD
		ink.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", ink)
	scroller.ensure_control_visible(card)
	host.sound("click")


func select_hero(id: String) -> void:
	if kind != "cultivation" or hero_id == id or host.member(id).is_empty():
		return
	host.sound("click")
	_remember()
	hero_id = id
	_render()


func _cycle_hero(step: int) -> void:
	var party: Array = host.state.party
	if party.size() < 2:
		return
	for index in party.size():
		if party[index].id == hero_id:
			var id: String = party[posmod(index + step, party.size())].id
			select_hero(id)
			_resume_focus("hero_" + id)
			return


func switch_tab(id: String) -> void:
	_remember()
	if kind == "cultivation" and Cultivation.TABS.has(id):
		training_tab = id
	elif kind == "chronicle" and Chronicle.TABS.has(id):
		chronicle_tab = id
		if id != "casebook":
			last_journal_tab = id
	else:
		return
	host.sound("click")
	_render()


func examine(id: String) -> void:
	if kind != "chronicle" or chronicle_tab != "casebook" or evidence_id == id:
		return
	evidence_id = id
	host.sound("click")
	_render(scroller.scroll_vertical if is_instance_valid(scroller) else 0)


func filter_evidence(key: String) -> void:
	if kind != "chronicle" or chronicle_tab != "casebook" or evidence_filter == key:
		return
	host.sound("click")
	evidence_filter = key
	_scrolls.erase("chronicle/casebook")
	_render(0)


func pin_evidence(id: String) -> void:
	if kind != "chronicle" or chronicle_tab != "casebook" or id != evidence_id:
		return
	if id.is_empty() or id not in host.state.get("evidenceBag", []):
		return
	pinned_evidence = id if pinned_evidence.is_empty() else ""
	host.sound("click")
	_render(scroller.scroll_vertical if is_instance_valid(scroller) else 0)


func evidence_action(id: String) -> Callable:
	return _open_evidence.bind(id, _revision)


func _open_evidence(id: String, revision: int) -> void:
	if not _same_page(revision) or kind != "chronicle" or chronicle_tab != "casebook":
		return
	if id != evidence_id or id not in host.state.get("evidenceBag", []) or not host.can_open_evidence(id):
		return
	close()
	host.sound("click")
	host.open_evidence(id)


func supply_action(id: String) -> Callable:
	return _taste.bind(id, _revision)


## 饮食界面自行处理用量。返回时保留队员、行囊筛选、卷动位置和商铺返回入口。
func _taste(id: String, revision: int) -> void:
	if _review or not _same_page(revision) or kind != "cultivation" or training_tab != "equipment":
		return
	var dish: String = host.db.ITEMS.get(id, {}).get("dining", "")
	if host.db.DINING.dishes.get(dish, {}).get("stock") != id or Stock.count(host.state, id) < 1:
		return
	var vendor := _return_vendor
	var vendor_focus := _vendor_focus
	var focus := _keys.current_name()
	close()
	host.sound("click")
	host.dine(dish, _resume_bag.bind(vendor, vendor_focus, focus, _revision))


func _resume_bag(_result: Dictionary, vendor: String, vendor_focus: String, focus: String, revision: int) -> void:
	if not _same_page(revision) or not is_inside_tree() or host.member(hero_id).is_empty():
		return
	kind = "cultivation"
	_return_vendor = vendor if _vendor_here(vendor) else ""
	_vendor_focus = vendor_focus if returning_to_shop else ""
	show()
	_render()
	_resume_focus(focus)


func ride_action(id: String) -> Callable:
	return _depart.bind(id, _revision)


func _depart(id: String, revision: int) -> void:
	if riding or not _same_page(revision) or not _map_active() or not atlas.can_travel(host.state, id):
		return
	if not _page.depart(host.state.currentMapId, id):
		return
	_origin = host.state.currentMapId
	_destination = id
	_season = host.state.currentSeason
	host.sound("SFX_WIND")
	set_process(true)


func _map_active() -> bool:
	return (kind == "map" and is_inside_tree() and is_visible_in_tree()
			and not is_queued_for_deletion() and atlas.can_unroll(host.state))


func _process(delta: float) -> void:
	if not riding:
		return
	if (not _map_active() or host.state.currentMapId != _origin or host.state.currentSeason != _season
			or not atlas.can_travel(host.state, _destination)):
		close()
		return
	if not _page.advance(delta):
		return
	# 切区只在此处提交一次。无脱离窗口生命周期的 await、定时器或延迟回调。
	var id := _destination
	close()
	host.travel(id)


func _visibility_changed() -> void:
	if not is_visible_in_tree():
		_interrupt()


func _interrupt() -> void:
	_pending_focus = ""
	_keys.clear()
	if _review:
		_review.clear_focus()
	if riding:
		close()


func _stop_ride() -> void:
	set_process(false)
	_origin = ""
	_destination = ""
	_season = ""


func _vendor_here(id: String) -> bool:
	return market.available(host.state, id)


func order_action(id: String) -> Callable:
	return _order_drink.bind(id, _revision)


func _order_drink(id: String, revision: int) -> void:
	if _review or kind != "shop" or not _same_page(revision) or not _vendor_here(shop_id):
		return
	var vendor := shop_id
	var dish: Dictionary = host.db.DINING.dishes.get(id, {})
	if dish.get("vendor", "") != vendor:
		return
	var focus := _keys.current_name()
	close()
	host.sound("click")
	host.dine(id, _resume_shop.bind(vendor, focus, _revision))


func _resume_shop(_result: Dictionary, vendor: String, focus: String, revision: int) -> void:
	if _same_page(revision) and _vendor_here(vendor) and is_inside_tree():
		open("shop", vendor)
		_resume_focus(focus)


## 只在玩家要求比较或即将花费时生成对照页，翻看同伴不重建底下的名册。
func review_action(describe: Callable) -> Callable:
	return _show_review.bind(describe, _revision)


func _show_review(describe: Callable, revision: int) -> void:
	if _review or not _same_page(revision) or not is_visible_in_tree():
		return
	_review_origin = _keys.current_name()
	_keys.clear()
	_pending_focus = ""
	_pressed_revision = -1
	_review = REVIEW_SHEET.instantiate()
	add_child(_review)
	var source := _review.get_instance_id()
	_review.canceled.connect(_cancel_review.bind(source))
	_review.accepted.connect(_apply_review.bind(revision, source))
	describe.call(_review)
	_review.present(host.using_gamepad())
	host.sound("click")


func _cancel_review(source: int) -> void:
	if _review and _review.get_instance_id() == source:
		dismiss()


func _apply_review(command: Callable, revision: int, source: int) -> void:
	if not _review or _review.get_instance_id() != source or not is_visible_in_tree():
		return
	var target := _review_origin
	_release_review()
	if not _same_page(revision):
		return
	_execute(command, revision)
	_resume_focus(_after_change(target) if _revision != revision else target)


func _release_review() -> void:
	if not _review:
		return
	_review.clear_focus()
	remove_child(_review)
	_review.queue_free()
	_review = null
	_review_origin = ""
	_pressed_revision = -1


## 重绘后旧控件可能仍在事件队列中。过期的命令不得再次扣钱或修为。
func action(command: Callable) -> Callable:
	return _execute.bind(command, _revision)


func _execute(command: Callable, revision: int) -> void:
	if _review or kind.is_empty() or not _same_page(revision):
		return
	var result: Outcome = command.call(host.state)
	if not result.sound.is_empty():
		host.sound(result.sound)
	if not result.notice.is_empty():
		host.toast(result.notice)
	if result.changed:
		var offset := scroller.scroll_vertical if is_instance_valid(scroller) else 0
		host.refresh()
		host.save_game(true)
		_render(offset)


func _scroll_key() -> String:
	match kind:
		"cultivation":
			var part := bag_filter if training_tab == "equipment" else ""
			if training_tab == "skills":
				part = skill_filter
			return "/".join(["cultivation", hero_id, training_tab, part])
		"chronicle":
			if chronicle_tab == "casebook":
				return "chronicle/casebook"
			if chronicle_tab == "flags":
				return ""
			return "/".join(["chronicle", chronicle_tab, host.state.currentSeason])
		"shop":
			return "/".join(["shop", shop_id, shop_filter])
	return ""


func _remember() -> void:
	var key := _scroll_key()
	if not key.is_empty() and is_instance_valid(scroller):
		_scrolls[key] = scroller.scroll_vertical


func _render(offset: int = -1) -> void:
	_clear()
	_display_region = host.state.currentMapId
	_display_season = host.state.currentSeason
	_page = PAGES[kind].new()
	_page.setup(self)
	_page.build()
	set_gamepad(host.using_gamepad())
	if offset < 0:
		offset = _scrolls.get(_scroll_key(), 0)
	if offset > 0 and is_instance_valid(scroller):
		# ScrollContainer 在布局完成后才知道滚动范围。
		scroller.set_deferred("scroll_vertical", offset)


func _clear() -> void:
	_release_review()
	_pending_focus = ""
	_keys.clear()
	_clear_mark()
	_stop_ride()
	_revision += 1
	scroller = null
	_page = null
	Ink.clear(self)
