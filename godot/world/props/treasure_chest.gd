@tool
extends Node2D
## The transform in the location scene is authoritative. Both the clickable
## point and the collision footprint are derived from this same position.
const Grid = preload("res://world/grid.gd")

@export var item_id := "chest_sword"
@export var opened := false:
	set(value):
		opened = value
		if is_node_ready():
			_apply_pose()


func _ready() -> void:
	_apply_pose()


func sync(record: Dictionary) -> void:
	opened = bool(record.get(item_id, false))


func cell() -> Vector2i:
	return Grid.cell(position)


func place_record(site: Dictionary) -> void:
	site.pos = position
	site.x = cell().x
	site.y = cell().y
	site.node_item = true


func _apply_pose() -> void:
	visible = Engine.is_editor_hint() and not opened
