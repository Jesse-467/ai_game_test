@tool
extends RefCounted
## 各章随行者与剧情立像使用相同服色，竖向两步、横向四步独立接地。
const Contacts = preload("res://art/foot_contacts.gd")
const Grid = preload("res://world/grid.gd")
const CONVOY_FIRST := 6
const CAO := 10
const MOTHER := 11
const NEIGHBOURS := {"t6_family": 1, "t6_elder": 2, "t6_little_girl": 4}
const FEET := {
	"escort_vertical": [
		249, 248, 249, 249, 504, 502, 503, 504, 759, 758, 759, 759,
		1015, 1014, 1015, 1016, 1272, 1270, 1272, 1272, 1528, 1526, 1527, 1528
	],
	"escort_walk": [
		247, 246, 247, 245, 497, 497, 497, 496, 755, 757, 757, 754,
		1008, 1007, 1007, 1004, 1263, 1262, 1261, 1261, 1518, 1517, 1518, 1514
	]
}


static func pose(person: Dictionary, time: float, art) -> Dictionary:
	var row: int = person.escort_slot
	var facing: int = person.facing
	var side := facing in [Grid.Facing.EAST, Grid.Facing.WEST]
	var sheet := "escort_walk" if side else "escort_vertical"
	if row == MOTHER:
		var marked: bool = not person.walking and art.motion.gestures(time, person.phase)
		return {"texture": art.motion.villager(1, facing, person.stride, person.walking, marked),
			"contact": 0.972, "support": 0.5, "lift": 0.0, "left": facing == Grid.Facing.WEST}
	if row == CAO:
		sheet = "cao_journey"
		row = 0 if side else 1
	elif row >= CONVOY_FIRST:
		sheet = "convoy_walk" if side else "convoy_vertical"
		row -= CONVOY_FIRST
	var cycle := 4 if side else 2
	var frame := posmod(floori(person.stride * cycle), cycle) if person.walking else 0
	if not person.walking and side and sheet == "escort_walk" and art.motion.gestures(time, person.phase):
		frame = 2
	if facing == Grid.Facing.NORTH:
		frame += 2
	var index := row * 4 + frame
	var texture: AtlasTexture = art.sheets.tile(sheet, index)
	var contact := support_y(texture, sheet, index)
	var rise := 0.0
	if not person.walking:
		rise = 0.011 * (1.0 + sin(time * 2.45 + person.phase))
	return {
		"texture": texture, "contact": contact, "support": 0.535 if side else 0.5,
		"left": facing == Grid.Facing.WEST, "lift": rise
	}


static func support_y(texture: AtlasTexture, sheet: String, index: int) -> float:
	if not FEET.has(sheet):
		return Contacts.read(texture, 0.95)
	return (float(FEET[sheet][index]) - texture.region.position.y) / texture.region.size.y
