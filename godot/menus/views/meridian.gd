extends "res://menus/views/widgets.gd"
## 显示与修炼共用同一开放条件。只有完成相应传授，才逐脉展开高阶穴位。

const Training = preload("res://menus/domain/training.gd")
const Review = preload("res://menus/views/review.gd")
const TONES := {"du": Ink.RED, "ren": Ink.JADE, "qiao": Ink.BLUE}


func build(hero: Dictionary, _stats: Dictionary) -> void:
	var total := 0
	for branch in db.MERIDIAN_TREE:
		var nodes: Array[Dictionary] = []
		for node in branch.nodes:
			if not Training.visible_point(state, node):
				break
			nodes.append(node)
		if not nodes.is_empty():
			_branch(branch, nodes, hero)
			total += nodes.size()
	var label := "已通 %d / %d 穴" % [hero.meridians.size(), total]
	text_line(tools, label + "　　 各脉依次贯通，所耗修为由全队共用。", 18, Ink.GOLD)
	var hint := "督、任、跷三脉各成一路。选穴查看变化，确认后才扣修为。"
	if state.worldFlags.get("FLAG_T4_WANGYUE_TAUGHT", false):
		hint = "王越点拨后，奇经第三重已开。各路须先通前穴。"
	elif state.worldFlags.get("FLAG_T2_PLAGUE_CURED", false):
		hint = "华佗传功后，奇经第二重已开。各路须先通前穴。"
	foot(hint)


func _branch(branch: Dictionary, nodes: Array[Dictionary], hero: Dictionary) -> void:
	var color: Color = TONES.get(branch.key, Ink.GOLD)
	text_line(list, branch.branch, 20, color)
	var columns := grid(list, nodes.size())
	var previous := {}
	var remaining := 0
	for point in nodes:
		var ready: bool = point.id in hero.meridians
		var allowed: bool = previous.is_empty() or previous.id in hero.meridians
		if not ready:
			remaining += int(point.cost)
		var tag := "已通" if ready else ("可通" if allowed and state.exp >= point.cost else "待通")
		var route := "连通至此共需 %d 修为" % remaining if not ready and not allowed else ""
		var leaf := card(columns, point.name, null, color if allowed else Ink.MUTED,
				tag, route, "", point.bonusText, ready)
		var key := "point_" + str(point.id)
		if ready:
			button(actions(leaf), key, "已贯通", Callable())
		elif not allowed:
			var lock := button(actions(leaf), key, "先通" + previous.name, Callable(), false, 16)
			lock.tooltip_text = "先打通【%s】" % previous.name
		else:
			var act: Callable = ui.review_action(_consider.bind(hero.id, point))
			var balance := int(state.exp) - int(point.cost)
			var text := "贯通　·　%d 修为" % point.cost if balance >= 0 else "尚差 %d 修为" % -balance
			var spend := button(actions(leaf), key, text, act, balance >= 0)
			spend.tooltip_text = "贯通%s后\n%s" % [point.name, ui.compare.point(hero, point.id)]
		previous = point


func _consider(page: Review, actor_id: String, point: Dictionary) -> void:
	var hero: Dictionary = host.member(actor_id)
	page.head(hero.name + "　·　经脉贯通", point.name, host.portrait(hero))
	page.expense(state.exp, point.cost, "修为")
	page.line(point.bonusText, Ink.GOLD, 21)
	page.line("贯通前后", Ink.MUTED)
	page.forecast(ui, hero, ui.compare.point_changes(hero, point.id))
	page.line("仅为%s贯通此穴，所用修为由全队共用。" % hero.name, Ink.BLUE, 17)
	page.commit("确认贯通", ui.training.open_point.bind(actor_id, point.id))
