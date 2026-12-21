extends "res://menus/views/widgets.gd"
## 显示与修炼共用同一开放条件。只有完成相应传授，才逐脉展开高阶穴位。

const Training = preload("res://menus/domain/training.gd")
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
	var hint := "督、任、跷三脉各成一路。悬停穴位，可察看贯通后的变化。"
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
	for point in nodes:
		var ready: bool = point.id in hero.meridians
		var allowed: bool = previous.is_empty() or previous.id in hero.meridians
		var tag := "已通" if ready else ("可通" if allowed else "待通")
		var leaf := card(columns, point.name, null, color if allowed else Ink.MUTED,
				tag, "", "", point.bonusText, ready)
		var key := "point_" + str(point.id)
		if ready:
			button(actions(leaf), key, "已贯通", Callable())
		elif not allowed:
			var lock := button(actions(leaf), key, "需通前穴", Callable())
			lock.tooltip_text = "先打通【%s】" % previous.name
		else:
			var act: Callable = ui.training.open_point.bind(hero.id, point.id)
			var text := "贯通　·　%d 修为" % point.cost
			var spend := button(actions(leaf), key, text, ui.action(act), state.exp >= point.cost)
			spend.tooltip_text = "贯通%s后\n%s" % [point.name, ui.compare.point(hero, point.id)]
		previous = point
