extends RefCounted
## 终卷只记载人、选择和游历结果。地图对象索引、临时战斗状态不进入后续篇章。
const DESTINIES := {
	"FLAG_LUZHI_CLEARED": "卢植昭雪",
	"FLAG_YELLOW_TURBAN_MERCY": "广宗护民",
	"FLAG_XUSHU_FREE": "徐庶脱困",
	"FLAG_SUNJIAN_WARNED": "江东示警",
	"FLAG_CAIYONG_SAVED": "蔡氏获救",
	"FLAG_GAOSHUN_BOND": "陷阵还诺"
}
const OATHS := ["FLAG_ZHAOYUN_OATH", "FLAG_T2_QINGYI_TRUTH", "FLAG_T7_MASTER_RESCUED",
	"FLAG_CHANGAN_SAVED", "FLAG_T6_ZHAOYUN_LEFT"]
const ENDINGS := ["guhong", "qingnang", "qunxiong", "canyang"]


static func fulfilled(flags: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for id in DESTINIES:
		if flags.get(id, false):
			lines.append(DESTINIES[id])
	return lines


static func prepare(state: Dictionary) -> Dictionary:
	var flags := {}
	for key in DESTINIES.keys() + OATHS:
		flags[key] = state.worldFlags.get(key, false)
	var bonds := {}
	var party_ids: Array[String] = []
	for person in state.party:
		party_ids.append(person.id)
		bonds[person.id] = person.affinity
	var journey: Dictionary = state.get("storyData", {})
	if flags.FLAG_T6_ZHAOYUN_LEFT and journey.has("zhao_oath_affinity"):
		bonds.zhao_yun = journey.zhao_oath_affinity
	var record := {
		"version": 1, "era": "192", "endingId": state.endingId,
		"worldFlags": flags, "partyIds": party_ids, "affinities": bonds,
		"skills": state.skillLevels.duplicate(), "formations": state.unlockedFormations.duplicate()
	}
	record.sha256 = JSON.stringify(record, "", true, true).sha256_text()
	return record
