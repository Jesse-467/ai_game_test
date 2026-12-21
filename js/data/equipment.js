window.HanMo = window.HanMo || {};

// 装备行囊库（3 槽：weapon 兵器 / armor 护甲 / accessory 饰品）
window.HanMo.EQUIPMENT = {
  // === 兵器 ===
  iron_sword: {
    id: 'iron_sword', name: '百炼长剑', slot: 'weapon', tier: 'low', price: 45,
    desc: '燕赵铁匠所铸精钢长剑，剑锋沉稳。',
    bonusText: '剑法 +6 / 臂力 +2',
    stats: { sword: 6, str: 2 }
  },
  qingshuang_sword: {
    id: 'qingshuang_sword', name: '青霜古剑', slot: 'weapon', tier: 'epic', price: 140,
    desc: '寒光如霜的名匠宝剑，轻灵锋锐，极合轻剑流派。',
    bonusText: '剑法 +12 / 身法 +4 / 会心 +4%',
    stats: { sword: 12, agi: 4, critRate: 0.04 }
  },
  silver_spear: {
    id: 'silver_spear', name: '亮银龙胆枪', slot: 'weapon', tier: 'epic', price: 150,
    desc: '常山赵氏家传亮银枪，枪影如龙，动静皆宜。',
    bonusText: '枪戟 +12 / 臂力 +3 / 身法 +4',
    stats: { spear: 12, str: 3, agi: 4 }
  },
  mojia_crossbow: {
    id: 'mojia_crossbow', name: '墨家连机弩', slot: 'weapon', tier: 'mid', price: 110,
    desc: '精巧暗簧连弩，兼顾重甲近战与远程穿透。',
    bonusText: '暗器 +10 / 机关 +8 / 悟性 +3',
    stats: { dart: 10, mechanism: 8, int: 3 }
  },
  han_saber: {
    id: 'han_saber', name: '汉军环首刀', slot: 'weapon', tier: 'mid', price: 95,
    desc: '北军制式环首大刀，刀背厚重、斩甲如泥。',
    bonusText: '刀法 +10 / 臂力 +4',
    stats: { blade: 10, str: 4 }
  },

  // === 护甲 ===
  cloth_robe: {
    id: 'cloth_robe', name: '青布游侠衫', slot: 'armor', tier: 'low', price: 40,
    desc: '轻便耐寒的侠客劲装，不碍身法。',
    bonusText: '体质 +3 / 身法 +2',
    stats: { con: 3, agi: 2 }
  },
  xuan_mirror: {
    id: 'xuan_mirror', name: '玄铁护心镜', slot: 'armor', tier: 'mid', price: 105,
    desc: '厚重玄铁护心，极配双维铁壁重装流派。',
    bonusText: '体质 +6 / 臂力 +2 / 气血 +25',
    stats: { con: 6, str: 2, hp: 25 }
  },
  silk_vest: {
    id: 'silk_vest', name: '踏雪轻云衫', slot: 'armor', tier: 'epic', price: 135,
    desc: '轻若无物的织锦内甲，大幅增幅闪避与先手。',
    bonusText: '身法 +6 / 闪避 +6% / 气血 +15',
    stats: { agi: 6, dodgeRate: 0.06, hp: 15 }
  },
  general_armor: {
    id: 'general_armor', name: '北军明光铠', slot: 'armor', tier: 'epic', price: 160,
    desc: '卢植军中精锐校尉战甲，防护极厚。',
    bonusText: '体质 +9 / 气血 +45',
    stats: { con: 9, hp: 45 }
  },

  // === 饰品 ===
  herbal_pouch: {
    id: 'herbal_pouch', name: '百草青囊', slot: 'accessory', tier: 'mid', price: 85,
    desc: '盛满冀州灵草的医家药囊，大幅提升回春与抗毒。',
    bonusText: '医术 +10 / 内力 +3',
    stats: { medical: 10, nei: 3 }
  },
  mojia_ring: {
    id: 'mojia_ring', name: '墨家机括戒', slot: 'accessory', tier: 'epic', price: 125,
    desc: '内藏浑天算尺的巧匠指环，显著放大全队阵法共鸣！',
    bonusText: '机关 +8 / 阵法 +10 / 悟性 +3',
    stats: { mechanism: 8, formation: 10, int: 3 }
  },
  yanzhao_pendant: {
    id: 'yanzhao_pendant', name: '燕赵赤玉穗', slot: 'accessory', tier: 'mid', price: 90,
    desc: '燕赵侠客佩玉，挥剑如虹。',
    bonusText: '剑法 +6 / 臂力 +3 / 真气上限 +1',
    stats: { sword: 6, str: 3, maxQi: 1 }
  },
  jade_detox: {
    id: 'jade_detox', name: '辟毒暖玉佩', slot: 'accessory', tier: 'mid', price: 80,
    desc: '温润暖玉，佩戴者百毒难侵、真气绵长。',
    bonusText: '医术 +6 / 体质 +4 / 开局真气 +1',
    stats: { medical: 6, con: 4, startQi: 1 }
  }
};

// 商店与军需补给目录（让银钱真正流动起来！）
window.HanMo.SHOPS = {
  inn_shop: {
    title: '醉雪客栈 · 行脚货郎补给',
    items: [
      { type: 'consumable', id: 'exp_wine', name: '燕赵烧刀子（悟剑佳酿）', price: 55, desc: '饮后心神通明，立刻获得【修为 +45】！', expGain: 45 },
      { type: 'equip', id: 'iron_sword' },
      { type: 'equip', id: 'cloth_robe' },
      { type: 'equip', id: 'jade_detox' },
      { type: 'equip', id: 'yanzhao_pendant' }
    ]
  },
  camp_shop: {
    title: '广宗北军大营 · 军需与名匠铺',
    items: [
      { type: 'consumable', id: 'military_scroll', name: '北军兵法注疏（研读）', price: 75, desc: '研读卢植军阵心得，立刻获得【修为 +65】且主角【阵法 +3】！', expGain: 65, artBonus: { formation: 3 } },
      { type: 'equip', id: 'qingshuang_sword' },
      { type: 'equip', id: 'han_saber' },
      { type: 'equip', id: 'xuan_mirror' },
      { type: 'equip', id: 'silk_vest' },
      { type: 'equip', id: 'general_armor' }
    ]
  }
};
