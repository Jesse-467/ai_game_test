extends RefCounted
## 证物袋和各幕当堂举证共用同一份资料。这里只投影已取得的凭据和现场记录。
## 每项依次为取得条件、名称、出处、所见、可供追查处。空条件为开局信物。

const RECORDS := [
	preload("res://story/acts/t2/records.gd"),
	preload("res://story/acts/t3/records.gd"),
	preload("res://story/acts/t4/records.gd"),
	preload("res://story/acts/t5/records.gd"),
	preload("res://story/acts/t6/records.gd"),
	preload("res://story/acts/t7/records.gd"),
]
const EARLY := {
	"bronze_token": ["", "半枚青铜孤鸿符", "燕赵剑庐", "师父顾沉舟临行前藏在剑匣中的信物。边缘有一道不寻常的缺口。", "遇见同纹器物，可取出比对。"],
	"wine_cup": ["FLAG_T0_SPOTTED_POISON", "西桌酒盏", "涿郡醉雪客栈", "布商递来的烧刀子有一缕异味。苏清漪认出是迷神药粉。", "将计就计，等暗桩自己露出马脚。"],
	"bridle": ["CLUE_T0_BRIDLE", "断裂的马缰", "客栈西厩", "断面平整，皮绳齐根被利刃割开。", "留意西墙外的新鲜马蹄印。"],
	"ash": ["CLUE_T0_ASH", "潮湿符灰", "涿郡东道", "黄纸落在雪上，尚带着冰蟾五毒的腥味。", "撒下不足一炷香，循痕向东。"],
	"black_feather": ["CLUE_T0_BLACK_ARROW", "黑羽折箭", "北道雪林", "封谞府上特制的黑羽箭，与顾沉舟遇伏之处遗留的断箭相同。", "身在涿郡的道士为何能动用洛阳内侍府的暗箭？"],
	"blood_scroll": ["FLAG_T0_HELPED_SHIA", "染血黄帛", "玄符道人遗物", "甲子年春二月，三十六方齐举，洛阳内应齐发！", "比原先的约期早了整整一个月。"],
	"proclamation": ["CLUE_CS_CART", "太平道甲子檄文", "常山官道", "残破布告夹在倾覆的难民车下，车轮上有新鲜刀痕。", "前头有逃难乡民，提防拦路斥候。"],
	"herbs": ["CLUE_CS_CART", "止血草 ×2", "常山难民车", "尚能入药的两把干草，拿布条捆成一束。", "可送到广宗南营药炉为伤兵煎药。"],
	"patrol_token": ["FLAG_T1_ROAD_CLEAR", "真定巡夜木牌", "小豆子所赠", "木牌一面刻着「真定」二字，边沿已被磨得发亮。", "见到西栅乡勇铁柱，亮出木牌。"],
	"spear_page": ["CLUE_CS_SPEAR_PAGE", "常山基础枪诀残页", "村北老槐树", "墨色已褪，几处运劲要诀仍然看得清楚。", "赵云正式同行时研读。"],
	"perilla": ["CLUE_CS_PERILLA", "退毒紫苏", "村西药圃", "叶背泛紫，揉开有一股清香。", "苏清漪要用它入药，为周伯逼毒。"],
	"trauma_herb": ["CLUE_CS_GOLD_HERB", "金疮草", "村西药圃", "从紫苏丛旁辨出的药草，花小而气辛。", "师姐已将它收在药箱里。"],
	"broken_arrow": ["CLUE_CS_BROKEN_ARROW", "青柘木残箭", "清溪木桥", "箭杆暗青细纹，尾部有刀刮痕迹。箭簇上渗出青黑冰寒的黏液。", "带去村西祠堂，查材质与毒源。"],
	"ev_cs_poison_arrow": ["FLAG_T1_HEALED_ELDER", "常山官造毒箭", "常山毒箭案", "豫州颍川青柘木，刮花的官印，毒膏与玄符道人所用同源。", "这等制式的箭怎会落入流寇手中？留着向卢公禀明。"],
	"iron_wedge": ["CLUE_CS_WEDGE", "崭新铁楔", "溪畔水车", "轮轴榫眼被人为卡死，铁楔断面崭新。", "发出巨响，为的是引开守粮人。"],
	"wheat": ["CLUE_CS_WHEAT", "春麦种", "村外土路", "路旁散落的麦粒，与村里失窃的麦种相同。", "痕迹延伸到东南荒庙门前。"],
	"black_cloak": ["CLUE_CS_BLACK_CLOAK", "张麻子的供词", "荒庙追赃", "一个黑斗篷人给了地痞五十文，叫他们趁攻桥时砸坏水车。", "毁车失窃背后另有人指使。"],
	"manual": ["FLAG_T1_DRILL_WON", "北军破甲心得", "北军校场", "遇坚甲，不可只仗蛮力。瞄准一线阵眼，先破其甲，再合众人之力。", "铁甲悍将岿然不动，穿刺与破甲仍可奏效。"],
	"iron_parts": ["CLUE_GZ_QUIVER", "铁箭矢材料", "东校场废箭筒", "箭镞虽残，杆上仍留有暗青木纹。", "可与常山桥头的箭杆对照来历。"],
	"old_manual": ["CLUE_GZ_ANCIENT_FORM", "古阵残页·生门篇", "东南林地旧兵囊", "行军囊已旧，纸上阵眼方位仍可辨认。", "众人已合力参研其中的行军章法。"],
	"craft": ["CLUE_MOHENG_CRAFT_KNOWN", "墨衡的北宗机括", "西营工坊", "北宗匠人惯用顺时针三齿铜簧，外涂松脂防潮。", "查看铜簧齿数、机括走向与封口用料。"],
	"ev_gz_wax_pot": ["CLUE_GZ_FIRE_POT", "南宗叛徒蜜蜡猛火罐", "西营三号粮仓", "罐底是逆时针双棘轮，外封中原黄色蜜蜡，与墨家北宗工艺相反。", "制作此罐的未必是墨衡。"],
	"ev_gz_cook_testimony": ["CLUE_GZ_COOK", "伙夫老孙证词", "火场旁的灶台", "董明傍晚提酒进入三号仓，出来时脚下沾蜡，还塞给伙夫十文钱。", "董明若说从未到过粮仓，可当场反驳。"],
	"wax_boot": ["CLUE_GZ_BOOT", "战靴蜡渣", "观察董明", "董明左靴沿沾着几粒黄色蜜蜡，与烧焦罐口所留相同。", "与伙夫老孙的证词相互印证。"],
	"ev_gz_backgate_note": ["CLUE_GZ_WAX_NOTE", "后墙内开木栅与密条", "粮仓背面", "木栅插销从内抽开。泥地里的密条写明以青烟为号接应纵火营。", "可戳破外敌自行翻墙的谎言。"],
	"ev_gz_zuofeng_letter": ["CLUE_GZ_SECRET_LETTER", "左丰诬告秘笺", "林间截使", "若左丰奏撤卢植、推董卓入冀接管北军，则颍川密档可安然南移。", "左丰构陷卢公另有图谋，日后可作翻案实证。"],
	"ev_gz_zhoucang_intel": ["FLAG_T1_ZHOUCANG_TRUST", "周仓夜袭军情", "月夜东南林地", "张梁子时袭营，阵中的督战大祭酒都是从中原颍川派来的生面孔。", "可据此辨明督战祭酒的身份。"],
	"iron_token": ["CLUE_GZ_IRON_TOKEN", "颍川玄铁腰牌", "暗司密使遗物", "正面刻有云纹暗刃，背面刻着「颍川」。", "边缘缺口似曾相识。"],
	"lu_letter": ["FLAG_T1_ZHANGLIANG_DEFEATED", "卢植的荐信", "中军帅帐", "封着火漆的亲笔荐书，写给颍川书院的荀文若与郭奉孝。", "带着师父的信物去颍川。"],
}
static var ITEMS: Dictionary = _catalogue()


static func _catalogue() -> Dictionary:
	var result := EARLY.duplicate()
	for records in RECORDS:
		result.merge(records.ITEMS)
	return result


static func speakers() -> Dictionary:
	var result := {}
	for records in RECORDS:
		result.merge(records.SPEAKERS)
	return result


const ICONS := {
	"ev_cs_poison_arrow": "official_arrow", "ev_gz_wax_pot": "clock_pot",
	"ev_gz_cook_testimony": "cook_statement", "ev_gz_backgate_note": "wax_note",
	"ev_gz_zuofeng_letter": "sealed_letter", "ev_gz_zhoucang_intel": "zhou_report",
	"ash": "blood_scroll", "proclamation": "blood_scroll", "herbs": "perilla",
	"trauma_herb": "perilla", "manual": "military_scroll", "craft": "clock_pot",
	"iron_parts": "broken_arrow", "old_manual": "military_scroll",
}
## 仅用于随身回顾。原始证言由 card() 单独读取，不能用后来得知的事实替换当堂说辞。
const AFTER := {
	"bronze_token": ["FLAG_T1_TOKEN_JOINED", "剑符的缺口，恰与广宗密使留下的腰牌相合。"],
	"ash": ["CLUE_T0_BLACK_ARROW", "循着这抹符灰，在东面的雪松上找到一支黑羽折箭。"],
	"black_feather": ["FLAG_T0_XUANFU_DOWN", "循着这支折箭，众人在东门外的雪林里找到了玄符道人。"],
	"proclamation": ["FLAG_T1_ROAD_CLEAR", "官道上的斥候已退，小豆子得救了。"],
	"herbs": ["FLAG_T1_QUACK_DETAINED", "张半仙已被扭送军法处，这两把草药还留在囊中。"],
	"spear_page": ["FLAG_T1_SPEAR_STUDIED", "赵云已经研读过这份残页。"],
	"iron_wedge": ["CLUE_CS_BLACK_CLOAK", "张麻子已供出出钱毁车的黑斗篷人。"],
	"wheat": ["CLUE_CS_BLACK_CLOAK", "麦种已追回，常山乡亲可以安心春耕。"],
	"iron_parts": ["CLUE_CS_BROKEN_ARROW", "箭杆上的木纹与清溪桥头的残箭相同。"],
	"iron_token": ["FLAG_T1_TOKEN_JOINED", "腰牌缺口恰好嵌得下师父留下的半枚剑符。"],
	"craft": ["CLUE_GZ_FIRE_POT", "火场拾回的铜簧方向、封口用料，都与墨衡所示相反。"],
	"ev_cs_poison_arrow": ["FLAG_T1_PRIEST_EXPOSED", "刮花的官印戳破了祭酒口中自制土箭的谎言。"],
	"ev_gz_wax_pot": ["FLAG_T1_DONG_EXPOSED", "西仓当面对证，铜簧与蜜蜡洗清了墨衡的嫌疑。"],
	"ev_gz_cook_testimony": ["FLAG_T1_DONG_EXPOSED", "老孙亲眼所见，董明再也抵赖不得。"],
	"ev_gz_backgate_note": ["FLAG_T1_DONG_EXPOSED", "后栅由内打开，董明与仓外纵火者里应外合。"],
	"wax_boot": ["FLAG_T1_DONG_EXPOSED", "当堂一对，董明靴沿的蜡渣与老孙所见相合。"],
	"ev_gz_zuofeng_letter": ["FLAG_LUZHI_CLEARED", "原笺与索贿黑账在皇甫嵩帐中互相印证，卢公得以昭雪。"],
	"lu_letter": ["FLAG_T2_ACADEMY_ALERT", "荀彧看过卢公亲笔荐书，在书院接见了众人。"],
	"ev_t2_canvas": ["FLAG_T2_ROAD_CLEAR", "官道追骑已退，汉军信使保住了性命。"],
	"ev_t2_oil": ["FLAG_T2_SHRINE_FOUND", "同汇款残页、囤药密账一起，指向城西荒废宗祠。"],
	"ev_t2_window": ["FLAG_T2_ACCUSED", "阿木所谓窗外潜逃的黑影，原是他自己编的。"],
	"ev_t2_musk": ["FLAG_T2_ACCUSED", "与阿木枕下青布包袱上的香气一致。"],
	"ev_t2_cloth": ["CLUE_T2_BOOK", "书童用这绳子把《建宁秘档》吊在了井里。"],
	"ev_t2_note": ["CLUE_T2_REMITTANCE", "已在己吾溪谷找到秘档残页。"],
	"ev_t2_money": ["FLAG_T2_SHRINE_FOUND", "荀彧与郭嘉已经将残页、火油蜡封和囤药密账一并核过。"],
	"ev_t2_hand": ["FLAG_T2_ACCUSED", "书童手上的硬茧和袖中的铁哨，终于让他露了底。"],
	"ev_t2_ledger": ["FLAG_T2_MEDICINE_RETURN", "南库的药材已经送到长社疫棚。"],
	"ev_t2_decoded": ["FLAG_T3_GUANGZONG_DONE", "广宗旧案已了，卢公洗清了冤屈。"],
	"ev_t2_letter": ["FLAG_T7_MASTER_RESCUED", "纸上的字迹依旧。九年后，终于又听见师父唤昭儿了。"],
	"ev_t3_lu_plan": ["FLAG_LUZHI_CLEARED", "卢公重获清白。众人依底稿参得八门锁心阵。"],
	"ev_t3_grain": ["FLAG_LUZHI_CLEARED", "北军封存的真账仍在，卢公已获昭雪。"],
	"ev_t3_fake": ["CLUE_T3_SADDLE", "鞍褥夹层里果然藏着真账。"],
	"ev_t3_accounts": ["FLAG_LUZHI_CLEARED", "帅帐中一一核过收款的日子，左丰构陷卢公之事已明。"],
	"ev_t3_dong": ["FLAG_LUZHI_CLEARED", "皇甫嵩帐中，以董明供状与当日的南宗火罐互证。"],
	"ev_t3_fragment": ["FLAG_T4_HQ_OPEN", "循着这封残信里的线索，众人找到了洛阳总坛。"],
	"ev_t4_music": ["FLAG_CAIYONG_SAVED", "西门话别时，蔡文姬仍紧紧抱着焦尾琴。"],
	"ev_t4_seal": ["FLAG_T4_COURT_DONE", "颍川法场一事已了。密印留着卢公昔日的托付。"],
	"ev_t4_trace": ["FLAG_T4_XIAOQI_JOINED", "当日循着暗记进了西市背巷，才遇见负伤的萧七。"],
	"ev_t4_traitor": ["CLUE_T5_WALL", "令牌背面的暗记与相国府外墙所留相合。"],
	"ev_t4_tome": ["FLAG_T7_MASTER_RESCUED", "师父在郿坞接过这卷残录，将毕生剑意传给林昭。"],
	"ev_t5_talk": ["FLAG_T7_MASTER_RESCUED", "窗下听来的消息不假。众人终于在郿坞救出了顾沉舟。"],
	"ev_t6_brass": ["FLAG_T6_BANNER_READ", "众人曾在函谷石室细细参研此图。"],
	"ev_t7_old_map": ["FLAG_T7_MASTER_RESCUED", "图上最后一扇铁门后，正是顾沉舟被囚之处。"],
}


## 饮食先保存决定，再交还剧情登记物件。若只读到了第一份快照，补记已经验明的酒盏。
## “识得药粉”不等于这一次选择佯饮，旧识和拒饮都不能为此生成新酒盏。
static func begin_session(state: Dictionary) -> void:
	record(state, "")
	var flags: Dictionary = state.worldFlags
	if flags.get("FLAG_T0_WINE_SETTLED", false) and flags.get("FLAG_T0_SPOTTED_POISON", false):
		record(state, "FLAG_T0_SPOTTED_POISON")


## 物证按实际取得次序入袋。口供与物证不随出示而消耗，任务原料另行移除。
static func record(state: Dictionary, flag: String) -> void:
	var bag: Array = state.get("evidenceBag", [])
	if flag == "FLAG_T1_HEALED_ELDER":
		bag.erase("broken_arrow")
		bag.erase("perilla")
	elif flag == "FLAG_T1_FREE_CLINIC":
		bag.erase("herbs")
	elif flag == "CLUE_T2_CLOTH":
		# 现场分头拾得，到苏清漪核对时合成一张附有来历的证物卡。
		bag.erase("t2_fabric")
		bag.erase("t2_short_cord")
	elif flag == "FLAG_T2_PLAGUE_CURED":
		for ingredient in ["t2_violet", "t2_blue", "t2_sweet"]:
			bag.erase(ingredient)
	elif flag == "FLAG_T7_DISGUISED":
		bag.erase("t7_clothes")
	for id in ITEMS:
		if ITEMS[id][0] == flag and not bag.has(id):
			bag.append(id)
	state.evidenceBag = bag


static func collect(state: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in state.get("evidenceBag", []):
		if not ITEMS.has(id):
			continue
		var entry := card(id)
		_update_note(entry, state)
		result.append(entry)
	return result


static func _update_note(entry: Dictionary, state: Dictionary) -> void:
	var flags: Dictionary = state.worldFlags
	if AFTER.has(entry.id):
		var note: Array = AFTER[entry.id]
		if flags.get(note[0], false):
			entry.hint = note[1]
			return
	match entry.id:
		"wine_cup":
			if state.t0Stage >= 2:
				entry.hint = "当夜布商离席，果然在官道埋伏。"
			elif not flags.get("FLAG_T0_SPOTTED_POISON", false):
				entry.hint = "酒中异味记在心里，再遇敬酒，须多留个心眼。"
		"bridle":
			if flags.get("FLAG_T0_HORSE_RETURNED", false):
				entry.hint = "青骢马已送还醉雪客栈。"
			elif state.currentSeason != "T0":
				if flags.get("FLAG_T0_HORSE_FOUND", false):
					entry.hint = "当时青骢马已寻回，临行却没来得及送还掌柜。"
				else:
					entry.hint = "冬雪已消，西墙外的蹄印再也看不清了。"
			elif flags.get("FLAG_T0_HORSE_FOUND", false):
				entry.hint = "青骢马已经寻回，该送还老赵掌柜了。"
			elif flags.get("CLUE_T0_HOOF", false):
				entry.hint = "西墙外已有踪迹。一匹马、两个人，往西北小树林去了。"
		"patrol_token":
			if flags.get("FLAG_T1_TOKEN_SHOWN", false):
				entry.hint = "铁柱一见这块木牌，当即让开西栅。"
			elif flags.get("FLAG_T1_GATE_OPEN", false):
				entry.hint = "铁柱已让开西栅，这块木牌并未用上。"
		"herbs":
			if state.currentSeason not in ["T0", "T1"]:
				entry.hint = "两把止血草从常山一路带在身边，当年没在广宗用上。"
			elif flags.get("FLAG_T1_TEND_WOUNDED", false):
				entry.hint = "已答应帮师姐煎药。两把止血草都在，带去伤兵营药炉便好。"
		"iron_wedge":
			if state.currentSeason != "T1":
				entry.hint = "那年水车重新转动，麦种的下落却没能追查到底。"
			elif flags.get("CLUE_CS_WHEAT", false):
				entry.hint = "麦粒散了一路，痕迹没入东南的荒庙。"
			elif flags.get("CLUE_CS_THREAD", false):
				entry.hint = "竹篱上挂着麦袋的红麻线。再沿东南土路找找。"
			elif flags.get("CLUE_CS_FOOTPRINT", false):
				entry.hint = "溪岸有两行深脚印，像是有人负重往东坡去了。"
		"ev_cs_poison_arrow":
			if flags.get("FLAG_T1_LUZHI_WARNING", false):
				entry.hint = "毒箭已在中军帐呈过，卢公吩咐把往来账册封存。"
		"ev_t2_map":
			if state.currentSeason != "T2" and not flags.get("FLAG_T2_CAOCAO_BOND", false):
				entry.hint = "当年在荒井旁夺回了布防图，却未及回汉营交还。"
			else:
				_later_note(entry, flags)
		"wheat":
			if state.currentSeason not in ["T0", "T1"]:
				entry.hint = "当年查到荒庙附近，后来便断了线索。"
		"ev_gz_zhoucang_intel":
			if flags.get("FLAG_T1_NIGHT_ALERT", false):
				entry.desc = "张梁夜袭东营，阵中放毒的祭酒都是从颍川派来督战的。"
			if flags.get("FLAG_T1_PRIEST_EXPOSED", false):
				entry.hint = "东营残旗旁，祭酒果然露出了暗司的云纹铁牌。"
		_:
			_later_note(entry, flags)


static func _later_note(entry: Dictionary, flags: Dictionary) -> void:
	match entry.id:
		"ev_t2_map":
			if flags.get("FLAG_T2_CAOCAO_BOND", false):
				entry.name = "颍川郡县布防图存记"
				entry.hint = "原图已归还曹操，他回赠一卷《孟德行军注》。"
		"ev_t2_bronze_dispatch":
			if flags.get("FLAG_T2_DECODED", false):
				entry.name = "拆封的青铜急筒"
				entry.hint = "墨衡用九宫密尺对读，广宗急令已另录成简。"
			elif flags.get("FLAG_T2_GATE_RAISED", false):
				entry.hint = "铁闸已开。回到宗祠前院，便可在此拆筒对读。"
			else:
				entry.hint = "先去前廊绞动铁闸，将急筒带回宗祠前院。"
		"ev_t2_guojia_bag":
			if flags.get("FLAG_T3_BAG_OPEN", false):
				entry.name = "拆开的青色锦囊"
				entry.hint = "丝结已解。囊中那封郭嘉手书另行收好。"
			elif flags.get("FLAG_T3_CITY_FALL", false):
				entry.hint = "广宗城破，正是郭奉孝嘱咐拆囊的时候。"
		"ev_t3_bag_open", "ev_t3_forgery", "ev_t3_edict":
			if flags.get("FLAG_YELLOW_TURBAN_MERCY", false):
				entry.hint = "众人在谷口挡住追兵，护着降卒和乡亲进了太行山。"
			elif flags.get("FLAG_T3_LIMITED_RESCUE", false):
				entry.hint = "那夜只来得及带走周仓与百余名同乡。"
			elif flags.get("FLAG_T3_KIN_ESCORT", false):
				entry.hint = "周仓与同乡正往太行山去，要送他们到北面古道。"
			elif flags.get("FLAG_T3_WANG_ROUTED", false):
				entry.hint = "王酷败退，先护送剩下的老弱入山。"
			elif entry.id == "ev_t3_bag_open":
				entry.hint = _rescue_notes(flags)
		"ev_t4_urgent":
			if flags.get("FLAG_XUSHU_FREE", false):
				entry.hint = "徐庶已脱困，随众人一同上路。"
			elif flags.get("FLAG_T4_COURT_DECLINED", false):
				entry.hint = "当日法场前，林昭最终收剑而去。"
		"ev_t4_beihai", "ev_t4_memorial":
			if entry.id == "ev_t4_beihai" and flags.get("FLAG_T4_SUBSTITUTED", false):
				entry.name = "北海章表存记"
			if flags.get("FLAG_T4_TAISHICI_JOINED", false):
				entry.hint = "松林追骑已退。北海之事了结，太史慈践诺同行。"
			elif flags.get("FLAG_T4_COUP", false):
				entry.hint = "洛阳宫变，城门紧闭，北海所托已无从再办。"
			elif flags.get("FLAG_T4_SUBSTITUTED", false):
				entry.hint = "萧七已调换两份章表，太史慈在北郊接应。"
		"ev_t5_message":
			if flags.get("FLAG_T5_ESCORT_CAO", false):
				entry.hint = "王越所托之人正是曹操。"
			elif flags.get("FLAG_T5_LEFT_MANSION", false):
				entry.hint = "武馆信使已改口约在城南破庙会合。"
		"ev_t6_freight", "ev_t6_ledger", "ev_t6_relief":
			_grain_note(entry, flags)
		"ev_t6_yuan", "ev_t6_map", "ev_t6_arrow":
			if flags.get("FLAG_SUNJIAN_WARNED", false):
				entry.hint = "太庙井旁，孙坚已经亲眼看过这件凭据。"
			elif flags.get("FLAG_T6_SILENT", false):
				entry.hint = "孙坚已经率军南归。"
		"ev_t7_old_map":
			if flags.get("FLAG_T7_CELL_OPEN", false):
				entry.hint = "最深处的玄铁石门已经打开。"
		"ev_t7_last":
			if not flags.get("CLUE_T4_TOME", false):
				entry.desc = "师父亲口传下九宫兵阵之理，将毕生剑意授予林昭。"
		"ev_t7_manuscript":
			if flags.has("FLAG_T7_CAI_TO_JIANGNAN"):
				var destination := "江南" if flags.FLAG_T7_CAI_TO_JIANGNAN else "陈留"
				entry.hint = "蔡氏父女在长安西门辞行，携书稿前往%s。" % destination


static func _grain_note(entry: Dictionary, flags: Dictionary) -> void:
	if flags.get("FLAG_T6_GRAIN_DELIVERED", false):
		if entry.id == "ev_t6_relief":
			entry.name = "万石赈粮交割存记"
		entry.hint = "孙坚已收下军粮与交割书。"
	elif flags.get("FLAG_T6_GRAIN_RESTORED", false):
		entry.hint = "后营赈粮已如数追回。"
	elif flags.get("FLAG_T6_SUN_MET", false):
		entry.hint = "众人已赶往阳人，没能在酸枣追回这批粮食。"


## 郭嘉手书只在玩家亲自拆阅后出现，三策原文不改，边注随见闻更新。
static func _rescue_notes(flags: Dictionary) -> String:
	var notes := PackedStringArray()
	if flags.get("FLAG_T3_SAVED_PORRIDGE", false):
		notes.append("麦粥已掀")
	elif flags.get("FLAG_T3_PORRIDGE_SETTLED", false):
		notes.append("未能拦下分粥人")
	else:
		notes.append("粥棚仍在分粥")
	if flags.get("FLAG_T3_EXPOSED_FAKE_ORDER", false):
		notes.append("假令已取")
	elif flags.get("CLUE_T3_OVERHEARD", false):
		notes.append("听见密谋，尚待取证")
	else:
		notes.append("密令尚未查明")
	notes.append("山道已通" if flags.get("FLAG_T3_CLEARED_ESCAPE_PATH", false) else "山道待清")
	return "。".join(notes) + "。"


static func owns(state: Dictionary, id: String) -> bool:
	return ITEMS.has(id) and id in state.get("evidenceBag", [])


## 同一问所需的两证必须不同，追问只从题本副本去掉刚刚呈过的那一件。
## 保留原始物证及其他轮次的候选，错证重选和读档都沿用相同的追问题本。
static func after_first(cards: Array, shown: String) -> Array:
	var remaining := cards.duplicate()
	remaining.erase(shown)
	return remaining


## 一轮允许多种正确证物。按题面检查交集，避免终审误要求两份军情都已获得。
static func can_present(state: Dictionary, trial: Dictionary) -> bool:
	for row in trial.rounds:
		var available := false
		for id in row.accept:
			if id in trial.cards and owns(state, id):
				available = true
				break
		if not available:
			return false
	return true


static func card(id: String) -> Dictionary:
	var row: Array = ITEMS[id]
	var icon: String = row[5] if row.size() > 5 else ICONS.get(id, id)
	return {"id": id, "evidence_id": id, "name": row[1], "source": row[2],
		"desc": row[3], "hint": row[4], "icon_id": icon}
