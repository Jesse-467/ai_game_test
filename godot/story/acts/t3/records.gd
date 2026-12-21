extends RefCounted
## 证物按取得顺序入袋。每项依次为来源旗标、名称、出处、所见、注记和图标。
const ITEMS := {
	"ev_t3_lu_plan": ["FLAG_T3_CAGE_MET","太学八门锁心阵图","风雨驿道","竹简湿了一角，图上八门的方位仍清晰可见。","卢植隔着槛车递出的手绘底稿。","military_scroll"],
	"ev_t3_grain": ["CLUE_T3_GRAIN","北军封存粮草总账","驿站老书佐","粮食进出与往来调兵文书分日记载，封存早于钦差假账。","这是卢植春日在广宗命人留存的原本。","blood_scroll"],
	"ev_t3_dong": ["CLUE_T3_DONG","董明供状","广宗北军","董明自认勾结暗司，从内开启后栅，接应纵火。","可和三号仓的旧证相印。","cook_statement"],
	"ev_t3_fake": ["FLAG_T3_CONVOY_ACCOUNT","诱饵公文箱","驿站后院","箱里塞满废纸，真正的黑账缝在蓝布鞍褥夹层里。","押运的人另有准备。","bag"],
	"ev_t3_accounts": ["CLUE_T3_SADDLE","左丰索贿黑账","蓝布马鞍","账页里按日记着索贿银钱，还夹有一卷假粮册。","款项可与颍川残页互证。","military_scroll"],
	"ev_t3_bribe": ["CLUE_T3_SADDLE","暗司收买左丰手书","马鞍夹层","书中提及以重金换来一份构陷卢植的奏章。","与收受贿赂的日子相吻合。","sealed_letter"],
	"ev_t3_edict": ["CLUE_T3_EDICT","皇甫嵩禁杀降卒手谕","广宗北军行辕","军令严禁杀害放下兵器的降卒。","纸上留有左中郎将的印记。","lu_letter"],
	"ev_t3_bag_open": ["FLAG_T3_BAG_OPEN","郭嘉手书","广宗锦囊","验粥、辨令、清开太行山道。借清议与主帅军法令官兵收兵，只诛首恶，护民入山。","郭奉孝临别所赠。","blood_scroll"],
	"ev_t3_forgery": ["FLAG_T3_EXPOSED_FAKE_ORDER","坑杀降卒密令","监军帐内","印绶有异，文书中却借皇甫嵩之名催促屠降。","是假传军令的凭据。","wax_note"],
	"ev_t3_pledge": ["FLAG_T3_TAIHANG_VOW","黑山军之约","太行古道","张燕的密使传话，太行山愿为护民之士留一条生路。","劫后相逢的口头约定。","zhou_report"],
	"ev_t3_fragment": ["CLUE_T3_BURNT","焦黑残信","宛城城楼","暗司召回各处分舵，总坛藏在洛阳皇城深处。","纸边已经烧焦，余字仍可辨认。","sealed_letter"],
}

const SPEAKERS := {
	"t3_envoy": {"name":"左丰亲信","title":"钦差随官","skin":"t3_zuofeng"},
	"t3_zhang": {"name":"张燕密使","title":"黑山军","skin":"escort_guard_2"},
	"t3_authors": {"name":"郭嘉","title":"锦囊手书","skin":"daoist_wanderer"},
	"t3_chase": {"name":"追骑统领","title":"西凉追兵","skin":"s_1"},
	"t3_zhou": {"name":"周仓","title":"降卒营义士","skin":"zhou_cang"},
}
