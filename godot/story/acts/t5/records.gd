extends RefCounted
## 证物按取得顺序入袋。每项依次为来源旗标、名称、出处、所见、注记和图标。
const ITEMS := {
	"ev_t5_message": ["CLUE_T5_LU","卢植临别手信","洛阳街口","卢植托家仆转告，王越正于城南等候接应一位故人。","信上只写了半页。","lu_letter"],
	"ev_t5_talk": ["FLAG_T5_MEIWU_NEWS","相府窗下密谈","李儒书房","顾沉舟尚在人世，已秘密转押长安郊外的郿坞暗牢。","押送之人是董卓亲兵。","cook_statement"],
	"ev_t5_snow": ["FLAG_T5_BRIDGE_ELIXIR","虎骨续命丹","陈留驿亭","积雪下的旧木板遮着一口军需药匣。","众人在守桥前分服。","revival_powder"],
	"ev_t5_proclamation": ["FLAG_T5_COMPLETED","讨董卓檄文","陈留义军大营","曹操在雪夜酒宴上亲自挥毫，招天下诸侯共讨董卓。","檄文已由快马送往各地。","blood_scroll"],
}

const SPEAKERS := {
	"t5_dong": {"name":"董卓","title":"西凉统帅","skin":"t1_zhangliang"},
	"t5_household": {"name":"卢府家仆","title":"尚书府","skin":"cs_farmer"},
	"t5_li_ru": {"name":"李儒","title":"相国府","skin":"t1_luzhi"},
	"t5_pei": {"name":"裴无咎","title":"暗司阁主","skin":"pei_wujiu"},
	"t5_envoy": {"name":"武馆传信人","title":"王越门下","skin":"report_scout"},
	"t5_general": {"name":"张辽","title":"并州虎将 · 字文远","skin":"t5_zhangliao"},
	"t5_lord": {"name":"吕布","title":"温侯 · 字奉先","skin":"t5_lubu"},
	"t5_greeting": {"name":"曹操","title":"字孟德","skin":"cao_cao_t2"},
}
