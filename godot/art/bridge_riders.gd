@tool
extends RefCounted
## 以原角色编号选骑装，头像仍用文远与奉先的本来面貌。裁剪、马蹄接地和鞍心见 ActionFrames。
const ATLAS := "bridge_riders"
const IDLE := 1
const POSES := [2, 3, 4, 0]
const STRIDE := [7, 5, 6, 7]
const START := {"t5_lubu": 0, "t5_zhangliao": 8}
const METRES := 2.62


static func frame(sheets, id: String, offset: int) -> Texture2D:
	return sheets.tile(ATLAS, int(START[id]) + offset)


static func gallop(sheets, id: String) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for n in STRIDE:
		frames.append(frame(sheets, id, n))
	return frames
