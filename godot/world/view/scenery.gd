@tool
extends RefCounted
## Shared by the district scene and the moving camera. Every sprite sits on
## a footprint. Eaves can fade locally, never the entire exterior scene.
const District = preload("res://world/district.gd")
const Waterwheel = preload("res://world/view/waterwheel.gd")
const Woodwork = preload("res://world/view/woodwork.gd")
const Iso = preload("res://world/iso.gd")
const Grid = preload("res://world/grid.gd")
const Library = preload("res://art/art_library.gd")


static func render(canvas: CanvasItem, item: District.Prop, art: Library,
		observer: Vector2 = Vector2.INF, time: float = 0.0, wheel_in_motion: bool = false) -> void:
	if item.sheet == "rail":
		Woodwork.rail(canvas, item.anchor, item.index != 1, 80.0 if item.index == 0 else 40.0, item.index == 1)
		return
	var rect := item.bounds
	var tint := Color.WHITE
	if observer.is_finite() and (item.canopy or item.depth > observer.y):
		var covered := rect.grow(-7).has_point(observer - Vector2(0, 33))
		if covered:
			tint.a = 0.40
	if item.sheet == "market" and item.index == 9:
		Waterwheel.paint(canvas, Iso.project(item.anchor), time, wheel_in_motion, tint)
		return
	var texture := art.sheets.tile(item.sheet, item.index)
	if item.shadow:
		if item.footprint.size.x >= 3 and item.sheet.begins_with("iso_"):
			# An eave casts its shadow within the base. Avoid projecting the
			# interaction rectangle outside a tent's softer painted silhouette.
			var base := Vector2(rect.get_center().x, rect.end.y - 0.21 * rect.size.y)
			shadow(canvas, base, rect.size.x * 0.84)
		else:
			shadow(canvas, Iso.project(item.anchor), rect.size.x * 0.80)
	if item.sheet == "props" and item.index == 14:
		rect.position.x += roundf(sin(time * 5.5 + item.anchor.x) * 1.5)
	draw_image(canvas, texture, rect, item.flip, tint)


static func shadow(canvas: CanvasItem, at: Vector2, width: float, opacity: float = 1.0) -> void:
	var extent := Vector2(width * 0.5, clampf(width * 0.14, 3, 29))
	canvas.draw_set_transform(at, 0.0, extent)
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(0.043, 0.063, 0.14, 0.267 * opacity))
	canvas.draw_circle(Vector2.ZERO, 0.70, Color(0.086, 0.059, 0.094, 0.14 * opacity))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_image(canvas: CanvasItem, texture: Texture2D, rect: Rect2, flip: bool, tint: Color) -> void:
	if flip:
		canvas.draw_set_transform(rect.position + Vector2(rect.size.x, 0), 0, Vector2(-1, 1))
		canvas.draw_texture_rect(texture, Rect2(Vector2.ZERO, rect.size), false, tint)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_texture_rect(texture, rect, false, tint)
