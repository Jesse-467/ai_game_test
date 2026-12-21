@tool
extends RefCounted
## Shared sprite regions. All rectangles are in the source texture's pixels.
## Irregular row edges keep neighboring hats, feet and banners out of a cutout.

const Actions = preload("res://art/action_frames.gd")
const Contacts = preload("res://art/foot_contacts.gd")
const SIZES := {
	"allies_stride": Vector2i(4, 6), "allies_vertical": Vector2i(4, 6),
	"wanderers_stride": Vector2i(4, 6), "wanderers_vertical": Vector2i(4, 6),
	"officials_stride": Vector2i(4, 6), "officials_vertical": Vector2i(4, 6),
	"escort_vertical": Vector2i(4, 6), "escort_walk": Vector2i(4, 6),
	"hamlet": Vector2i(3, 3), "han_interior": Vector2i(3, 3),
	"cloisters": Vector2i(3, 3), "furnishings": Vector2i(3, 3),
	"academy_snow": Vector2i.ONE, "academy": Vector2i.ONE,
	"trunk": Vector2i(2, 1),
	"journey": Vector2i(8, 4),
	"iso_houses": Vector2i(3, 3), "iso_houses_winter": Vector2i(3, 3),
	"iso_camp": Vector2i(3, 3), "iso_market": Vector2i(3, 3),
	"iso_interior": Vector2i(3, 3),
	"iso_halls": Vector2i(3, 3), "iso_halls_winter": Vector2i(3, 3),
	"skills_extra": Vector2i(2, 2),
	"arts": Vector2i(6, 4), "icons": Vector2i(5, 5), "evidence": Vector2i(5, 5),
	"terrain": Vector2i(3, 3)
}
const WIDTHS := {
	"gifts_and_seals": [[0,314,627,941,1254],
		[0,314,627,941,1254],
		[0,314,627,940,1254],
		[0,314,620,928,1254]],
	"vanguard_idle": [
		[0, 314, 627, 941, 1254],
		[0, 314, 627, 941, 1254],
		[0, 314, 616, 941, 1254],
		[0, 314, 627, 926, 1254],
	],
	"columns": [
		[0, 315, 626, 940, 1254],
		[0, 314, 627, 941, 1254],
		[0, 314, 627, 934, 1254],
		[0, 314, 627, 941, 1254],
	],
	"columns_idle": [
		[0, 316, 625, 928, 1254],
		[0, 314, 627, 941, 1254],
		[0, 314, 627, 920, 1254],
		[0, 314, 627, 926, 1254],
	],
	"evidence_journey": [
		[0, 314, 627, 941, 1254], [0, 314, 627, 941, 1254],
		[0, 314, 627, 934, 1254], [0, 314, 620, 936, 1254]
	]
}
const ROWS := {
	"allies_stride": [0,254,511,765,1023,1280,1536],
	"allies_vertical": [0,256,512,767,1022,1280,1536],
	"wanderers_stride": [0,254,509,766,1022,1279,1536],
	"wanderers_vertical": [0,255,509,767,1022,1277,1536],
	"officials_stride": [0,256,512,768,1024,1280,1536],
	"officials_vertical": [0,256,511,767,1023,1276,1536],
	"vanguard": [0,314,627,940,1254],
	"vanguard_idle": [0,314,625,938,1254],
	"columns": [0,320,627,941,1254],
	"columns_idle": [0,322,628,941,1254],
	"scholars": [0,317,627,941,1254], "scholars_idle": [0,318,627,936,1254],
	"cao_journey": [0, 314, 627, 939, 1254],
	"convoy_vertical": [0, 316, 627, 941, 1254],
	"witnesses": [0, 312, 623, 941, 1254], "witnesses_idle": [0, 312, 623, 941, 1254],
	"evidence_fate": [0, 331, 646, 947, 1254], "evidence_central": [0, 302, 626, 938, 1254],
	"evidence_witness": [0, 314, 623, 922, 1254],
	"warlords": [0, 306, 621, 937, 1254], "warlords_idle": [0, 305, 620, 937, 1254],
	"legends": [0, 311, 626, 940, 1254], "legends_idle": [0, 311, 625, 938, 1254],
	"sigils": [0, 324, 624, 920, 1278], "locals": [0, 311, 627, 938, 1254],
	"cloisters": [0, 420, 823, 1254], "han_interior": [0, 409, 797, 1254],
	"findings": [0, 318, 627, 924, 1254],
	"flock": [0, 314, 616, 935, 1254], "herd": [0, 306, 622, 936, 1254],
	"party_idle": [0, 312, 628, 943, 1254], "players": [0, 313, 629, 941, 1254],
	"village_a": [0, 323, 628, 937, 1254], "village_b": [0, 311, 626, 940, 1254],
	"village_c": [0, 312, 620, 938, 1254], "village_d": [0, 313, 626, 939, 1254],
	"village_e": [0, 312, 626, 936, 1254], "village_f": [0, 312, 620, 937, 1254],
	"north_a": [0, 324, 635, 942, 1254], "north_b": [0, 324, 630, 936, 1254],
	"north_c": [0, 326, 624, 932, 1254], "north_d": [0, 328, 624, 922, 1254],
	"north_e": [0, 316, 626, 934, 1254], "north_f": [0, 317, 626, 944, 1254],
	"still_a": [0, 316, 630, 934, 1254], "still_b": [0, 320, 626, 930, 1254],
	"still_c": [0, 321, 618, 925, 1254], "still_d": [0, 324, 622, 922, 1254],
	"still_e": [0, 314, 623, 930, 1254], "still_f": [0, 313, 623, 941, 1254],
	"company_idle": [0, 320, 636, 945, 1254], "players_idle": [0, 313, 630, 942, 1254],
	"yards": [0, 325, 620, 944, 1254],
	"iso_halls": [0, 415, 802, 1254], "iso_halls_winter": [0, 415, 799, 1254],
	"beside": [0, 311, 629, 927, 1254],
	"traces": [0, 311, 625, 920, 1254],
	"iso_interior": [0, 408, 797, 1254],
	"journey": [0, 222, 439, 661, 887],
	"party": [0, 312, 630, 942, 1254],
	"company": [0, 320, 637, 948, 1254],
	"residents": [0, 324, 635, 943, 1254],
	"props": [0, 311, 600, 899, 1246],
	"market": [0, 318, 617, 931, 1254]
}

var _images := {}
var _parts := {}


func image(key: String) -> Texture2D:
	if not _images.has(key):
		_images[key] = load("res://art/%s.png" % key)
	return _images[key]


func tile(key: String, index: int) -> Texture2D:
	if _parts.has(key) and _parts[key].has(index):
		return _parts[key][index]
	var source := image(key)
	var texture := AtlasTexture.new()
	texture.atlas = source
	texture.region = _region(key, index, source.get_size())
	texture.filter_clip = true
	Contacts.bind(texture, key, index)
	Actions.attach(texture, key, index)
	if not _parts.has(key):
		_parts[key] = {}
	_parts[key][index] = texture
	return texture


static func _region(key: String, index: int, total: Vector2) -> Rect2:
	var grid: Vector2i = SIZES.get(key, Vector2i(4, 4))
	var cell := total / Vector2(grid)
	var x := index % grid.x
	var y := floori(float(index) / grid.x)
	var top := roundf(y * cell.y)
	var bottom := roundf((y + 1) * cell.y)
	if ROWS.has(key):
		top = float(ROWS[key][y])
		bottom = float(ROWS[key][y + 1])
	var left := roundf(x * cell.x)
	var width := roundf((x + 1) * cell.x) - left
	if y == 3 and key in ["legends_idle", "warlords_idle"] and x < 2:
		var divide := 279.0 if key == "legends_idle" else 283.0
		left = 0.0 if x == 0 else divide
		width = divide if x == 0 else roundf(cell.x * 2.0) - divide
	if WIDTHS.has(key):
		var divisions: Array = WIDTHS[key][y]
		left = divisions[x]
		width = divisions[x + 1] - left
	var cut := Rect2(left, top, width, bottom - top)
	if key in Actions.FEET:
		return Actions.frame(key, index, cut)
	if key.ends_with("_faces"):
		return cut.grow(-4.0)
	if key.begins_with("arts_"):
		return cut.grow(-6.0)
	if key in ["portraits", "support", "chronicles", "arts", "icons", "evidence", "terrain", "skills_extra", "provisions"]:
		return cut.grow(-3.0)
	return cut
