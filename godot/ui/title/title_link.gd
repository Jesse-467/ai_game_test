@tool
extends Button
## 图印与短题组成一个居中的整体，热区仍由整枚按钮提供。
const Atlases = preload("res://art/atlases.gd")

@export var caption := "行旅设置":
	set(value):
		caption = value
		if is_node_ready():
			%Caption.text = caption
@export_range(0, 15) var seal_index := 8:
	set(value):
		seal_index = value
		if is_node_ready():
			%Glyph.texture = Atlases.new().tile("sigils", seal_index)


func _ready() -> void:
	%Caption.text = caption
	%Glyph.texture = Atlases.new().tile("sigils", seal_index)
