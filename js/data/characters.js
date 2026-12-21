window.HanMo = window.HanMo || {};

// v2.2 角色人物志（含五维/兵器/奇艺、三槽装备、好感羁绊被动、性格小传、战斗喊招台词）
window.HanMo.CHARACTER_TEMPLATES = {
  protagonist: {
    id: 'protagonist', name: '林昭', title: '游侠剑客传人', role: '剑客 / 可走刚猛或轻灵流',
    personality: '沉稳果决 · 剑胆琴心',
    bio: '燕赵隐世剑客门下弟子，师父因一封洛阳密信下落不明，遂与师姐携剑下山，在乱世烽烟中寻找师门与苍生之道。',
    color: '#d9a441',
    spriteStyle: 'swordsman',
    palette: { cloak: '#2c4c6b', robe: '#e8dfd0', hair: '#1d1917', accent: '#d9a441' },
    attrs: { str: 20, con: 20, agi: 23, nei: 18, int: 24 },
    weapons: { sword: 26, blade: 10, spear: 8, fist: 14, dart: 8 },
    arts: { medical: 8, poison: 5, mechanism: 14, formation: 18 },
    baseQi: { maxQi: 5, startQi: 1 },
    equipment: { weapon: null, armor: null, accessory: null },
    affinity: 50,
    bond: { threshold: 0, name: '燕赵剑心', desc: '主角剑道底蕴：剑法造诣 +3', stats: { sword: 3 } },
    shouts: ['剑出燕赵，破！', '看我这一剑！', '莫小看江湖游侠！'],
    defaultPos: { row: 1, col: 0 },
    equippedSkills: ['basic_sword', 'pierce_cloud'],
    neigong: 'daoyin_basic', meridians: []
  },
  su_qingyi: {
    id: 'su_qingyi', name: '苏清漪', title: '同门师姐', role: '医家灵剑 / 高身法轻灵流',
    personality: '外柔内刚 · 妙手仁心',
    bio: '林昭同门师姐，自幼随师父习剑并旁通医理针砭。虽不喜杀伐，但在师弟身陷险境时从不退缩半步。',
    color: '#52b88a',
    spriteStyle: 'maiden',
    palette: { cloak: '#2d6e5a', robe: '#f0ece1', hair: '#211c1a', accent: '#7ce0b2' },
    attrs: { str: 12, con: 16, agi: 28, nei: 24, int: 22 },
    weapons: { sword: 18, blade: 4, spear: 4, fist: 20, dart: 10 },
    arts: { medical: 34, poison: 10, mechanism: 8, formation: 12 },
    baseQi: { maxQi: 5, startQi: 2 },
    equipment: { weapon: null, armor: null, accessory: null },
    affinity: 35,
    bond: { threshold: 30, name: '同门相护', desc: '羁绊达 30 激活：医术 +6，气血 +15', stats: { medical: 6, hp: 15 } },
    shouts: ['师弟小心，我来护法！', '青囊回春，百毒皆消！', '莫要轻举妄动！'],
    defaultPos: { row: 0, col: 1 },
    equippedSkills: ['basic_needle', 'qingxin_heal'],
    neigong: 'daoyin_basic', meridians: []
  },
  zhao_yun: {
    id: 'zhao_yun', name: '赵云', title: '常山青年豪杰（字子龙）', role: '前排枪客 / 龙胆闪避反击',
    personality: '忠勇仁厚 · 胆大心细',
    bio: '常山真定人，生得姿颜雄伟、武艺超群。黄巾初起之际率乡里子弟护卫桑梓，与林昭不打不相识，誓以仁义平乱世。',
    color: '#6ec4e8',
    spriteStyle: 'spearman',
    palette: { cloak: '#2d577a', robe: '#f2f4f7', hair: '#18181a', accent: '#78d2f5' },
    attrs: { str: 24, con: 24, agi: 31, nei: 22, int: 24 },
    weapons: { sword: 18, blade: 10, spear: 38, fist: 16, dart: 10 },
    arts: { medical: 10, poison: 5, mechanism: 10, formation: 22 },
    baseQi: { maxQi: 5, startQi: 2 },
    equipment: { weapon: 'silver_spear', armor: null, accessory: null },
    affinity: 25,
    bond: { threshold: 30, name: '常山之誓', desc: '羁绊达 30 激活：身法 +4，枪戟 +6', stats: { agi: 4, spear: 6 } },
    shouts: ['常山赵子龙在此，休伤百姓！', '七探盘蛇，枪出如龙！', '一身都是胆！'],
    defaultPos: { row: 0, col: 0 },
    equippedSkills: ['basic_spear', 'changshan_spear', 'dragon_counter'],
    neigong: 'longdan_heart', meridians: ['qiao1']
  },
  mo_heng: {
    id: 'mo_heng', name: '墨衡', title: '墨家机关游侠', role: '重装铁壁 / 机关阵法大师',
    personality: '嘴硬心热 · 巧思绝伦',
    bio: '燕赵墨家矩子旁支传人，不屑世家倾轧，专以机关巧术与守御阵法救民水火。看似冷僻木讷，实则最重义气。',
    color: '#6b94c7',
    spriteStyle: 'armored',
    palette: { cloak: '#3f4959', robe: '#4f3e2e', hair: '#26211e', accent: '#8cbce8' },
    attrs: { str: 26, con: 30, agi: 16, nei: 20, int: 28 },
    weapons: { sword: 10, blade: 22, spear: 12, fist: 18, dart: 28 },
    arts: { medical: 8, poison: 12, mechanism: 40, formation: 32 },
    baseQi: { maxQi: 5, startQi: 2 },
    equipment: { weapon: 'mojia_crossbow', armor: null, accessory: null },
    affinity: 25,
    bond: { threshold: 30, name: '非攻兼爱', desc: '羁绊达 30 激活：机关 +6，阵法 +6', stats: { mechanism: 6, formation: 6 } },
    shouts: ['墨守成规？看我的玄甲大阵！', '千机连弩，透甲穿云！', '敢动我兄弟试试！'],
    defaultPos: { row: 2, col: 0 },
    equippedSkills: ['basic_blade', 'iron_bulwark', 'mechanism_bolt', 'mojia_aegis'],
    neigong: 'iron_shirt', meridians: ['ren1']
  },
  shi_a: {
    id: 'shi_a', name: '史阿', title: '王越亲传弟子（助战）', role: '燕赵剑豪 / 轻灵十字爆发',
    personality: '冷峻孤傲 · 剑意如虹',
    bio: '燕赵第一剑客王越亲传高徒，奉师命北上涿郡接应林昭并追查马元义洛阳暗桩，约定来日洛阳再会。',
    color: '#cf5946',
    spriteStyle: 'swordsman',
    palette: { cloak: '#6e231e', robe: '#2e2926', hair: '#171514', accent: '#e3b256' },
    attrs: { str: 26, con: 24, agi: 34, nei: 26, int: 24 },
    weapons: { sword: 46, blade: 16, spear: 12, fist: 20, dart: 12 },
    arts: { medical: 10, poison: 8, mechanism: 12, formation: 24 },
    baseQi: { maxQi: 6, startQi: 2 },
    equipment: { weapon: null, armor: null, accessory: null },
    affinity: 35,
    bond: { threshold: 30, name: '王越剑脉', desc: '羁绊达 30 激活：剑法 +6，会心 +4%', stats: { sword: 6, critRate: 0.04 } },
    shouts: ['师尊所授，一剑裂空！', '妖道受死！', '孤鸿掠影，无处可逃！'],
    defaultPos: { row: 2, col: 1 },
    equippedSkills: ['basic_sword', 'sweep_wind', 'snow_evade', 'wangyue_cross'],
    neigong: 'yanzhao_heart', meridians: ['du1']
  }
};

// ================= 遭遇战配置（T0 初出茅庐 → T1 初露锋芒 逐层递进） =================
window.HanMo.ENCOUNTERS = {
  // === T0 战役 ===
  t0_ambush: {
    id: 't0_ambush',
    title: '客栈雪夜 · 太平道暗桩截杀',
    subtitle: '敌方摆出「锋矢阵」，先摆好【两仪剑阵】站稳脚跟，优先集火击倒其前排阵眼破阵！',
    rewards: { exp: 70, silver: 45, unlockSkill: 'snow_evade', unlockNeigong: 'yanzhao_heart' },
    enemies: [
      {
        id: 'e_bandit_1', name: '黄巾力士', role: '前排刀兵（阵眼）', isBoss: false, spriteStyle: 'armored',
        palette: { cloak: '#8a6b24', robe: '#3d3326', hair: '#1a1612', accent: '#d9b44a' },
        row: 1, col: 0, hp: 145,
        attrs: { str: 18, con: 18, agi: 14, nei: 10, int: 10 },
        weapons: { sword: 10, blade: 18, fist: 10, dart: 5 },
        arts: { medical: 5, poison: 5, mechanism: 5, formation: 10 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'sweep_wind']
      },
      {
        id: 'e_scout_1', name: '太平道暗哨', role: '中排剑手（阵眼）', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#7a5920', robe: '#2b241d', hair: '#1a1612', accent: '#e0be53' },
        row: 0, col: 1, hp: 115,
        attrs: { str: 17, con: 13, agi: 20, nei: 14, int: 14 },
        weapons: { sword: 20, blade: 8, fist: 8, dart: 8 },
        arts: { medical: 5, poison: 12, mechanism: 5, formation: 12 },
        maxQi: 5, startQi: 1, skills: ['basic_sword', 'enemy_talisman_slash']
      },
      {
        id: 'e_scout_2', name: '黄巾流民兵', role: '中排刀兵（阵眼）', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#6e582b', robe: '#3b3227', hair: '#1a1612', accent: '#c7a448' },
        row: 2, col: 1, hp: 105,
        attrs: { str: 15, con: 12, agi: 16, nei: 8, int: 8 },
        weapons: { sword: 8, blade: 14, fist: 8, dart: 5 },
        arts: { medical: 5, poison: 5, mechanism: 5, formation: 8 },
        maxQi: 5, startQi: 1, skills: ['basic_blade']
      }
    ]
  },
  t0_daoist_duel: {
    id: 't0_daoist_duel',
    title: '支线奇遇 · 切磋游方道人',
    subtitle: '游方道人摆出「三才守阵」考验你的破阵实力！胜出获赠【惊鸿震退掌】与【三才守阵】！',
    rewards: { exp: 75, silver: 40, unlockSkill: 'knockback_palm', unlockFormation: 'sancai', unlockNeigong: 'taiping_breath' },
    enemies: [
      {
        id: 'e_monk_1', name: '护法木人', role: '阵眼前排（高体质）', isBoss: false, spriteStyle: 'armored',
        palette: { cloak: '#5c4632', robe: '#473628', hair: '#291f17', accent: '#c9a059' },
        row: 1, col: 0, hp: 165,
        attrs: { str: 18, con: 24, agi: 12, nei: 10, int: 10 },
        weapons: { sword: 10, blade: 18, fist: 16, dart: 5 },
        arts: { medical: 5, poison: 5, mechanism: 18, formation: 10 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'iron_bulwark']
      },
      {
        id: 'e_daoist', name: '游方青衣道', role: '阵眼中枢（高阵法）', isBoss: false, spriteStyle: 'daoist',
        palette: { cloak: '#355c6e', robe: '#d9d3c3', hair: '#262321', accent: '#86c5e0' },
        row: 1, col: 1, hp: 180,
        attrs: { str: 20, con: 18, agi: 24, nei: 22, int: 24 },
        weapons: { sword: 24, blade: 10, fist: 18, dart: 10 },
        arts: { medical: 18, poison: 12, mechanism: 16, formation: 26 },
        maxQi: 5, startQi: 2, skills: ['basic_sword', 'enemy_talisman_slash']
      },
      {
        id: 'e_monk_2', name: '炼气童子', role: '阵眼后排', isBoss: false, spriteStyle: 'daoist',
        palette: { cloak: '#43697a', robe: '#cfc8b8', hair: '#24201e', accent: '#99d1e8' },
        row: 1, col: 2, hp: 125,
        attrs: { str: 14, con: 14, agi: 20, nei: 20, int: 18 },
        weapons: { sword: 14, blade: 8, fist: 18, dart: 8 },
        arts: { medical: 14, poison: 10, mechanism: 8, formation: 12 },
        maxQi: 5, startQi: 1, skills: ['basic_needle', 'enemy_talisman_slash']
      }
    ]
  },
  t0_boss: {
    id: 't0_boss',
    title: '序章决战 · 血战玄符道人（史阿助战！）',
    subtitle: '玄符道人精通【毒术】且每 2 回合蓄力五雷咒！苏清漪的高医术可驱散中毒，寒霜点穴指可打断蓄力！',
    rewards: { exp: 135, silver: 120, unlockSkill: 'yanzhao_t_sword', unlockFormation: 'heyi', unlockNeigong: 'iron_shirt', dropEquip: 'iron_sword' },
    enemies: [
      {
        id: 'e_guard_front', name: '黄巾铁卫', role: '锋矢阵眼·前排', isBoss: false, spriteStyle: 'armored',
        palette: { cloak: '#803425', robe: '#3a2b24', hair: '#171412', accent: '#e0aa4c' },
        row: 1, col: 0, hp: 225,
        attrs: { str: 22, con: 26, agi: 14, nei: 14, int: 12 },
        weapons: { sword: 12, blade: 24, fist: 16, dart: 6 },
        arts: { medical: 6, poison: 10, mechanism: 8, formation: 16 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'iron_bulwark']
      },
      {
        id: 'e_elite_top', name: '马元义死士·左', role: '锋矢阵眼·中上', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#732920', robe: '#2b201c', hair: '#171412', accent: '#e8b95b' },
        row: 0, col: 1, hp: 165,
        attrs: { str: 22, con: 18, agi: 26, nei: 18, int: 16 },
        weapons: { sword: 26, blade: 12, fist: 12, dart: 10 },
        arts: { medical: 6, poison: 16, mechanism: 8, formation: 14 },
        maxQi: 5, startQi: 1, skills: ['basic_sword', 'enemy_talisman_slash']
      },
      {
        id: 'e_elite_bot', name: '马元义死士·右', role: '锋矢阵眼·中下', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#732920', robe: '#2b201c', hair: '#171412', accent: '#e8b95b' },
        row: 2, col: 1, hp: 165,
        attrs: { str: 22, con: 18, agi: 24, nei: 18, int: 16 },
        weapons: { sword: 26, blade: 12, fist: 12, dart: 10 },
        arts: { medical: 6, poison: 16, mechanism: 8, formation: 14 },
        maxQi: 5, startQi: 1, skills: ['basic_sword', 'enemy_talisman_slash']
      },
      {
        id: 'e_boss_xuanfu', name: '玄符道人', role: '太平道毒术暗使 Boss', isBoss: true, spriteStyle: 'daoist',
        palette: { cloak: '#591b24', robe: '#c9a64d', hair: '#e8e2d5', accent: '#ffcf5c' },
        row: 1, col: 2, hp: 310,
        attrs: { str: 18, con: 22, agi: 24, nei: 30, int: 28 },
        weapons: { sword: 22, blade: 10, fist: 22, dart: 16 },
        arts: { medical: 14, poison: 38, mechanism: 12, formation: 26 },
        maxQi: 6, startQi: 2, chargeEvery: 2, chargeSkill: 'boss_thunder_t',
        shouts: ['苍天已死，尝尝五雷天咒！', '五毒蚀骨，岂容尔等嚣张！'],
        skills: ['basic_needle', 'poison_talisman']
      }
    ]
  },

  // === T1（184春·黄巾初起）全新战役 ===
  t1_changshan_raid: {
    id: 't1_changshan_raid',
    title: '常山护村战 · 青年赵云并肩破贼',
    subtitle: '与常山青年【赵云】联手击退劫掠村庄的黄巾渠帅分队！试试赵云的【龙胆回马枪】！',
    rewards: { exp: 110, silver: 75, unlockSkill: 'changshan_spear', unlockNeigong: 'longdan_heart' },
    enemies: [
      {
        id: 'c_1', name: '黄巾劫粮先锋', role: '鹤翼阵眼·前上', isBoss: false, spriteStyle: 'armored',
        palette: { cloak: '#8a6220', robe: '#3d3020', hair: '#1a1510', accent: '#e3bd56' },
        row: 0, col: 0, hp: 195,
        attrs: { str: 22, con: 22, agi: 18, nei: 12, int: 12 },
        weapons: { sword: 12, blade: 24, fist: 12, dart: 6 },
        arts: { medical: 6, poison: 8, mechanism: 6, formation: 16 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'sweep_wind']
      },
      {
        id: 'c_2', name: '黄巾悍刀手', role: '鹤翼阵眼·前下', isBoss: false, spriteStyle: 'armored',
        palette: { cloak: '#8a6220', robe: '#3d3020', hair: '#1a1510', accent: '#e3bd56' },
        row: 2, col: 0, hp: 195,
        attrs: { str: 23, con: 21, agi: 18, nei: 12, int: 12 },
        weapons: { sword: 12, blade: 24, fist: 12, dart: 6 },
        arts: { medical: 6, poison: 8, mechanism: 6, formation: 16 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'split_mountain']
      },
      {
        id: 'c_3', name: '黄巾小渠帅·程远志部', role: '鹤翼阵眼·中枢', isBoss: true, spriteStyle: 'swordsman',
        palette: { cloak: '#7a2c1c', robe: '#c7a246', hair: '#1d1814', accent: '#ffe078' },
        row: 1, col: 1, hp: 270,
        attrs: { str: 25, con: 24, agi: 23, nei: 20, int: 18 },
        weapons: { sword: 24, blade: 28, fist: 18, dart: 10 },
        arts: { medical: 8, poison: 20, mechanism: 8, formation: 22 },
        maxQi: 5, startQi: 2, shouts: ['这常山村的粮草归我黄天军了！'],
        skills: ['basic_blade', 'enemy_talisman_slash', 'poison_talisman']
      }
    ]
  },
  t1_camp_supply: {
    id: 't1_camp_supply',
    title: '广宗守粮战 · 助墨衡破工兵奇袭',
    subtitle: '墨衡携机关奇术暂入战阵！击退纵火偷袭北军粮仓的黄巾精锐！',
    rewards: { exp: 120, silver: 85, unlockSkill: 'iron_bulwark', unlockFormation: 'bagua' },
    enemies: [
      {
        id: 's_1', name: '黄巾盾牌手', role: '前排硬盾（岿然不动）', isBoss: false, spriteStyle: 'armored',
        immuneKnockback: true,
        palette: { cloak: '#6b5324', robe: '#362d20', hair: '#181410', accent: '#d6af52' },
        row: 1, col: 0, hp: 250,
        attrs: { str: 20, con: 30, agi: 12, nei: 14, int: 12 },
        weapons: { sword: 10, blade: 22, fist: 16, dart: 6 },
        arts: { medical: 6, poison: 8, mechanism: 12, formation: 18 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'iron_bulwark']
      },
      {
        id: 's_2', name: '黄巾纵火工兵', role: '中排机关手', isBoss: false, spriteStyle: 'daoist',
        palette: { cloak: '#7d3a1e', robe: '#3d2a1d', hair: '#181410', accent: '#ff9d52' },
        row: 0, col: 1, hp: 180,
        attrs: { str: 18, con: 18, agi: 24, nei: 20, int: 24 },
        weapons: { sword: 14, blade: 12, fist: 12, dart: 26 },
        arts: { medical: 6, poison: 24, mechanism: 28, formation: 14 },
        maxQi: 5, startQi: 2, skills: ['basic_needle', 'poison_talisman']
      },
      {
        id: 's_3', name: '黄巾暗袭刺客', role: '中排轻灵剑手', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#5c3b20', robe: '#261e17', hair: '#181410', accent: '#e8bd5a' },
        row: 2, col: 1, hp: 175,
        attrs: { str: 18, con: 16, agi: 30, nei: 18, int: 18 },
        weapons: { sword: 28, blade: 12, fist: 16, dart: 12 },
        arts: { medical: 6, poison: 18, mechanism: 10, formation: 12 },
        maxQi: 5, startQi: 2, skills: ['basic_sword', 'snow_evade']
      }
    ]
  },
  t1_zhoucang_spar: {
    id: 't1_zhoucang_spar',
    title: '广宗外围 · 与黄巾义士周仓较量',
    subtitle: '周仓天生神力、刀法刚猛，以武会友赢下此战即可获其敬重与上乘刀法《裂山破军斩》！',
    rewards: { exp: 115, silver: 60, unlockSkill: 'split_mountain' },
    enemies: [
      {
        id: 'z_boss', name: '周仓', role: '黄巾义士（高臂力大刀）', isBoss: true, spriteStyle: 'armored',
        immuneKnockback: true,
        palette: { cloak: '#6b471d', robe: '#2e241b', hair: '#171310', accent: '#f0c55b' },
        row: 1, col: 0, hp: 320,
        attrs: { str: 32, con: 28, agi: 20, nei: 18, int: 16 },
        weapons: { sword: 14, blade: 38, fist: 24, dart: 8 },
        arts: { medical: 8, poison: 6, mechanism: 8, formation: 16 },
        maxQi: 6, startQi: 2, shouts: ['好汉子，接我这招裂山破军！', '哈哈，够痛快！'],
        skills: ['basic_blade', 'split_mountain']
      },
      {
        id: 'z_2', name: '冀州义勇·左', role: '中排枪兵', isBoss: false, spriteStyle: 'spearman',
        palette: { cloak: '#73582a', robe: '#362d22', hair: '#1a1510', accent: '#d9b555' },
        row: 0, col: 1, hp: 165,
        attrs: { str: 20, con: 18, agi: 20, nei: 12, int: 12 },
        weapons: { sword: 12, blade: 16, spear: 22, fist: 10, dart: 6 },
        arts: { medical: 6, poison: 6, mechanism: 6, formation: 12 },
        maxQi: 5, startQi: 1, skills: ['basic_spear', 'changshan_spear']
      },
      {
        id: 'z_3', name: '冀州义勇·右', role: '中排刀兵', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#73582a', robe: '#362d22', hair: '#1a1510', accent: '#d9b555' },
        row: 2, col: 1, hp: 165,
        attrs: { str: 20, con: 18, agi: 19, nei: 12, int: 12 },
        weapons: { sword: 12, blade: 22, spear: 12, fist: 10, dart: 6 },
        arts: { medical: 6, poison: 6, mechanism: 6, formation: 12 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'sweep_wind']
      }
    ]
  },
  t1_guanyu_spar: {
    id: 't1_guanyu_spar',
    title: '营外论武 · 切磋关羽、张飞',
    subtitle: '刘备义弟关云长、张翼德应邀切磋武艺！胜出可悟得金阶刀意【春秋青龙斩】！',
    rewards: { exp: 160, silver: 100, unlockSkill: 'chunqiu_blade' },
    enemies: [
      {
        id: 'gy_1', name: '关羽（云长）', role: '绝世刀圣（高臂力刀法）', isBoss: true, spriteStyle: 'armored',
        immuneKnockback: true,
        palette: { cloak: '#1f613f', robe: '#264f3a', hair: '#141210', accent: '#f2c963' },
        row: 0, col: 0, hp: 350,
        attrs: { str: 36, con: 30, agi: 26, nei: 28, int: 28 },
        weapons: { sword: 22, blade: 52, spear: 24, fist: 22, dart: 10 },
        arts: { medical: 12, poison: 8, mechanism: 10, formation: 28 },
        maxQi: 6, startQi: 2, shouts: ['看尔乃插标卖首尔……哈哈，小友接刀！', '青龙偃月，势不可挡！'],
        skills: ['basic_blade', 'split_mountain', 'chunqiu_blade']
      },
      {
        id: 'zf_1', name: '张飞（翼德）', role: '刚猛枪豪（高爆发）', isBoss: true, spriteStyle: 'spearman',
        immuneKnockback: true,
        palette: { cloak: '#2c2520', robe: '#473629', hair: '#12100e', accent: '#e07946' },
        row: 2, col: 0, hp: 340,
        attrs: { str: 38, con: 32, agi: 22, nei: 22, int: 18 },
        weapons: { sword: 14, blade: 24, spear: 48, fist: 28, dart: 8 },
        arts: { medical: 6, poison: 6, mechanism: 8, formation: 20 },
        maxQi: 6, startQi: 2, shouts: ['燕人张翼德在此，痛快战一场！'],
        skills: ['basic_spear', 'changshan_spear', 'iron_bulwark']
      }
    ]
  },
  t1_boss_zhangliang: {
    id: 't1_boss_zhangliang',
    title: '第一幕终战 · 广宗夜破人公将军张梁',
    subtitle: '张梁亲率五人满编「奇门八卦阵」，前排重盾带【⚓岿然不动·免击退】！活用 4 人阵法、护盾、医术驱散与点穴打断决胜！',
    rewards: { exp: 220, silver: 180, unlockSkill: 'baicao_needle', unlockNeigong: 'taixue_qi', dropEquip: 'mojia_ring' },
    enemies: [
      {
        id: 'zl_front', name: '黄天力士统领', role: '阵眼前排（⚓免击退）', isBoss: false, spriteStyle: 'armored',
        immuneKnockback: true,
        palette: { cloak: '#7d571a', robe: '#3d2d18', hair: '#171310', accent: '#f0c456' },
        row: 0, col: 0, hp: 285,
        attrs: { str: 26, con: 32, agi: 16, nei: 18, int: 14 },
        weapons: { sword: 14, blade: 28, fist: 22, dart: 8 },
        arts: { medical: 8, poison: 12, mechanism: 12, formation: 20 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'iron_bulwark']
      },
      {
        id: 'zl_mid_front', name: '黄巾重戟卫', role: '中路前排', isBoss: false, spriteStyle: 'spearman',
        palette: { cloak: '#754e1a', robe: '#332618', hair: '#171310', accent: '#e3b549' },
        row: 1, col: 0, hp: 235,
        attrs: { str: 25, con: 24, agi: 20, nei: 16, int: 14 },
        weapons: { sword: 14, blade: 22, spear: 28, fist: 14, dart: 8 },
        arts: { medical: 6, poison: 14, mechanism: 8, formation: 16 },
        maxQi: 5, startQi: 1, skills: ['basic_spear', 'changshan_spear']
      },
      {
        id: 'zl_center', name: '太平道大祭酒', role: '阵眼中枢（毒术师）', isBoss: false, spriteStyle: 'daoist',
        palette: { cloak: '#5e2b54', robe: '#c9a64d', hair: '#d9d4c7', accent: '#e396ff' },
        row: 1, col: 1, hp: 230,
        attrs: { str: 16, con: 20, agi: 24, nei: 30, int: 28 },
        weapons: { sword: 18, blade: 10, fist: 20, dart: 14 },
        arts: { medical: 16, poison: 38, mechanism: 14, formation: 30 },
        maxQi: 6, startQi: 2, skills: ['basic_needle', 'poison_talisman']
      },
      {
        id: 'zl_bot_back', name: '黄巾符箭手', role: '阵眼后下', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#6b4720', robe: '#2b2017', hair: '#171310', accent: '#e6b850' },
        row: 2, col: 2, hp: 195,
        attrs: { str: 20, con: 18, agi: 28, nei: 20, int: 22 },
        weapons: { sword: 16, blade: 10, fist: 12, dart: 30 },
        arts: { medical: 8, poison: 24, mechanism: 18, formation: 18 },
        maxQi: 5, startQi: 2, skills: ['basic_needle', 'enemy_talisman_slash']
      },
      {
        id: 'zl_boss', name: '人公将军·张梁', role: '太平道三公 Boss', isBoss: true, spriteStyle: 'daoist',
        immuneKnockback: true,
        palette: { cloak: '#80231b', robe: '#e0b84c', hair: '#1a1612', accent: '#ffe77a' },
        row: 1, col: 2, hp: 390,
        attrs: { str: 28, con: 28, agi: 26, nei: 36, int: 32 },
        weapons: { sword: 32, blade: 26, fist: 28, dart: 16 },
        arts: { medical: 18, poison: 42, mechanism: 16, formation: 34 },
        maxQi: 6, startQi: 2, chargeEvery: 2, chargeSkill: 'yellow_heaven_wrath',
        shouts: ['苍天已死，黄天当立！', '吾乃人公将军张梁，领受黄天雷狱！'],
        skills: ['basic_sword', 'poison_talisman', 'split_mountain']
      }
    ]
  },

  // === 演武试阵 ===
  arena_test: {
    id: 'arena_test',
    title: '燕赵演武场 · 四将多维演练',
    subtitle: '自由体验【龙胆回马枪】【墨守玄甲阵】【铁壁守心诀】【踏雪燕返】【千机连弩】全流派博弈！',
    rewards: { exp: 65, silver: 40 },
    enemies: [
      {
        id: 'a_1', name: '铁甲校尉', role: '前排阵眼（⚓免击退）', isBoss: false, spriteStyle: 'armored',
        immuneKnockback: true,
        palette: { cloak: '#4d5866', robe: '#2b3038', hair: '#1c1a18', accent: '#c9b485' },
        row: 1, col: 0, hp: 230,
        attrs: { str: 22, con: 28, agi: 16, nei: 14, int: 14 },
        weapons: { sword: 14, blade: 24, fist: 16, dart: 8 },
        arts: { medical: 8, poison: 6, mechanism: 10, formation: 18 },
        maxQi: 5, startQi: 1, skills: ['basic_blade', 'iron_bulwark']
      },
      {
        id: 'a_2', name: '轻骑剑手', role: '中上阵眼', isBoss: false, spriteStyle: 'swordsman',
        palette: { cloak: '#5b4238', robe: '#2e2420', hair: '#1c1a18', accent: '#d9a452' },
        row: 0, col: 1, hp: 165,
        attrs: { str: 20, con: 16, agi: 28, nei: 18, int: 18 },
        weapons: { sword: 26, blade: 10, fist: 12, dart: 10 },
        arts: { medical: 8, poison: 8, mechanism: 10, formation: 16 },
        maxQi: 5, startQi: 1, skills: ['basic_sword', 'snow_evade']
      },
      {
        id: 'a_3', name: '毒箭暗卫', role: '中下阵眼', isBoss: false, spriteStyle: 'daoist',
        palette: { cloak: '#5b4238', robe: '#2e2420', hair: '#1c1a18', accent: '#d9a452' },
        row: 2, col: 1, hp: 160,
        attrs: { str: 18, con: 15, agi: 24, nei: 20, int: 22 },
        weapons: { sword: 12, blade: 8, fist: 14, dart: 24 },
        arts: { medical: 8, poison: 28, mechanism: 14, formation: 14 },
        maxQi: 5, startQi: 1, skills: ['basic_needle', 'poison_talisman']
      },
      {
        id: 'a_4', name: '演武教头', role: '后排主将 Boss', isBoss: true, spriteStyle: 'armored',
        palette: { cloak: '#7a2520', robe: '#3d2c20', hair: '#d8d1c5', accent: '#f0c05a' },
        row: 1, col: 2, hp: 295,
        attrs: { str: 24, con: 24, agi: 22, nei: 28, int: 26 },
        weapons: { sword: 28, blade: 20, fist: 20, dart: 12 },
        arts: { medical: 14, poison: 26, mechanism: 16, formation: 28 },
        maxQi: 6, startQi: 2, chargeEvery: 2, chargeSkill: 'boss_thunder_t',
        shouts: ['好小子，看看你经脉练得如何！'],
        skills: ['basic_sword', 'enemy_talisman_slash']
      }
    ]
  }
};

// 从五维 + 兵器 + 奇艺 + 经脉 + 内功 + 3槽装备 + 羁绊 推导完整实战面板
window.HanMo.computeUnitStats = function (charState) {
  const attrs = { ...charState.attrs };
  const weapons = { ...charState.weapons };
  const arts = { ...charState.arts };
  let bonusHp = 0, hpPct = 0, maxQi = (charState.baseQi && charState.baseQi.maxQi) || 5;
  let startQi = (charState.baseQi && charState.baseQi.startQi) || 1;
  let critRate = 0.04, dodgeRate = 0.02, qiRegen = 0, regenPct = 0, frontDmgReduce = 0, critQi = 0;

  const applyBonus = (st) => {
    if (!st) return;
    ['str', 'con', 'agi', 'nei', 'int'].forEach(k => { if (st[k]) attrs[k] += st[k]; });
    ['sword', 'blade', 'spear', 'fist', 'dart'].forEach(k => { if (st[k]) weapons[k] = (weapons[k] || 0) + st[k]; });
    ['medical', 'poison', 'mechanism', 'formation'].forEach(k => { if (st[k]) arts[k] = (arts[k] || 0) + st[k]; });
    if (st.hp) bonusHp += st.hp;
    if (st.hpPct) hpPct += st.hpPct;
    if (st.maxQi) maxQi += st.maxQi;
    if (st.startQi) startQi += st.startQi;
    if (st.critRate) critRate += st.critRate;
    if (st.dodgeRate) dodgeRate += st.dodgeRate;
    if (st.qiRegen) qiRegen += st.qiRegen;
    if (st.regenPct) regenPct += st.regenPct;
    if (st.frontDmgReduce) frontDmgReduce += st.frontDmgReduce;
    if (st.critQi) critQi += st.critQi;
  };

  // 1. 经脉
  const unlocked = new Set(charState.meridians || []);
  for (const branch of window.HanMo.MERIDIAN_TREE) {
    for (const node of branch.nodes) {
      if (unlocked.has(node.id)) applyBonus(node.stats);
    }
  }

  // 2. 内功
  const ng = window.HanMo.NEIGONG[charState.neigong];
  if (ng) applyBonus(ng.stats);

  // 3. 装备三槽
  const eq = charState.equipment || {};
  ['weapon', 'armor', 'accessory'].forEach(slot => {
    const itemId = eq[slot];
    if (itemId && window.HanMo.EQUIPMENT && window.HanMo.EQUIPMENT[itemId]) {
      applyBonus(window.HanMo.EQUIPMENT[itemId].stats);
    }
  });

  // 4. 羁绊被动
  const bondActive = charState.bond && (charState.affinity || 0) >= charState.bond.threshold;
  if (bondActive) applyBonus(charState.bond.stats);

  const hp = Math.round((75 + attrs.con * 4.5 + bonusHp) * (1 + hpPct));
  const def = Math.round(attrs.con * 0.85 + attrs.nei * 0.25);
  const spd = 10 + attrs.agi;
  critRate += attrs.agi * 0.002 + attrs.int * 0.001;
  dodgeRate += attrs.agi * 0.002;

  return {
    attrs, weapons, arts, bondActive,
    hp, def, spd, maxQi, startQi, critRate, dodgeRate,
    qiRegen, regenPct, frontDmgReduce, critQi
  };
};
