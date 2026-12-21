extends VBoxContainer
## 第一次打开时补齐需要的行，切换人物和分页只重新绑定这些行。
const ENTRY: PackedScene = preload("res://battle/view/BattleEntry.tscn")
const Entry = preload("res://battle/view/battle_entry.gd")

var _cursor := 0


func reset() -> void:
	_cursor = 0
	for cell in get_children():
		cell.hide()


func next() -> Entry:
	if _cursor >= get_child_count():
		add_child(ENTRY.instantiate())
	var cell: Entry = get_child(_cursor)
	_cursor += 1
	cell.show()
	return cell
