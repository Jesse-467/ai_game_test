window.HanMo = window.HanMo || {};

// v2.2 四阶武学体系（白 low / 蓝 mid / 紫 epic / 金 high）+ 修炼重数 1~5 重（每重威力 +12%）
window.HanMo.SKILL_LEVEL_COSTS = { 1: 45, 2: 75, 3: 115, 4: 165 }; // 升至下一重所需修为
window.HanMo.SKILL_MAX_LEVEL = 5;

window.HanMo.getScaledPowerRange = function (skill, level) {
  const lv = Math.max(1, Math.min(5, level || 1));
  const mult = 1 + (lv - 1) * 0.12;
  const [lo, hi] = skill.powerRange || [85, 98];
  return [Math.round(lo * mult), Math.round(hi * mult)];
};

window.HanMo.SKILLS = {
  // ================= 白阶·粗浅（0耗回+2气，单点同排最前） =================
  basic_sword: {
    id: 'basic_sword', name: '燕赵平剑', tier: 'low', cost: 0, qiGain: 2,
    powerRange: [85, 98], weaponType: 'sword',
    scaling: { mode: 'weapon', weaponKey: 'sword' },
    scalingTag: '臂力↑ 剑法↑',
    targetSide: 'enemy', shape: 'front_row', shapeLabel: '同排最前·单点',
    desc: '粗浅剑招，攻敌同排最前一人，回复 2 点真气。'
  },
  basic_blade: {
    id: 'basic_blade', name: '劈山横刀', tier: 'low', cost: 0, qiGain: 2,
    powerRange: [88, 102], weaponType: 'blade',
    scaling: { mode: 'weapon', weaponKey: 'blade' },
    scalingTag: '臂力↑ 刀法↑',
    targetSide: 'enemy', shape: 'front_row', shapeLabel: '同排最前·单点',
    desc: '沉稳刀法，斩击同排最前一人，回复 2 点真气。'
  },
  basic_spear: {
    id: 'basic_spear', name: '常山点枪', tier: 'low', cost: 0, qiGain: 2,
    powerRange: [86, 100], weaponType: 'spear',
    scaling: { mode: 'weapon', weaponKey: 'spear' },
    scalingTag: '臂力↑ 枪戟↑',
    targetSide: 'enemy', shape: 'front_row', shapeLabel: '同排最前·单点',
    desc: '迅捷枪招，直刺同排最前一人，回复 2 点真气。'
  },
  basic_needle: {
    id: 'basic_needle', name: '青囊拂穴', tier: 'low', cost: 0, qiGain: 2,
    powerRange: [78, 90], weaponType: 'fist',
    scaling: { mode: 'weapon', weaponKey: 'fist', altAttr: 'nei' },
    scalingTag: '内力↑ 拳掌↑',
    targetSide: 'enemy', shape: 'front_row', shapeLabel: '同排最前·单点',
    desc: '以气御指轻点前敌，回复 2 点真气。'
  },

  // ================= 蓝阶·登堂（2~3耗气，基础范围/回春/奇功） =================
  pierce_cloud: {
    id: 'pierce_cloud', name: '穿云直刺', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [108, 124], weaponType: 'sword', armorPen: 0.20,
    scaling: { mode: 'weapon', weaponKey: 'sword' },
    scalingTag: '臂力↑ 剑法↑',
    targetSide: 'enemy', shape: 'pierce_row', shapeLabel: '同排最前·横行穿透',
    desc: '贯通整条横行（前中后3格），附带 20% 破甲。'
  },
  changshan_spear: {
    id: 'changshan_spear', name: '常山七探枪', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [112, 128], weaponType: 'spear', armorPen: 0.22,
    scaling: { mode: 'weapon', weaponKey: 'spear' },
    scalingTag: '臂力↑ 枪戟↑',
    targetSide: 'enemy', shape: 'pierce_row', shapeLabel: '同排最前·枪贯整行',
    desc: '常山秘传枪法，一枪穿行直透敌阵后排，附带 22% 破甲。'
  },
  sweep_wind: {
    id: 'sweep_wind', name: '破风横扫', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [102, 118], weaponType: 'sword',
    scaling: { mode: 'weapon', weaponKey: 'sword' },
    scalingTag: '臂力↑ 剑法↑',
    targetSide: 'enemy', shape: 'sweep_col', shapeLabel: '同排最前·纵列横扫',
    desc: '横扫目标所在整列（上中下3格），克制前排扎堆阵型。'
  },
  qingxin_heal: {
    id: 'qingxin_heal', name: '清心回春诀', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [105, 122], weaponType: 'medical', cleanse: true,
    scaling: { mode: 'medical' },
    scalingTag: '医术↑↑ 内力↑',
    targetSide: 'ally', shape: 'ally_col', shapeLabel: '我方同列回春',
    desc: '依【医术与内力】为我方整列回复气血，并驱散中毒、点穴与破甲。'
  },
  acupoint_strike: {
    id: 'acupoint_strike', name: '寒霜点穴指', tier: 'mid', cost: 3, qiGain: 0,
    powerRange: [110, 126], weaponType: 'fist',
    scaling: { mode: 'weapon', weaponKey: 'fist', altAttr: 'nei' },
    scalingTag: '内力↑ 拳掌↑',
    targetSide: 'enemy', shape: 'snipe_back', shapeLabel: '★无视前排·任意指定',
    applyStatus: { type: 'stun', turns: 1, label: '点穴封招' },
    desc: '专属指定技！无视前排直点任意穴位，【封招 1 回合】可打断 Boss 蓄力！'
  },
  knockback_palm: {
    id: 'knockback_palm', name: '惊鸿震退掌', tier: 'mid', cost: 3, qiGain: 0,
    powerRange: [88, 102], weaponType: 'fist', knockback: 1,
    scaling: { mode: 'weapon', weaponKey: 'fist' },
    scalingTag: '臂力↑ 拳掌↑',
    targetSide: 'enemy', shape: 'front_row', shapeLabel: '同排最前·战术破阵',
    desc: '奇遇秘传破阵技：将同排最前敌人震退 1 格，逼离阵眼可【当场破阵】（对岿然不动无效）。'
  },
  iron_bulwark: {
    id: 'iron_bulwark', name: '铁壁守心诀', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [30, 38], weaponType: 'fist',
    scaling: { mode: 'dual_shield', conMult: 1.6, strMult: 1.1 },
    scalingTag: '★双维：体质↑ 臂力↑',
    targetSide: 'ally', shape: 'ally_single', shapeLabel: '双维铁壁护盾',
    applyBuff: { type: 'shield', turns: 2, label: '护体真气' },
    desc: '刚猛防御奇功！同时吃【体质+臂力】双加成生成厚实护盾，并附 2 回合 30% 减伤！'
  },
  snow_evade: {
    id: 'snow_evade', name: '踏雪燕返', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [82, 96], weaponType: 'sword',
    scaling: { mode: 'evade_stance', baseRate: 0.24, agiGain: 0.014, strPenalty: 0.008 },
    scalingTag: '★互斥：身法↑↑ 臂力↓',
    targetSide: 'ally', shape: 'ally_self', shapeLabel: '自身闪避反击架势',
    desc: '轻灵奇功！开启 2 回合【踏雪身法】，闪避成功自动反击并回 1 气（臂力过重反受拖累）。'
  },
  mechanism_bolt: {
    id: 'mechanism_bolt', name: '千机连弩', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [108, 126], weaponType: 'dart', armorPen: 0.25,
    scaling: { mode: 'mechanism' },
    scalingTag: '机关↑↑ 悟性↑',
    targetSide: 'enemy', shape: 'pierce_row', shapeLabel: '同排最前·机关穿透',
    desc: '墨家机关连弩，依【机关与悟性】贯通整条横行，附带 25% 破甲！'
  },

  // ================= 紫阶·上乘（3耗气，高维联动与门派招牌） =================
  dragon_counter: {
    id: 'dragon_counter', name: '龙胆回马枪', tier: 'epic', cost: 3, qiGain: 0,
    powerRange: [122, 140], weaponType: 'spear',
    scaling: { mode: 'spear_counter', baseRate: 0.28, agiGain: 0.009, spearGain: 0.006 },
    scalingTag: '★双维：身法↑ 枪戟↑',
    targetSide: 'ally', shape: 'ally_self', shapeLabel: '自身枪阵反击+护体',
    applyBuff: { type: 'shield', turns: 2, label: '龙胆护体' },
    desc: '赵云招牌上乘枪意！2 回合内获得 30% 减伤与高额闪避反枪率，闪避后以回马枪重创敌手！'
  },
  mojia_aegis: {
    id: 'mojia_aegis', name: '墨守玄甲阵', tier: 'epic', cost: 3, qiGain: 0,
    powerRange: [34, 44], weaponType: 'mechanism',
    scaling: { mode: 'mech_shield', conMult: 1.2, mechMult: 1.1 },
    scalingTag: '★双维：体质↑ 机关↑',
    targetSide: 'ally', shape: 'ally_col', shapeLabel: '我方整列机关护盾',
    applyBuff: { type: 'shield', turns: 2, label: '玄甲护体' },
    desc: '墨家守御绝艺！依【体质+机关】为我方整列施加玄甲护盾与 2 回合 30% 减伤！'
  },
  split_mountain: {
    id: 'split_mountain', name: '裂山破军斩', tier: 'epic', cost: 3, qiGain: 0,
    powerRange: [134, 154], weaponType: 'blade', armorPen: 0.22,
    scaling: { mode: 'weapon', weaponKey: 'blade' },
    scalingTag: '臂力↑↑ 刀法↑',
    targetSide: 'enemy', shape: 'sweep_col', shapeLabel: '同排最前·重刀破甲纵扫',
    applyStatus: { type: 'break', turns: 2, label: '破甲' },
    desc: '霸道重刀上乘技！纵扫敌方整列并附加 2 回合【破甲】，专撕铁壁重盾！'
  },
  baicao_needle: {
    id: 'baicao_needle', name: '百草青囊针', tier: 'epic', cost: 3, qiGain: 0,
    powerRange: [132, 152], weaponType: 'medical', cleanse: true,
    scaling: { mode: 'medical' },
    scalingTag: '医术↑↑ 悟性↑',
    targetSide: 'ally', shape: 'ally_col', shapeLabel: '我方整列大回春+护体',
    applyBuff: { type: 'shield', turns: 1, label: '青囊护体' },
    desc: '医家上乘秘针！整列高额回血、清除一切剧毒封招，并附 1 回合 30% 护体减伤！'
  },

  // ================= 金阶·绝学（4耗气，宗师级 T字/十字 杀招） =================
  yanzhao_t_sword: {
    id: 'yanzhao_t_sword', name: '燕赵三叠剑', tier: 'high', cost: 4, qiGain: 0,
    powerRange: [164, 188], weaponType: 'sword',
    scaling: { mode: 'weapon', weaponKey: 'sword' },
    scalingTag: '臂力↑ 剑法↑↑',
    targetSide: 'enemy', shape: 't_shape', shapeLabel: '同排最前·T字绝学',
    applyStatus: { type: 'break', turns: 2, label: '破甲' },
    desc: '师门金阶绝学！以同排最前敌人为顶点展开 T 字剑阵（4格），附带 2 回合【破甲】。'
  },
  wangyue_cross: {
    id: 'wangyue_cross', name: '孤鸿裂空斩', tier: 'high', cost: 4, qiGain: 0,
    powerRange: [176, 202], weaponType: 'sword', armorPen: 0.25,
    scaling: { mode: 'weapon', weaponKey: 'sword' },
    scalingTag: '臂力↑ 剑法↑↑',
    targetSide: 'enemy', shape: 'cross', shapeLabel: '同排最前·十字绝学',
    desc: '王越一脉绝世剑招！以同排最前为中心挥出十字剑芒（5格），无视 25% 防御！'
  },
  chunqiu_blade: {
    id: 'chunqiu_blade', name: '春秋青龙斩', tier: 'high', cost: 4, qiGain: 0,
    powerRange: [182, 210], weaponType: 'blade', armorPen: 0.30,
    scaling: { mode: 'weapon', weaponKey: 'blade' },
    scalingTag: '臂力↑↑ 刀法↑↑',
    targetSide: 'enemy', shape: 't_shape', shapeLabel: '同排最前·T字绝学',
    desc: '观关羽演武所悟绝世刀意！T 字刀罡破甲 30%，势不可挡！'
  },

  // ================= 敌方与太平道毒雷招式 =================
  enemy_talisman_slash: {
    id: 'enemy_talisman_slash', name: '黄巾妖符斩', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [95, 112], weaponType: 'sword',
    scaling: { mode: 'weapon', weaponKey: 'sword' },
    scalingTag: '臂力↑ 剑法↑',
    targetSide: 'enemy', shape: 'pierce_row', shapeLabel: '同排最前·横行穿透',
    desc: '太平道暗桩符剑，贯通一整行。'
  },
  poison_talisman: {
    id: 'poison_talisman', name: '五毒蚀骨符', tier: 'mid', cost: 2, qiGain: 0,
    powerRange: [88, 102], weaponType: 'poison',
    scaling: { mode: 'poison' },
    scalingTag: '毒术↑↑ 悟性↑',
    targetSide: 'enemy', shape: 'sweep_col', shapeLabel: '同排最前·毒瘴纵扫',
    applyStatus: { type: 'poison', turns: 2, label: '中毒' },
    desc: '依【毒术与悟性】撒出蚀骨毒雾，附加 2 回合无视外防的【中毒】！'
  },
  boss_thunder_t: {
    id: 'boss_thunder_t', name: '太平五雷咒', tier: 'high', cost: 0, qiGain: 0,
    powerRange: [165, 190], weaponType: 'poison',
    scaling: { mode: 'poison' },
    scalingTag: '毒术↑ 内力↑',
    targetSide: 'enemy', shape: 't_shape', shapeLabel: '同排最前·T字毒雷',
    applyStatus: { type: 'poison', turns: 2, label: '中毒' },
    desc: '太平道渠帅蓄力大招，以同排最前为顶点降下 T 字毒雷！'
  },
  yellow_heaven_wrath: {
    id: 'yellow_heaven_wrath', name: '黄天雷狱阵', tier: 'high', cost: 0, qiGain: 0,
    powerRange: [185, 212], weaponType: 'poison',
    scaling: { mode: 'poison' },
    scalingTag: '毒术↑↑ 内力↑',
    targetSide: 'enemy', shape: 'cross', shapeLabel: '同排最前·十字天雷',
    applyStatus: { type: 'break', turns: 2, label: '破甲' },
    desc: '人公将军张梁镇教雷法，十字天雷轰击并震碎护甲，务必以点穴封招打断！'
  }
};

window.HanMo.NEIGONG = {
  daoyin_basic: {
    id: 'daoyin_basic', name: '汉家导引术',
    desc: '【入门】体质 +4，气血 +10%，每回合回复 5% 气血。',
    stats: { con: 4, hpPct: 0.10, regenPct: 0.05 }
  },
  yanzhao_heart: {
    id: 'yanzhao_heart', name: '燕赵剑心诀',
    desc: '【进阶】身法 +5，剑法 +8，会心 +8%，暴击额外回 1 气。',
    stats: { agi: 5, sword: 8, critRate: 0.08, critQi: 1 }
  },
  taiping_breath: {
    id: 'taiping_breath', name: '太平吐纳残篇',
    desc: '【进阶】内力 +6，悟性 +5，毒术 +8，但体质略降 2。',
    stats: { nei: 6, int: 5, poison: 8, con: -2 }
  },
  iron_shirt: {
    id: 'iron_shirt', name: '军阵铁衣功',
    desc: '【进阶】体质 +6，臂力 +4，前排受击减伤 +15%（极配双维铁壁护盾）。',
    stats: { con: 6, str: 4, frontDmgReduce: 0.15 }
  },
  longdan_heart: {
    id: 'longdan_heart', name: '龙胆枪心诀',
    desc: '【上乘】身法 +6，枪戟 +10，体质 +4，闪避 +6%，每回合回血 4%。',
    stats: { agi: 6, spear: 10, con: 4, dodgeRate: 0.06, regenPct: 0.04 }
  },
  taixue_qi: {
    id: 'taixue_qi', name: '太学浩然诀',
    desc: '【上乘】悟性 +8，内力 +8，阵法 +10，每回合额外回气 +1！',
    stats: { int: 8, nei: 8, formation: 10, qiRegen: 1 }
  }
};

window.HanMo.MERIDIAN_TREE = [
  {
    branch: '督脉（刚猛臂力）', key: 'du',
    nodes: [
      { id: 'du1', name: '命门', cost: 40, bonusText: '臂力 +4 / 剑刀枪 +5', stats: { str: 4, sword: 5, blade: 5, spear: 5 } },
      { id: 'du2', name: '至阳', cost: 80, bonusText: '臂力 +6 / 会心 +5%', stats: { str: 6, critRate: 0.05 } }
    ]
  },
  {
    branch: '任脉（根骨体质）', key: 'ren',
    nodes: [
      { id: 'ren1', name: '气海', cost: 40, bonusText: '体质 +5 / 气血 +20', stats: { con: 5, hp: 20 } },
      { id: 'ren2', name: '膻中', cost: 80, bonusText: '体质 +6 / 内力 +5', stats: { con: 6, nei: 5 } }
    ]
  },
  {
    branch: '跷脉（轻灵身法）', key: 'qiao',
    nodes: [
      { id: 'qiao1', name: '照海', cost: 40, bonusText: '身法 +5 / 闪避 +4%', stats: { agi: 5, dodgeRate: 0.04 } },
      { id: 'qiao2', name: '关元', cost: 80, bonusText: '内力 +5 / 真气上限 +1 / 开局+1气', stats: { nei: 5, maxQi: 1, startQi: 1 } }
    ]
  }
];

window.HanMo.getSkillLivePreviewNote = function (skill, unitStats, skillLevel) {
  if (!skill || !skill.scaling || !unitStats || !unitStats.attrs) return '';
  const a = unitStats.attrs;
  const lv = skillLevel || 1;
  const [lo, hi] = window.HanMo.getScaledPowerRange(skill, lv);
  const mid = Math.round((lo + hi) / 2);

  if (skill.scaling.mode === 'dual_shield') {
    const shield = Math.round(mid + a.con * skill.scaling.conMult + a.str * skill.scaling.strMult);
    return `${lv}重收益：护盾 ≈ ${shield}（体质${a.con}+臂力${a.str}）`;
  }
  if (skill.scaling.mode === 'mech_shield') {
    const mech = (unitStats.arts && unitStats.arts.mechanism) || 0;
    const shield = Math.round(mid + a.con * skill.scaling.conMult + mech * skill.scaling.mechMult);
    return `${lv}重收益：整列护盾 ≈ ${shield}（体质${a.con}+机关${mech}）`;
  }
  if (skill.scaling.mode === 'evade_stance') {
    const raw = skill.scaling.baseRate + a.agi * skill.scaling.agiGain - a.str * skill.scaling.strPenalty + (lv - 1) * 0.03;
    const pct = Math.round(Math.max(0.12, Math.min(0.78, raw)) * 100);
    return `${lv}重收益：闪避反击率 ${pct}%（身法${a.agi}↑ / 臂力${a.str}↓）`;
  }
  if (skill.scaling.mode === 'spear_counter') {
    const sp = (unitStats.weapons && unitStats.weapons.spear) || 0;
    const raw = skill.scaling.baseRate + a.agi * skill.scaling.agiGain + sp * skill.scaling.spearGain + (lv - 1) * 0.03;
    const pct = Math.round(Math.max(0.20, Math.min(0.78, raw)) * 100);
    return `${lv}重收益：回马反枪率 ${pct}%（身法${a.agi}+枪戟${sp}）`;
  }
  if (skill.scaling.mode === 'medical') {
    const med = (unitStats.arts && unitStats.arts.medical) || 0;
    const heal = Math.round(mid * (0.20 + med / 110 + a.nei / 200));
    return `${lv}重医术${med}：预计单人回血 ≈ ${heal}`;
  }
  return `${lv}重 · 威力 ${lo}~${hi}`;
};
