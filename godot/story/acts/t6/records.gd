extends RefCounted
## 证物按取得顺序入袋。每项依次为来源旗标、名称、出处、所见、注记和图标。
const ITEMS := {
	"ev_t6_freight": ["CLUE_T6_CART","截留的赈粮封签","酸枣后营","粮袋原封未改，签上明写着阳人。","有些袋口却被重新缝过。","wax_note"],
	"ev_t6_ledger": ["CLUE_T6_LEDGER","后营私账","辎重营帐","出营的军粮记在私账中，卖价高过市价数倍。","粮车上的签还在。","military_scroll"],
	"ev_t6_relief": ["FLAG_T6_GRAIN_RESTORED","万石赈粮交割书","酸枣军营","粮商当面对清账目，交割书记着这批粮该送往阳人。","落款处按了手印。","lu_letter"],
	"ev_t6_books": ["CLUE_T6_BOOKS","东观孤本","洛阳石室","从火里抢出的《汉律》与《兵经》仍可辨字。","墨衡护住了最里头那几卷。","military_scroll"],
	"ev_t6_passage": ["CLUE_T6_PASSAGE","石板暗记","洛阳北宫西侧","脚镣的拖痕延伸到翻板下。萧七认出暗司转移囚徒的密道。","顾沉舟当日从这里被带出洛阳。","wax_note"],
	"ev_t6_yuan": ["CLUE_T6_YUAN","袁术通荆州密信","太庙残墙","袁术先扣长沙军粮，又遣人密告荆州牧刘表，孙坚即将南归。","两人暗中往来的凭据。","sealed_letter"],
	"ev_t6_map": ["CLUE_T6_MAP","岘山伏击图","太庙后院","暗司将图转交刘表部将黄祖。山道隘口画满乱箭与滚石。","朱笔画出一条南归的险道。","military_scroll"],
	"ev_t6_arrow": ["CLUE_T6_ARROW","暗司淬毒铁箭","太庙石阶","箭簇颜色发乌，箭杆上有细小的暗司云纹。","与寻常军用羽箭迥异。","official_arrow"],
	"ev_t6_blade": ["FLAG_SUNJIAN_WARNED","古锭刀意残卷","太庙井旁","孙坚亲手记录的刀法心得。","江东猛虎临行相赠。","blood_scroll"],
	"ev_t6_bell": ["FLAG_T6_GANNING_BOND","巴蜀侠义信物","函谷关酒肆","锦帆少年赠的巴蜀信物，细绳上打着船家的结。","铃声与那年春风一同远去。","brocade_bell"],
	"ev_t6_brass": ["FLAG_T6_HAN_VAULT_WON","汉初古军阵全图","函谷关密室","五尊兵傀献出的军阵全图，缀着一枚小铜令。","图上阵线与九州虎贲令相应。","military_scroll"],
}

const SPEAKERS := {
	"t6_survivor": {"name":"避火百姓","title":"洛阳乡亲","skin":"t1_atie_home"},
	"t6_yuan_shao": {"name":"袁绍","title":"关东盟主","skin":"eunuch_guard"},
	"t6_zhang_miao": {"name":"张邈","title":"陈留太守","skin":"t1_liubei"},
	"t6_yuan_shu": {"name":"袁术","title":"后将军","skin":"s_dongming"},
	"t6_wu": {"name":"吴普","title":"华佗弟子","skin":"wu_pu"},
	"t6_gao": {"name":"高顺","title":"陷阵营主将","skin":"gao_shun_ally"},
	"t6_veteran": {"name":"陷阵营伤卒","title":"并州步卒","skin":"s_1"},
	"t6_gan": {"name":"甘宁","title":"锦帆少年 · 字兴霸","skin":"t6_ganning"},
	"t6_zhang": {"name":"玄真老道","title":"青竹林隐士","skin":"t6_xuanzhen"},
	"t6_spirit": {"name":"无名剑魂","title":"汉初古剑冢","skin":"t6_sword_spirit"},
	"t6_guard": {"name":"虎贲阵灵将","title":"汉初古军阵","skin":"t6_huben_spirit"},
}
