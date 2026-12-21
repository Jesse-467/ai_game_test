@tool
extends RefCounted
## 剧情人物的步态资料。侧身四拍、正面和背面各两拍；向西使用东向动作的镜向。
## 每个方向用躯干中轴，纵向接地读正在播放的帧。相机从不参与选帧。
const Grid = preload("res://world/grid.gd")
const Contacts = preload("res://art/foot_contacts.gd")
const Escorts = preload("res://art/escort_frames.gd")
const SHEETS := {
	"su_qingyi": ["allies_stride", "allies_vertical", 0],
	"zhao_yun": ["allies_stride", "allies_vertical", 1],
	"mo_heng": ["allies_stride", "allies_vertical", 2],
	"shi_a": ["allies_stride", "allies_vertical", 3],
	"dian_wei": ["allies_stride", "allies_vertical", 4],
	"wu_pu": ["allies_stride", "allies_vertical", 5],
	"xiao_qi": ["wanderers_stride", "wanderers_vertical", 0],
	"xu_shu": ["wanderers_stride", "wanderers_vertical", 1],
	"taishi_ci": ["wanderers_stride", "wanderers_vertical", 2],
	"gao_shun_ally": ["wanderers_stride", "wanderers_vertical", 3],
	"gu_chenzhou": ["wanderers_stride", "wanderers_vertical", 4],
	"sun_jian_t3": ["wanderers_stride", "wanderers_vertical", 5],
	"cao_cao_t2": ["officials_stride", "officials_vertical", 0],
	"xu_fu_t2": ["officials_stride", "officials_vertical", 1],
	"t2_hua_tuo": ["officials_stride", "officials_vertical", 2],
	"t2_steward": ["officials_stride", "officials_vertical", 3],
	"t2_hunter": ["officials_stride", "officials_vertical", 4],
	"t3_huangfu": ["officials_stride", "officials_vertical", 5],
	"t1_zhoucang": ["convoy_walk", "convoy_vertical", 1],
	"t3_zuofeng": ["convoy_walk", "convoy_vertical", 0],
	"t6_elder": ["convoy_walk", "convoy_vertical", 2],
	"t6_little_girl": ["convoy_walk", "convoy_vertical", 3],
	"t7_cai_yong": ["escort_walk", "escort_vertical", 4],
	"t7_wenji": ["escort_walk", "escort_vertical", 5],
	"t7_guest": ["escort_walk", "escort_vertical", 3],
	"cao_exile": ["cao_journey", "cao_journey", 0]
}
const SUPPORT := {
	"allies_stride": [0.61, 0.57, 0.55, 0.57, 0.55, 0.54],
	"wanderers_stride": [0.61, 0.53, 0.56, 0.56, 0.53, 0.56],
	"officials_stride": [0.58, 0.55, 0.55, 0.53, 0.55, 0.58]
}


static func frame(sheets, identity: String, facing: int, cycle: float) -> AtlasTexture:
	if not SHEETS.has(identity):
		return null
	var row: Array = SHEETS[identity]
	var profile := facing in [Grid.Facing.WEST, Grid.Facing.EAST]
	var sheet: String = row[0] if profile else row[1]
	var slot: int = row[2]
	if not profile and identity == "cao_exile":
		slot += 1
	var phase := fposmod(cycle, 1.0)
	var index := slot * 4 + floori(phase * (4 if profile else 2))
	if facing == Grid.Facing.NORTH:
		index += 2
	var sprite: AtlasTexture = sheets.tile(sheet, index)
	if not sprite.has_meta(Contacts.KEY):
		sprite.set_meta(Contacts.KEY, Escorts.support_y(sprite, sheet, index))
	return sprite


static func pivot(identity: String, facing: int, sprite: Texture2D) -> Vector2:
	var axis := 0.5
	if facing in [Grid.Facing.WEST, Grid.Facing.EAST]:
		var row: Array = SHEETS[identity]
		axis = SUPPORT[row[0]][row[2]] if row[0] in SUPPORT else 0.535
	else:
		axis = 0.534 if facing == Grid.Facing.SOUTH else 0.481
	return Vector2(axis, Contacts.read(sprite, 0.956))
