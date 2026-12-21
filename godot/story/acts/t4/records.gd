extends RefCounted
## 证物按取得顺序入袋。每项依次为来源旗标、名称、出处、所见、注记和图标。
const ITEMS := {
	"ev_t4_seal": ["CLUE_T4_SECRET_SEAL","尚书台密印","王越武馆","卢植复起，托王越转交的密印，印背刻有尚书台字样。","可凭此请郡府复核卷宗。","bronze_token"],
	"ev_t4_trace": ["CLUE_T4_MARK_TWO","暗司追踪符","朱雀暗巷","两处血云暗记遥遥相应，符角留有一丝淡紫药痕。","暗司用它缉拿叛逃弟子。","wax_note"],
	"ev_t4_traitor": ["FLAG_T4_XIAOQI_JOINED","暗司旧令牌","朱雀坊","萧七叛出暗司时带走的一枚腰牌。","令牌背后刻着暗记。","iron_token"],
	"ev_t4_music": ["FLAG_T4_CAI_MET","焦尾琴谱","鸿都门","蔡邕亲手校过的孤本，简尾还留着一段指法。","石经长廊前的一面之缘。","military_scroll"],
	"ev_t4_urgent": ["FLAG_T4_COURT_NEWS","郭嘉急信","洛阳","颍川来信，徐庶因替友复仇被捕，郡中将押往法场。","纸背透出的墨迹已浸花。","sealed_letter"],
	"ev_t4_revision": ["FLAG_T4_XUSHU_POLITICAL","复核文书","颍川郡府","要求重核人证与案卷，郡守不再调兵助阵。","墨还未干。","lu_letter"],
	"ev_t4_longhu": ["FLAG_T4_LONGHU_ELIXIR","龙虎丹","法场捕快房","玄铁软甲下压着一瓶灵丹，瓶签上绘有龙虎图纹。","众人分服，药力可维持一季。","revival_powder"],
	"ev_t4_beihai": ["CLUE_T4_BEIHAI","北海章表","北海郡署","北海与青州争执的来龙去脉，逐条记在这卷奏章上。","刻有郡署印记。","blood_scroll"],
	"ev_t4_memorial": ["CLUE_T4_MEMORIAL","刺史使者文书","洛阳公车门","抢先入京的奏章，纸封上留有青州印记。","青州刺史抢在北海之前递上的恶状。","sealed_letter"],
	"ev_t4_tome": ["CLUE_T4_TOME","九宫兵阵残录·上","洛阳总坛","残卷以朱墨二色标出军阵定势，后半卷不知所终。","萧七在影阁药匣中认出此卷。","military_scroll"],
	"ev_t4_clinic": ["FLAG_T4_CLINIC_SOLVED","太医署抄本","鸿都后巷","旧针谱曾落入暗司，苏清漪与吴普共校其法。","医官托付师姐善用此针。","official_arrow"],
	"ev_t4_ballad": ["FLAG_T4_BALLAD","燕赵悲歌谱","易水故剑亭","斑驳的简牍记着一支雄浑的筑曲。","盲眼琴师临别相赠。","military_scroll"],
}

const SPEAKERS := {
	"t4_hunter": {"name":"清道夫头目","title":"金印影杀","skin":"escort_guard_1"},
	"t4_cai_girl": {"name":"蔡文姬","title":"蔡邕之女","skin":"t1_aqing"},
	"t4_rider": {"name":"黄门车夫","title":"宫中随从","skin":"yellow_gate_clerk"},
	"t4_music_enemy": {"name":"暗杀总管","title":"十常侍亲随","skin":"s_dongming"},
	"t4_guard": {"name":"郡守亲随","title":"法场守卫","skin":"eunuch_guard"},
	"t4_advisor": {"name":"荀彧","title":"颍川名士","skin":"t2_xun_yu"},
	"t4_guo": {"name":"郭嘉","title":"颍川名士","skin":"t2_guo_jia"},
	"t4_archer": {"name":"太史慈","title":"东莱神射 · 字子义","skin":"taishi_ci"},
	"t4_tutor": {"name":"王越","title":"燕赵剑圣","skin":"daoist_wanderer"},
	"t4_villain": {"name":"裴无咎","title":"玄衣暗司总阁主","skin":"t1_priest"},
}
