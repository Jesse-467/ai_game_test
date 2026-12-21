window.HanMo = window.HanMo || {};

// 九宫格阵法库 + 「阵法造诣」共鸣放大机制
// 队内存活角色中最高「阵法」造诣每 20 点，额外放大已激活阵法效果 +10%
window.HanMo.FORMATIONS = [
  {
    id: 'fengshi',
    name: '锋矢阵',
    unlockedByDefault: true,
    slots: [{ row: 1, col: 0 }, { row: 0, col: 1 }, { row: 2, col: 1 }],
    desc: '【三人阵】全队外功伤害 +18%，破甲 +15%',
    bonuses: { atkPct: 0.18, armorPen: 0.15 }
  },
  {
    id: 'sancai',
    name: '三才守阵',
    unlockedByDefault: false,
    slots: [{ row: 1, col: 0 }, { row: 1, col: 1 }, { row: 1, col: 2 }],
    desc: '【三人阵】全队受击减伤 18%，每回合回复 6% 气血',
    bonuses: { dmgReduce: 0.18, regenPct: 0.06 }
  },
  {
    id: 'heyi',
    name: '鹤翼阵',
    unlockedByDefault: false,
    slots: [{ row: 0, col: 0 }, { row: 2, col: 0 }, { row: 1, col: 1 }],
    desc: '【三人阵】全队轻功 +12，会心 +12%，开局真气 +1',
    bonuses: { speedFlat: 12, critRate: 0.12, startQi: 1 }
  },
  {
    id: 'bagua',
    name: '奇门八卦阵',
    unlockedByDefault: false,
    slots: [{ row: 0, col: 0 }, { row: 1, col: 1 }, { row: 2, col: 2 }],
    desc: '【三人阵】全队每回合回气 +1，外功伤害 +10%',
    bonuses: { qiRegen: 1, atkPct: 0.10 }
  },
  {
    id: 'liangyi',
    name: '两仪剑阵',
    unlockedByDefault: true,
    slots: [{ row: 1, col: 0 }, { row: 0, col: 1 }],
    desc: '【两人入门阵】全队外功伤害 +12%，受击减伤 10%',
    bonuses: { atkPct: 0.12, dmgReduce: 0.10 }
  }
];

window.HanMo.detectActiveFormation = function (units, unlockedIds) {
  const alive = units.filter(u => u.hp > 0);
  const aliveCoords = new Set(alive.map(u => `${u.row},${u.col}`));
  const pool = window.HanMo.FORMATIONS.filter(
    f => !unlockedIds || unlockedIds.includes(f.id)
  );
  for (const f of pool) {
    if (f.slots.every(s => aliveCoords.has(`${s.row},${s.col}`))) {
      // 计算队内最高「阵法」奇艺造诣带来的共鸣倍率
      const maxFormArt = alive.reduce((m, u) => Math.max(m, (u.arts && u.arts.formation) || 0), 0);
      const scale = 1 + (maxFormArt / 20) * 0.10;
      const scaledBonuses = {};
      for (const [k, v] of Object.entries(f.bonuses)) {
        scaledBonuses[k] = (k === 'startQi' || k === 'qiRegen') ? v : Number((v * scale).toFixed(3));
      }
      return {
        ...f,
        resonanceArt: maxFormArt,
        resonancePct: Math.round(scale * 100),
        bonuses: scaledBonuses
      };
    }
  }
  return null;
};
