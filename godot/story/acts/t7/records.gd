extends RefCounted
## 证物按取得顺序入袋。每项依次为来源旗标、名称、出处、所见、注记和图标。
const ITEMS := {
	"t7_clothes": ["CLUE_T7_CLOTHES","旧狱衣","廷尉狱","外牢里找到的一身旧衣。","萧七在外牢东侧等着。","black_cloak"],
	"ev_t7_old_map": ["FLAG_T7_MEIWU_ENTERED","郿坞囚室图","萧七旧藏","图上用暗纹标出了囚室和长廊。","暗牢深处还隔着一道铁门。","military_scroll"],
	"ev_t7_vault": ["FLAG_T7_MEIWU_SECRET_ELIXIR","太清还阳丹","董卓私库","藏在麒麟灯后，玉瓶上仍有旧日封印。","仅在郿坞决战前分服才可助战。","revival_powder"],
	"ev_t7_last": ["FLAG_T7_MASTER_RESCUED","师门剑诀","郿坞暗牢","师父以毕生剑意合九宫兵阵残录相传。","孤鸿照九州。","bronze_token"],
	"ev_t7_manuscript": ["FLAG_CAIYONG_SAVED","《汉书》残稿","廷尉牢中","蔡邕借油灯抢写下的数行旧事。","蔡氏父女已经平安出城。","blood_scroll"],
}

const SPEAKERS := {
	"t7_gu": {"name":"顾沉舟","title":"燕赵孤鸿","skin":"gu_chenzhou"},
	"t7_storyteller": {"name":"茶楼客","title":"城中人","skin":"innkeeper"},
	"t7_dong": {"name":"董卓","title":"太师","skin":"zl_boss"},
	"t7_teacher": {"name":"顾沉舟","title":"燕赵孤鸿","skin":"gu_chenzhou"},
	"t7_jia": {"name":"贾诩","title":"字文和","skin":"t7_jiaxu_tea"},
	"t7_spy": {"name":"西凉军士","title":"追兵","skin":"s_1"},
	"t7_announcer": {"name":"守门军士","title":"北掖门守卒","skin":"eunuch_guard"},
	"t7_gao": {"name":"高顺","title":"陷阵营统领","skin":"gao_shun_ally"},
	"t7_ironguard": {"name":"陷阵营众将士","title":"并州健卒","skin":"s_1"},
	"t7_boy": {"name":"逃难的孩子","title":"长安百姓","skin":"t1_child"},
}
