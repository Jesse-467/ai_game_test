window.HanMo = window.HanMo || {};

// v2.2 九宫格多维武侠战斗引擎
// 新增：修炼重数加成、龙胆回马枪(身法+枪戟反击)、墨守玄甲阵(体质+机关群盾)、岿然不动(免击退)、一键排阵、战前招式范围预览、倍速 1x/2x、快捷键 1~4、喊招气泡、实战造诣成长
window.HanMo.BattleEngine = (function () {
  let state = null;
  let onBattleEnd = null;
  let spriteCache = {};
  let vfxAnimId = null;
  let speedMult = 1; // 1 or 2

  function delay(ms) {
    return Math.round(ms / speedMult);
  }

  function getSprite(key, palette, isBoss, style) {
    const cacheKey = key + (isBoss ? '_boss' : '') + '_' + (style || 'swordsman');
    if (!spriteCache[cacheKey]) {
      spriteCache[cacheKey] = window.HanMo.PixelRenderer.createMiniSpriteDataURL(palette, isBoss, style);
    }
    return spriteCache[cacheKey];
  }

  function log(msg, color) {
    const el = document.getElementById('battle-log');
    const div = document.createElement('div');
    if (color) div.style.color = color;
    div.innerHTML = msg;
    el.prepend(div);
  }

  function clearLog() {
    document.getElementById('battle-log').innerHTML = '';
  }

  function getCellElement(side, row, col) {
    const gridId = side === 'player' ? 'player-grid' : 'enemy-grid';
    return document.querySelector(`#${gridId} .grid-cell[data-row="${row}"][data-col="${col}"]`);
  }

  function getCellCenterInArena(side, row, col) {
    const arena = document.getElementById('battle-arena');
    const cell = getCellElement(side, row, col);
    if (!arena || !cell) return { x: 480, y: 200 };
    const aRect = arena.getBoundingClientRect();
    const cRect = cell.getBoundingClientRect();
    return {
      x: cRect.left - aRect.left + cRect.width / 2,
      y: cRect.top - aRect.top + cRect.height / 2,
      w: cRect.width,
      h: cRect.height
    };
  }

  function showCastBanner(text, isBreak) {
    const banner = document.getElementById('battle-cast-banner');
    if (!banner) return;
    banner.textContent = text;
    banner.classList.remove('hidden', 'break-banner');
    if (isBreak) banner.classList.add('break-banner');
    banner.style.animation = 'none';
    void banner.offsetWidth;
    banner.style.animation = '';
    clearTimeout(banner._timer);
    banner._timer = setTimeout(() => banner.classList.add('hidden'), delay(860));
  }

  function showShoutBubble(side, row, col, text) {
    if (!text) return;
    const cell = getCellElement(side, row, col);
    if (!cell) return;
    const old = cell.querySelector('.shout-bubble');
    if (old) old.remove();
    const div = document.createElement('div');
    div.className = 'shout-bubble';
    div.textContent = `“${text}”`;
    cell.appendChild(div);
    setTimeout(() => div.remove(), delay(1300));
  }

  function getSkillLevel(caster, skillId) {
    if (caster.side !== 'player') return 1;
    return (state && state.skillLevels && state.skillLevels[skillId]) || 1;
  }

  function rollPower(caster, skill) {
    const lv = getSkillLevel(caster, skill.id);
    const [lo, hi] = window.HanMo.getScaledPowerRange(skill, lv);
    return lo + Math.floor(Math.random() * (hi - lo + 1));
  }

  function computeOffenseBase(caster, skill, basePower) {
    const mode = (skill.scaling && skill.scaling.mode) || 'weapon';
    const a = caster.attrs;
    const w = caster.weapons;
    const art = caster.arts;

    if (mode === 'mechanism') {
      return basePower * (0.28 + (art.mechanism || 0) / 80 + (a.int || 0) / 130);
    }
    if (mode === 'poison') {
      return basePower * (0.26 + (art.poison || 0) / 80 + (a.int || 0) / 130);
    }
    const attrVal = a[(skill.scaling && skill.scaling.altAttr) || 'str'] || 15;
    const wepVal = w[(skill.scaling && skill.scaling.weaponKey) || 'sword'] || 10;
    return basePower * (0.28 + attrVal / 95 + wepVal / 140);
  }

  // ================= Canvas 2D 招式动画特效 =================
  function playSkillVFX(caster, skill, targetSide, affectedCells) {
    const arena = document.getElementById('battle-arena');
    const canvas = document.getElementById('battle-vfx-canvas');
    if (!arena || !canvas) return;

    const aRect = arena.getBoundingClientRect();
    canvas.width = Math.max(1, Math.round(aRect.width));
    canvas.height = Math.max(1, Math.round(aRect.height));
    const ctx = canvas.getContext('2d');

    const startPt = getCellCenterInArena(caster.side, caster.row, caster.col);
    const targetPts = affectedCells.map(c => getCellCenterInArena(targetSide, c.row, c.col));
    if (targetPts.length === 0) return;

    const casterCell = getCellElement(caster.side, caster.row, caster.col);
    if (casterCell) {
      const cls = caster.side === 'player' ? 'lunge-right' : 'lunge-left';
      casterCell.classList.remove('lunge-right', 'lunge-left');
      void casterCell.offsetWidth;
      casterCell.classList.add(cls);
    }

    const lv = getSkillLevel(caster, skill.id);
    const lvTag = caster.side === 'player' && lv > 1 ? `·${lv}重` : '';
    showCastBanner(`${caster.name} · 「${skill.name}${lvTag}」！`, false);

    // 施展紫/金阶招式时触发专属喊招台词气泡
    if ((skill.tier === 'epic' || skill.tier === 'high') && caster.shouts && caster.shouts.length > 0) {
      const line = caster.shouts[Math.floor(Math.random() * caster.shouts.length)];
      showShoutBubble(caster.side, caster.row, caster.col, line);
    }

    const sparks = [];
    const mode = skill.scaling && skill.scaling.mode;
    const sparkColor = (mode === 'evade_stance' || mode === 'spear_counter')
      ? '#9ef0ff'
      : (mode === 'dual_shield' || mode === 'mech_shield')
        ? '#ffd866'
        : skill.targetSide === 'ally'
          ? '#6df5b2'
          : mode === 'poison'
            ? '#c67dff'
            : skill.id === 'acupoint_strike'
              ? '#7ce3ff'
              : skill.tier === 'high'
                ? '#ffd666'
                : skill.tier === 'epic'
                  ? '#df9eff'
                  : '#ff9666';

    for (const pt of targetPts) {
      for (let i = 0; i < 12; i++) {
        const ang = Math.random() * Math.PI * 2;
        const spd = 45 + Math.random() * 120;
        sparks.push({
          x: pt.x, y: pt.y,
          vx: Math.cos(ang) * spd,
          vy: Math.sin(ang) * spd - (skill.targetSide === 'ally' ? 50 : 15),
          size: 2.5 + Math.random() * 3.5,
          color: i % 3 === 0 ? '#ffffff' : sparkColor
        });
      }
    }

    if (vfxAnimId) cancelAnimationFrame(vfxAnimId);
    const duration = delay(540);
    const t0 = performance.now();

    function frame(now) {
      const p = Math.min(1, (now - t0) / duration);
      ctx.clearRect(0, 0, canvas.width, canvas.height);

      const alpha = p < 0.7 ? 1 : (1 - (p - 0.7) / 0.3);
      ctx.save();
      ctx.globalAlpha = Math.max(0, alpha);

      if (skill.targetSide === 'ally') {
        for (const pt of targetPts) {
          const r = 14 + p * 36;
          const isShield = mode === 'dual_shield' || mode === 'mech_shield';
          const isEvade = mode === 'evade_stance' || mode === 'spear_counter';
          const glow = isShield ? 'rgba(255, 210, 90, 0.42)' : isEvade ? 'rgba(130, 235, 255, 0.42)' : 'rgba(110, 245, 180, 0.45)';
          const grd = ctx.createLinearGradient(pt.x, pt.y - 55, pt.x, pt.y + 35);
          grd.addColorStop(0, 'rgba(0,0,0,0)');
          grd.addColorStop(0.5, glow);
          grd.addColorStop(1, 'rgba(0,0,0,0)');
          ctx.fillStyle = grd;
          ctx.fillRect(pt.x - 26, pt.y - 55, 52, 90);

          ctx.strokeStyle = isShield ? '#ffd666' : isEvade ? '#8cefff' : '#6df5b2';
          ctx.lineWidth = 3;
          ctx.beginPath();
          ctx.arc(pt.x, pt.y, r, 0, Math.PI * 2);
          ctx.stroke();
        }
      } else if (skill.shape === 'pierce_row') {
        const endPt = targetPts[targetPts.length - 1];
        const curX = startPt.x + (endPt.x - startPt.x) * Math.min(1, p * 1.8);
        const curY = startPt.y + (endPt.y - startPt.y) * Math.min(1, p * 1.8);
        ctx.strokeStyle = mode === 'mechanism' ? '#ffbf66' : '#7cdbff';
        ctx.lineWidth = 10 * (1 - p * 0.5);
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(startPt.x, startPt.y);
        ctx.lineTo(curX, curY);
        ctx.stroke();
        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = 4;
        ctx.stroke();
      } else if (skill.shape === 'sweep_col') {
        const topPt = targetPts[0];
        const botPt = targetPts[targetPts.length - 1];
        const sweepY = topPt.y - 35 + (botPt.y - topPt.y + 70) * Math.min(1, p * 1.5);
        ctx.strokeStyle = mode === 'poison' ? '#c67dff' : skill.tier === 'epic' ? '#e39eff' : '#ffcf70';
        ctx.lineWidth = 8;
        ctx.beginPath();
        ctx.arc(topPt.x - 16, sweepY, 44, -0.7, 0.7);
        ctx.stroke();
        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = 3;
        ctx.stroke();
      } else if (skill.id === 'acupoint_strike') {
        const pt = targetPts[0];
        const tProj = Math.min(1, p * 2.2);
        const px = startPt.x + (pt.x - startPt.x) * tProj;
        const py = startPt.y + (pt.y - startPt.y) * tProj;
        ctx.strokeStyle = '#7ce3ff';
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.moveTo(startPt.x + (pt.x - startPt.x) * Math.max(0, tProj - 0.35), startPt.y + (pt.y - startPt.y) * Math.max(0, tProj - 0.35));
        ctx.lineTo(px, py);
        ctx.stroke();
        if (p > 0.35) {
          ctx.strokeStyle = '#a8f0ff';
          ctx.lineWidth = 3;
          ctx.beginPath();
          ctx.arc(pt.x, pt.y, 10 + (p - 0.35) * 48, 0, Math.PI * 2);
          ctx.stroke();
        }
      } else if (skill.knockback) {
        const pt = targetPts[0];
        for (let ring = 0; ring < 2; ring++) {
          ctx.strokeStyle = ring === 0 ? '#ffd866' : '#ff8c42';
          ctx.lineWidth = 5 - ring * 2;
          ctx.beginPath();
          ctx.arc(pt.x, pt.y, 12 + p * 46 + ring * 12, -Math.PI * 0.45, Math.PI * 0.45);
          ctx.stroke();
        }
      } else if (skill.id === 'boss_thunder_t' || skill.id === 'yellow_heaven_wrath') {
        for (const pt of targetPts) {
          ctx.strokeStyle = '#d69cff';
          ctx.lineWidth = 7;
          ctx.beginPath();
          ctx.moveTo(pt.x, 0);
          ctx.lineTo(pt.x - 10, pt.y * 0.4);
          ctx.lineTo(pt.x + 12, pt.y * 0.72);
          ctx.lineTo(pt.x, pt.y);
          ctx.stroke();
          ctx.strokeStyle = '#ffffff';
          ctx.lineWidth = 2.5;
          ctx.stroke();
        }
      } else if (skill.shape === 't_shape' || skill.shape === 'cross') {
        for (const pt of targetPts) {
          const len = 32 * Math.min(1, p * 2.2);
          ctx.strokeStyle = skill.shape === 'cross' ? '#ff6959' : '#ffd259';
          ctx.lineWidth = 6;
          ctx.beginPath();
          ctx.moveTo(pt.x - len, pt.y - len); ctx.lineTo(pt.x + len, pt.y + len);
          ctx.moveTo(pt.x + len, pt.y - len); ctx.lineTo(pt.x - len, pt.y + len);
          ctx.stroke();
          ctx.strokeStyle = '#ffffff';
          ctx.lineWidth = 2;
          ctx.stroke();
        }
      } else {
        const pt = targetPts[0];
        const len = 34 * Math.min(1, p * 2.4);
        ctx.strokeStyle = '#ffe599';
        ctx.lineWidth = 6;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(pt.x - len, pt.y - len * 0.8);
        ctx.quadraticCurveTo(pt.x + 8, pt.y - 6, pt.x + len, pt.y + len * 0.8);
        ctx.stroke();
        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = 2.5;
        ctx.stroke();
      }

      for (const sp of sparks) {
        ctx.fillStyle = sp.color;
        ctx.fillRect(sp.x + sp.vx * p * 0.45 - sp.size / 2, sp.y + sp.vy * p * 0.45 - sp.size / 2, sp.size, sp.size);
      }

      ctx.restore();
      if (p < 1) vfxAnimId = requestAnimationFrame(frame);
      else { ctx.clearRect(0, 0, canvas.width, canvas.height); vfxAnimId = null; }
    }

    vfxAnimId = requestAnimationFrame(frame);
  }

  function buildBattleUnit(charState, side) {
    const computed = window.HanMo.computeUnitStats(charState);
    const ng = window.HanMo.NEIGONG[charState.neigong];
    return {
      id: charState.id, name: charState.name, role: charState.role, side, isBoss: false,
      spriteStyle: charState.spriteStyle || 'swordsman',
      shouts: charState.shouts || [],
      immuneKnockback: false,
      neigongName: ng ? ng.name : '无',
      palette: charState.palette, row: charState.defaultPos.row, col: charState.defaultPos.col,
      attrs: computed.attrs, weapons: computed.weapons, arts: computed.arts,
      maxHp: computed.hp, hp: computed.hp, def: computed.def, spd: computed.spd,
      maxQi: computed.maxQi, qi: computed.startQi,
      critRate: computed.critRate, dodgeRate: computed.dodgeRate,
      qiRegen: computed.qiRegen, regenPct: computed.regenPct,
      frontDmgReduce: computed.frontDmgReduce, critQi: computed.critQi,
      skills: [...charState.equippedSkills],
      statuses: {}, shieldHp: 0, evadeStanceRate: 0, evadeCounterType: 'sword', poisonDmg: 0,
      charging: false, actedCount: 0, usedCategories: {}
    };
  }

  function buildEnemyUnit(tpl) {
    const skillList = [...tpl.skills];
    if (tpl.chargeSkill && !skillList.includes(tpl.chargeSkill)) skillList.push(tpl.chargeSkill);
    const attrs = { ...tpl.attrs };
    const def = Math.round(attrs.con * 0.85 + attrs.nei * 0.25);
    const spd = 10 + attrs.agi;
    return {
      id: tpl.id, name: tpl.name, role: tpl.role, side: 'enemy', isBoss: !!tpl.isBoss,
      spriteStyle: tpl.spriteStyle || 'swordsman',
      shouts: tpl.shouts || [],
      immuneKnockback: !!tpl.immuneKnockback,
      neigongName: tpl.isBoss ? '太平秘法' : '军阵武艺',
      palette: tpl.palette, row: tpl.row, col: tpl.col,
      attrs, weapons: { ...tpl.weapons }, arts: { ...tpl.arts },
      maxHp: tpl.hp, hp: tpl.hp, def, spd,
      maxQi: tpl.maxQi || 5, qi: tpl.startQi || 1,
      critRate: 0.05 + attrs.agi * 0.002, dodgeRate: 0.02 + attrs.agi * 0.002,
      qiRegen: 0, regenPct: 0, frontDmgReduce: 0, critQi: 0,
      skills: [...tpl.skills], displaySkills: skillList,
      chargeEvery: tpl.chargeEvery || 0, chargeSkill: tpl.chargeSkill || null,
      statuses: {}, shieldHp: 0, evadeStanceRate: 0, evadeCounterType: 'sword', poisonDmg: 0,
      charging: false, actedCount: 0
    };
  }

  function refreshFormations(announceBreak) {
    const prevP = state.playerFormation;
    const prevE = state.enemyFormation;

    state.playerFormation = window.HanMo.detectActiveFormation(state.playerUnits, state.unlockedFormations);
    state.enemyFormation = window.HanMo.detectActiveFormation(state.enemyUnits, null);

    if (state.playerFormation) state.playerFormationEverActive = true;
    if (state.enemyFormation) state.enemyFormationEverActive = true;

    if (announceBreak && prevE && !state.enemyFormation) {
      window.HanMo.Audio.arrayBreak();
      showCastBanner(`⚡ 破阵！敌方【${prevE.name}】瓦解！`, true);
      log(`⚡ <strong style="color:#ffd466">敌方【${prevE.name}】阵眼失守，阵法已破！</strong>`, '#ffd466');
      window.HanMo.showToast(`破阵成功！敌方【${prevE.name}】已瓦解`);
    }
    if (announceBreak && prevP && !state.playerFormation) {
      window.HanMo.Audio.arrayBreak();
      log(`⚠ <strong style="color:#ff8f85">我方【${prevP.name}】阵法已破！</strong>`, '#ff8f85');
    }

    const pBadge = document.getElementById('player-formation-badge');
    const pDesc = document.getElementById('player-formation-desc');
    if (state.playerFormation) {
      pBadge.textContent = `${state.playerFormation.name} · 共鸣${state.playerFormation.resonancePct}%`;
      pBadge.classList.remove('broken');
      pDesc.textContent = `${state.playerFormation.desc}（阵法${state.playerFormation.resonanceArt}）`;
    } else if (state.phase === 'combat' && state.playerFormationEverActive) {
      pBadge.textContent = '阵法已破';
      pBadge.classList.add('broken');
      pDesc.textContent = '阵眼失守，阵法加成已失效';
    } else {
      pBadge.textContent = '散阵';
      pBadge.classList.remove('broken');
      const preview = state.phase === 'prep'
        ? window.HanMo.FORMATIONS.find(f => f.id === state.previewFormationId)
        : null;
      if (preview) {
        const aliveCoords = new Set(state.playerUnits.filter(u => u.hp > 0).map(u => `${u.row},${u.col}`));
        const filled = preview.slots.filter(s => aliveCoords.has(`${s.row},${s.col}`)).length;
        pDesc.textContent = `预览【${preview.name}】：需站满 ${preview.slots.length} 个阵眼（当前 ${filled}/${preview.slots.length}）`;
      } else {
        pDesc.textContent = '未满足阵眼站位，自由发挥';
      }
    }

    const eBadge = document.getElementById('enemy-formation-badge');
    const eDesc = document.getElementById('enemy-formation-desc');
    if (state.enemyFormation) {
      eBadge.textContent = `${state.enemyFormation.name} · 共鸣${state.enemyFormation.resonancePct}%`;
      eBadge.classList.remove('broken');
      eDesc.textContent = state.enemyFormation.desc;
    } else if (state.phase === 'combat' && state.enemyFormationEverActive) {
      eBadge.textContent = '阵法已破！';
      eBadge.classList.add('broken');
      eDesc.textContent = '敌方阵眼已失守，加成彻底失效';
    } else {
      eBadge.textContent = '散阵';
      eBadge.classList.remove('broken');
      eDesc.textContent = '无阵法加成';
    }
  }

  function getEffectiveSpeed(u) {
    const form = u.side === 'player' ? state.playerFormation : state.enemyFormation;
    return Math.round(u.spd + (form && form.bonuses.speedFlat ? form.bonuses.speedFlat : 0));
  }

  function getValidTargetCells(caster, skill) {
    if (skill.shape === 'ally_self') return [{ row: caster.row, col: caster.col }];

    const targets = skill.targetSide === 'ally'
      ? (caster.side === 'player' ? state.playerUnits : state.enemyUnits)
      : (caster.side === 'player' ? state.enemyUnits : state.playerUnits);
    const alive = targets.filter(u => u.hp > 0);
    if (alive.length === 0) return [];

    if (skill.targetSide === 'ally' || skill.shape === 'snipe_back') {
      return alive.map(u => ({ row: u.row, col: u.col }));
    }

    const rowOrderMap = { 0: [0, 1, 2], 1: [1, 0, 2], 2: [2, 1, 0] };
    const rowOrder = rowOrderMap[caster.row] || [0, 1, 2];
    for (const r of rowOrder) {
      const inRow = alive.filter(u => u.row === r).sort((a, b) => a.col - b.col);
      if (inRow.length > 0) return [{ row: inRow[0].row, col: inRow[0].col }];
    }
    return [];
  }

  function getAffectedCells(skill, tr, tc) {
    const cells = [];
    const add = (r, c) => {
      if (r >= 0 && r <= 2 && c >= 0 && c <= 2) {
        if (!cells.some(x => x.row === r && x.col === c)) cells.push({ row: r, col: c });
      }
    };
    if (skill.shape === 'front_row' || skill.shape === 'snipe_back' || skill.shape === 'ally_single' || skill.shape === 'ally_self') {
      add(tr, tc);
    } else if (skill.shape === 'pierce_row') {
      add(tr, 0); add(tr, 1); add(tr, 2);
    } else if (skill.shape === 'sweep_col' || skill.shape === 'ally_col') {
      add(0, tc); add(1, tc); add(2, tc);
    } else if (skill.shape === 't_shape') {
      add(tr, tc); add(tr - 1, tc); add(tr + 1, tc); add(tr, tc + 1);
    } else if (skill.shape === 'cross') {
      add(tr, tc); add(tr - 1, tc); add(tr + 1, tc); add(tr, tc - 1); add(tr, tc + 1);
    }
    return cells;
  }

  function showFloatingText(side, row, col, text, color, flashHit) {
    const cell = getCellElement(side, row, col);
    if (!cell) return;
    cell.classList.remove('shake', 'hit-flash');
    void cell.offsetWidth;
    cell.classList.add('shake');
    if (flashHit) cell.classList.add('hit-flash');

    const span = document.createElement('div');
    span.className = 'float-dmg';
    span.style.color = color || '#ff7369';
    span.textContent = text;
    cell.appendChild(span);
    setTimeout(() => span.remove(), delay(850));
  }

  function moveOrSwapPlayerUnit(unitId, destRow, destCol) {
    const moving = state.playerUnits.find(u => u.id === unitId);
    if (!moving) return;
    if (moving.row === destRow && moving.col === destCol) return;

    const occupant = state.playerUnits.find(u => u.row === destRow && u.col === destCol);
    const oldR = moving.row;
    const oldC = moving.col;
    moving.row = destRow;
    moving.col = destCol;
    if (occupant) { occupant.row = oldR; occupant.col = oldC; }

    const savedChar = window.HanMo.getPartyMember(moving.id);
    if (savedChar) savedChar.defaultPos = { row: moving.row, col: moving.col };
    if (occupant) {
      const savedOther = window.HanMo.getPartyMember(occupant.id);
      if (savedOther) savedOther.defaultPos = { row: occupant.row, col: occupant.col };
    }

    const prevForm = state.playerFormation;
    state.selectedPrepUnitId = null;
    state.inspectedUnitId = moving.id;
    refreshFormations(false);
    if (state.playerFormation && (!prevForm || prevForm.id !== state.playerFormation.id)) {
      window.HanMo.Audio.arrayActivate();
      window.HanMo.showToast(`阵法激活：【${state.playerFormation.name}】（共鸣 ${state.playerFormation.resonancePct}%）`);
    } else {
      window.HanMo.Audio.click();
    }
    renderAll();
  }

  // 一键将我方队员智能排入当前预览阵法的金色阵眼（高体质/防御优先站前排阵眼！）
  function autoAlignToPreviewFormation() {
    if (!state || state.phase !== 'prep') return;
    const f = window.HanMo.FORMATIONS.find(x => x.id === state.previewFormationId)
      || window.HanMo.FORMATIONS.find(x => state.unlockedFormations.includes(x.id));
    if (!f) return;
    if (state.playerUnits.length < f.slots.length) {
      window.HanMo.showToast(`【${f.name}】需要 ${f.slots.length} 名队员，当前仅 ${state.playerUnits.length} 人，请切换两仪剑阵或招募队友！`);
      return;
    }

    // 阵眼按前排优先排序，队员按体质从高到低排入阵眼
    const sortedSlots = [...f.slots].sort((a, b) => a.col - b.col || a.row - b.row);
    const sortedUnits = [...state.playerUnits].sort((a, b) => b.attrs.con - a.attrs.con);
    const used = new Set();

    sortedSlots.forEach((slot, i) => {
      const u = sortedUnits[i];
      u.row = slot.row;
      u.col = slot.col;
      used.add(`${slot.row},${slot.col}`);
    });

    // 其余队员排入剩余空位（优先中后排）
    for (let i = sortedSlots.length; i < sortedUnits.length; i++) {
      const u = sortedUnits[i];
      outer: for (let c = 1; c <= 2; c++) {
        for (let r = 0; r < 3; r++) {
          if (!used.has(`${r},${c}`)) {
            u.row = r; u.col = c; used.add(`${r},${c}`); break outer;
          }
        }
      }
      if (!used.has(`${u.row},${u.col}`)) {
        outer2: for (let c = 0; c < 3; c++) {
          for (let r = 0; r < 3; r++) {
            if (!used.has(`${r},${c}`)) {
              u.row = r; u.col = c; used.add(`${r},${c}`); break outer2;
            }
          }
        }
      }
    }

    // 同步保存默认站位
    for (const u of state.playerUnits) {
      const saved = window.HanMo.getPartyMember(u.id);
      if (saved) saved.defaultPos = { row: u.row, col: u.col };
    }

    refreshFormations(false);
    window.HanMo.Audio.arrayActivate();
    window.HanMo.showToast(`一键入阵完毕！【${f.name}】已激活！`);
    renderAll();
  }

  function updateGuideBar() {
    const bar = document.getElementById('battle-guide-bar');
    if (!bar) return;
    bar.classList.remove('cast-enemy', 'cast-ally');

    if (state.phase === 'prep') {
      bar.innerHTML = '<strong>战前布阵</strong>：<strong>拖动</strong>我方角色或点<strong>【一键入阵】</strong>激活阵法；悬停双方角色与下方武学卡，可实时预览五维收益与覆盖范围。';
      return;
    }

    const u = state.activeUnit;
    if (!u) return;
    if (u.side === 'enemy') {
      bar.innerHTML = `敌方 <strong>【${u.name}】</strong> 正在施展招式，请留意应对！`;
      return;
    }

    const sk = state.selectedSkillId ? window.HanMo.SKILLS[state.selectedSkillId] : null;
    if (!sk) return;

    if (sk.shape === 'ally_self') {
      bar.classList.add('cast-ally');
      bar.innerHTML = `轮到 <strong>【${u.name}】</strong> ➔ 已选「<strong>${sk.name}</strong>」[快捷键1~4] ➔ <strong>请点击左侧绿框高亮的自己开启架势！</strong>`;
    } else if (sk.targetSide === 'ally') {
      bar.classList.add('cast-ally');
      bar.innerHTML = `轮到 <strong>【${u.name}】</strong> ➔ 已选「<strong>${sk.name}</strong>」[快捷键1~4] ➔ <strong>请点击左侧绿框高亮的我方队友施放！</strong>`;
    } else {
      bar.classList.add('cast-enemy');
      bar.innerHTML = `轮到 <strong>【${u.name}】</strong> ➔ 已选「<strong>${sk.name}</strong>（${sk.shapeLabel}）」[快捷键1~4] ➔ <strong>请点击右侧红框高亮的敌人出招！</strong>`;
    }
  }

  function renderFormationPicker() {
    const box = document.getElementById('formation-picker');
    box.innerHTML = '';
    const unlocked = window.HanMo.FORMATIONS.filter(f => state.unlockedFormations.includes(f.id));
    for (const f of unlocked) {
      const btn = document.createElement('button');
      btn.className = 'form-btn' + (state.previewFormationId === f.id ? ' active' : '');
      btn.textContent = f.name;
      btn.title = f.desc;
      btn.onclick = () => {
        window.HanMo.Audio.click();
        state.previewFormationId = state.previewFormationId === f.id ? null : f.id;
        refreshFormations(false);
        renderFormationPicker();
        renderAll();
      };
      box.appendChild(btn);
    }
  }

  function renderTurnOrder() {
    const bar = document.getElementById('turn-order-bar');
    bar.innerHTML = '';
    if (state.phase === 'prep') {
      bar.innerHTML = '<span style="font-size:11px;color:#b3a48c">战前布阵 · 身法高者优先出手</span>';
      return;
    }
    const allAlive = [...state.playerUnits, ...state.enemyUnits]
      .filter(u => u.hp > 0)
      .sort((a, b) => getEffectiveSpeed(b) - getEffectiveSpeed(a));

    for (const u of allAlive) {
      const chip = document.createElement('span');
      chip.className = `turn-chip ${u.side}` + (state.activeUnit && state.activeUnit.id === u.id ? ' current' : '');
      chip.textContent = `${u.name}(${getEffectiveSpeed(u)})`;
      bar.appendChild(chip);
    }
  }

  function updateHoverPreview(side) {
    const grid = document.getElementById(side === 'player' ? 'player-grid' : 'enemy-grid');
    if (!grid || !state) return;

    const activeSkill = state.selectedSkillId ? window.HanMo.SKILLS[state.selectedSkillId] : null;
    const isTargetSide = activeSkill && (
      (activeSkill.targetSide === 'enemy' && side === 'enemy') ||
      (activeSkill.targetSide === 'ally' && side === 'player')
    );

    const hoverAffected = (state.hoverCell && state.hoverCell.side === side && isTargetSide)
      ? getAffectedCells(activeSkill, state.hoverCell.row, state.hoverCell.col)
      : [];

    grid.querySelectorAll('.grid-cell').forEach(cell => {
      const r = Number(cell.dataset.row);
      const c = Number(cell.dataset.col);
      cell.classList.remove('target-preview', 'heal-preview');
      const oldTag = cell.querySelector('.target-action-tag');
      if (oldTag) oldTag.remove();

      if (hoverAffected.some(h => h.row === r && h.col === c)) {
        cell.classList.add(activeSkill.targetSide === 'ally' ? 'heal-preview' : 'target-preview');
      }

      if (state.hoverCell && state.hoverCell.side === side &&
          state.hoverCell.row === r && state.hoverCell.col === c && isTargetSide) {
        const tag = document.createElement('div');
        tag.className = 'target-action-tag' + (activeSkill.targetSide === 'ally' ? ' ally' : '');
        tag.textContent = activeSkill.targetSide === 'ally' ? '点击施放' : '点击出招';
        cell.appendChild(tag);
      }
    });
  }

  // 战前悬停下方招式卡时，直接在九宫格上预览该招式覆盖格！
  function previewPrepSkillRange(caster, skill) {
    document.querySelectorAll('.grid-cell').forEach(c => c.classList.remove('target-preview', 'heal-preview'));
    if (!caster || !skill) return;
    const targetSide = skill.targetSide === 'ally' ? caster.side : (caster.side === 'player' ? 'enemy' : 'player');
    const valid = getValidTargetCells(caster, skill);
    if (valid.length === 0) return;
    const affected = getAffectedCells(skill, valid[0].row, valid[0].col);
    const gridId = targetSide === 'player' ? 'player-grid' : 'enemy-grid';
    const cls = skill.targetSide === 'ally' ? 'heal-preview' : 'target-preview';
    for (const cell of affected) {
      const el = document.querySelector(`#${gridId} .grid-cell[data-row="${cell.row}"][data-col="${cell.col}"]`);
      if (el) el.classList.add(cls);
    }
  }

  function renderGrid(side) {
    const grid = document.getElementById(side === 'player' ? 'player-grid' : 'enemy-grid');
    grid.innerHTML = '';
    const units = side === 'player' ? state.playerUnits : state.enemyUnits;
    const colOrder = side === 'player' ? [2, 1, 0] : [0, 1, 2];

    const previewForm = side === 'player'
      ? (window.HanMo.FORMATIONS.find(f => f.id === state.previewFormationId) || state.playerFormation)
      : state.enemyFormation;

    const activeSkill = state.selectedSkillId ? window.HanMo.SKILLS[state.selectedSkillId] : null;
    const validTargets = (state.phase === 'combat' && state.activeUnit && state.activeUnit.side === 'player' && activeSkill)
      ? getValidTargetCells(state.activeUnit, activeSkill)
      : [];

    for (let row = 0; row < 3; row++) {
      for (const col of colOrder) {
        const cell = document.createElement('div');
        cell.className = 'grid-cell';
        cell.dataset.row = row;
        cell.dataset.col = col;

        const isArraySlot = !!(previewForm && previewForm.slots.some(s => s.row === row && s.col === col));
        const unit = units.find(u => u.hp > 0 && u.row === row && u.col === col);

        if (isArraySlot) cell.classList.add('array-slot');
        if (!unit) cell.classList.add('empty-cell');

        if (state.phase === 'prep') {
          if (side === 'player' && state.selectedPrepUnitId && unit && unit.id === state.selectedPrepUnitId) {
            cell.classList.add('selected');
          } else if (unit && state.inspectedUnitId === unit.id) {
            cell.classList.add('inspected');
          }
        }
        if (state.phase === 'combat' && state.activeUnit && unit && unit.id === state.activeUnit.id) {
          cell.classList.add('active-turn');
        }

        let isValidTargetCell = false;
        if (activeSkill) {
          const isTargetSide = (activeSkill.targetSide === 'enemy' && side === 'enemy') ||
            (activeSkill.targetSide === 'ally' && side === 'player');
          if (isTargetSide && validTargets.some(t => t.row === row && t.col === col)) {
            isValidTargetCell = true;
            cell.classList.add(activeSkill.targetSide === 'ally' ? 'target-valid-ally' : 'target-valid');
          }
        }

        if (state.phase === 'prep' && side === 'player') {
          cell.ondragover = (e) => { e.preventDefault(); cell.classList.add('drag-over'); };
          cell.ondragleave = () => cell.classList.remove('drag-over');
          cell.ondrop = (e) => {
            e.preventDefault();
            cell.classList.remove('drag-over');
            const draggedId = e.dataTransfer.getData('text/plain') || state.draggingUnitId;
            state.draggingUnitId = null;
            if (draggedId) moveOrSwapPlayerUnit(draggedId, row, col);
          };
        }

        if (unit) {
          const hpPct = Math.max(0, Math.round((unit.hp / unit.maxHp) * 100));
          const qiPct = Math.max(0, Math.round((unit.qi / unit.maxQi) * 100));
          const statusIcons = [];
          if (unit.immuneKnockback) statusIcons.push('⚓不动');
          if (unit.statuses.stun > 0) statusIcons.push('❄️封');
          if (unit.statuses.poison > 0) statusIcons.push('☠毒');
          if (unit.statuses.break > 0) statusIcons.push('💔破');
          if (unit.statuses.evade > 0) statusIcons.push('💨闪');
          if (unit.shieldHp > 0) statusIcons.push(`🛡${unit.shieldHp}`);

          const token = document.createElement('div');
          token.className = 'unit-token' + (state.phase === 'prep' && side === 'player' ? ' draggable-unit' : '');
          if (state.phase === 'prep' && side === 'player') {
            token.draggable = true;
            token.ondragstart = (e) => {
              state.draggingUnitId = unit.id;
              state.inspectedUnitId = unit.id;
              e.dataTransfer.setData('text/plain', unit.id);
              e.dataTransfer.effectAllowed = 'move';
              cell.classList.add('dragging');
              renderBottomBar();
            };
            token.ondragend = () => {
              state.draggingUnitId = null;
              cell.classList.remove('dragging');
              document.querySelectorAll('.grid-cell.drag-over').forEach(el => el.classList.remove('drag-over'));
            };
          }

          const arrayTag = isArraySlot ? '<span class="array-node-pill">✦阵眼</span>' : '';
          token.innerHTML = `
            <div class="unit-token-top">
              <span style="color:#d4c6b0;font-weight:bold">${unit.hp}/${unit.maxHp}</span>
              ${arrayTag}
            </div>
            <div class="unit-sprite-box">
              <img src="${getSprite(unit.id, unit.palette, unit.isBoss, unit.spriteStyle)}" width="30" height="30" draggable="false" style="image-rendering:pixelated" />
            </div>
            <div class="unit-token-name">${unit.name}</div>
            <div class="unit-bars">
              <div class="bar-track"><div class="bar-fill hp ${side}" style="width:${hpPct}%"></div></div>
              <div class="bar-track"><div class="bar-fill qi" style="width:${qiPct}%"></div></div>
            </div>
          `;

          if (statusIcons.length > 0) {
            const stDiv = document.createElement('div');
            stDiv.className = 'unit-status-strip';
            stDiv.innerHTML = statusIcons.slice(0, 3).map(s => `<span>${s}</span>`).join('');
            cell.appendChild(stDiv);
          }

          if (unit.charging) {
            const cb = document.createElement('div');
            cb.className = 'charging-banner';
            cb.textContent = '蓄力·大招!';
            cell.appendChild(cb);
          }
          cell.appendChild(token);
        }

        cell.onmouseenter = () => {
          if (state.phase === 'prep' && unit && !state.draggingUnitId) {
            if (state.inspectedUnitId !== unit.id) {
              state.inspectedUnitId = unit.id;
              renderBottomBar();
            }
          } else if (state.phase === 'combat' && state.activeUnit && state.activeUnit.side === 'player' && isValidTargetCell) {
            state.hoverCell = { side, row, col };
            updateHoverPreview(side);
          }
        };
        cell.onmouseleave = () => {
          if (state.hoverCell && state.hoverCell.side === side && state.hoverCell.row === row && state.hoverCell.col === col) {
            state.hoverCell = null;
            updateHoverPreview(side);
          }
        };
        cell.onclick = () => handleCellClick(side, row, col);

        grid.appendChild(cell);
      }
    }

    updateHoverPreview(side);
  }

  function renderSkillCardInner(sk, unit, idxHint) {
    const lv = getSkillLevel(unit, sk.id);
    const costBadge = sk.cost === 0
      ? `<span class="skill-cost gain">${sk.qiGain ? '+' + sk.qiGain + '真气' : '蓄力招'}</span>`
      : `<span class="skill-cost">耗${sk.cost}气</span>`;
    const liveNote = window.HanMo.getSkillLivePreviewNote(sk, unit, lv);
    const keyPrefix = idxHint ? `[${idxHint}] ` : '';
    return `
      <div>
        <div class="skill-card-head">
          <span class="skill-name tier-${sk.tier}">${keyPrefix}${sk.name}</span>
          ${costBadge}
        </div>
        <div class="skill-shape-tag">${sk.shapeLabel} · <span style="color:#8cd9ff">${sk.scalingTag}</span></div>
      </div>
      <div class="skill-desc">${liveNote ? `<strong style="color:#ffe299">${liveNote}</strong><br/>` : ''}${sk.desc}</div>
    `;
  }

  function renderBottomBar() {
    const avatarBox = document.getElementById('active-unit-avatar');
    const nameEl = document.getElementById('active-unit-name');
    const statsEl = document.getElementById('active-unit-stats');
    const skillBar = document.getElementById('skill-bar');

    if (state.phase === 'prep') {
      const allUnits = [...state.playerUnits, ...state.enemyUnits];
      const u = allUnits.find(x => x.id === state.inspectedUnitId) || state.playerUnits[0];
      if (!u) return;

      const a = u.attrs;
      const art = u.arts;
      avatarBox.innerHTML = `<img src="${getSprite(u.id, u.palette, u.isBoss, u.spriteStyle)}" width="44" height="44" style="image-rendering:pixelated" />`;
      nameEl.innerHTML = `${u.name} <span style="font-size:11px;color:${u.side === 'player' ? '#7ce0b2' : '#ff9a91'}">${u.side === 'player' ? '我方' : '敌方'}${u.immuneKnockback ? ' · ⚓不动' : ''}</span>`;
      statsEl.innerHTML = `臂${a.str} 体${a.con} 身${a.agi} 内${a.nei} 悟${a.int}<br/>医${art.medical} 毒${art.poison} 机${art.mechanism} 阵${art.formation}<br/>内功：${u.neigongName}`;

      skillBar.innerHTML = '';
      const list = u.displaySkills || u.skills;
      for (const sid of list.slice(0, 4)) {
        const sk = window.HanMo.SKILLS[sid];
        if (!sk) continue;
        const card = document.createElement('div');
        card.className = 'skill-card';
        card.style.cursor = 'help';
        card.innerHTML = renderSkillCardInner(sk, u, null);
        // 战前悬停招式卡实时在九宫格高亮覆盖范围！
        card.onmouseenter = () => previewPrepSkillRange(u, sk);
        card.onmouseleave = () => previewPrepSkillRange(null, null);
        skillBar.appendChild(card);
      }
      return;
    }

    const u = state.activeUnit;
    if (!u) return;

    const a = u.attrs;
    avatarBox.innerHTML = `<img src="${getSprite(u.id, u.palette, u.isBoss, u.spriteStyle)}" width="42" height="42" style="image-rendering:pixelated" />`;
    nameEl.textContent = `${u.name} ${u.side === 'enemy' ? '(敌方行动)' : ''}`;
    statsEl.innerHTML = `气血 ${u.hp}/${u.maxHp} · 真气 ${u.qi}/${u.maxQi}<br/>臂${a.str} 体${a.con} 身${a.agi} 内${a.nei} 悟${a.int}<br/>外防 ${u.def} · 医${u.arts.medical} 毒${u.arts.poison}`;

    skillBar.innerHTML = '';
    if (u.side !== 'player') {
      skillBar.innerHTML = `<div class="skill-card" style="grid-column:span 4;justify-content:center;align-items:center;color:#e0b7a8">敌方【${u.name}】正在出招...</div>`;
      return;
    }

    u.skills.forEach((sid, idx) => {
      const sk = window.HanMo.SKILLS[sid];
      if (!sk) return;
      const canAfford = u.qi >= sk.cost;
      const btn = document.createElement('button');
      btn.className = 'skill-card' + (state.selectedSkillId === sid ? ' selected' : '');
      btn.disabled = !canAfford;
      btn.innerHTML = renderSkillCardInner(sk, u, idx + 1);
      btn.onclick = () => {
        window.HanMo.Audio.click();
        state.selectedSkillId = sid;
        state.hoverCell = null;
        renderAll();
      };
      skillBar.appendChild(btn);
    });
  }

  function renderAll() {
    updateGuideBar();
    renderTurnOrder();
    renderGrid('player');
    renderGrid('enemy');
    renderBottomBar();
  }

  function handleCellClick(side, row, col) {
    if (!state || state.busy) return;

    if (state.phase === 'prep') {
      const clickedEnemy = side === 'enemy' ? state.enemyUnits.find(u => u.row === row && u.col === col) : null;
      if (side === 'enemy') {
        if (clickedEnemy) {
          window.HanMo.Audio.click();
          state.inspectedUnitId = clickedEnemy.id;
          renderAll();
        }
        return;
      }

      const clickedUnit = state.playerUnits.find(u => u.row === row && u.col === col);
      if (!state.selectedPrepUnitId) {
        if (clickedUnit) {
          window.HanMo.Audio.click();
          state.selectedPrepUnitId = clickedUnit.id;
          state.inspectedUnitId = clickedUnit.id;
          renderAll();
        }
        return;
      }
      if (clickedUnit && clickedUnit.id === state.selectedPrepUnitId) {
        state.selectedPrepUnitId = null;
        renderAll();
        return;
      }
      moveOrSwapPlayerUnit(state.selectedPrepUnitId, row, col);
      return;
    }

    if (state.phase === 'combat' && state.activeUnit && state.activeUnit.side === 'player' && state.selectedSkillId) {
      const sk = window.HanMo.SKILLS[state.selectedSkillId];
      const isTargetSide = (sk.targetSide === 'enemy' && side === 'enemy') ||
        (sk.targetSide === 'ally' && side === 'player');
      if (!isTargetSide) {
        window.HanMo.showToast(sk.targetSide === 'ally' ? '该招式为辅助/身法招，请点击左侧绿框高亮的我方角色！' : '请点击右侧红框高亮的敌人出招！');
        return;
      }
      const valid = getValidTargetCells(state.activeUnit, sk);
      if (!valid.some(t => t.row === row && t.col === col)) {
        window.HanMo.showToast('该招式无法命中此格，请点击高亮的合法目标！');
        return;
      }
      executeSkill(state.activeUnit, sk, row, col);
    }
  }

  function executeSkill(caster, skill, tr, tc) {
    state.busy = true;
    state.hoverCell = null;
    caster.qi = Math.min(caster.maxQi, Math.max(0, caster.qi - skill.cost + (skill.qiGain || 0)));

    // 记录实战出招类别用于战后兵器/奇艺自然成长
    if (caster.side === 'player' && caster.usedCategories) {
      const cat = skill.weaponType || 'sword';
      caster.usedCategories[cat] = (caster.usedCategories[cat] || 0) + 1;
    }

    const affected = getAffectedCells(skill, tr, tc);
    const targetPool = skill.targetSide === 'ally'
      ? (caster.side === 'player' ? state.playerUnits : state.enemyUnits)
      : (caster.side === 'player' ? state.enemyUnits : state.playerUnits);
    const targetSide = skill.targetSide === 'ally' ? caster.side : (caster.side === 'player' ? 'enemy' : 'player');

    playSkillVFX(caster, skill, targetSide, affected);

    if (skill.targetSide === 'ally') window.HanMo.Audio.heal();
    else if (skill.tier === 'high' || skill.tier === 'epic' || skill.knockback) window.HanMo.Audio.heavyHit();
    else window.HanMo.Audio.slash();

    setTimeout(() => {
      const attackerForm = caster.side === 'player' ? state.playerFormation : state.enemyFormation;
      const defenderForm = targetSide === 'player' ? state.playerFormation : state.enemyFormation;
      const pendingFloats = [];
      const basePower = rollPower(caster, skill);
      const lv = getSkillLevel(caster, skill.id);
      const mode = skill.scaling && skill.scaling.mode;

      if (mode === 'evade_stance' || mode === 'spear_counter') {
        let rate;
        if (mode === 'evade_stance') {
          const rawRate = skill.scaling.baseRate + caster.attrs.agi * skill.scaling.agiGain - caster.attrs.str * skill.scaling.strPenalty + (lv - 1) * 0.03;
          rate = Math.max(0.12, Math.min(0.78, rawRate));
          caster.evadeCounterType = 'sword';
        } else {
          const sp = (caster.weapons && caster.weapons.spear) || 0;
          const rawRate = skill.scaling.baseRate + caster.attrs.agi * skill.scaling.agiGain + sp * skill.scaling.spearGain + (lv - 1) * 0.03;
          rate = Math.max(0.20, Math.min(0.78, rawRate));
          caster.evadeCounterType = 'spear';
          if (skill.applyBuff) caster.statuses[skill.applyBuff.type] = skill.applyBuff.turns;
        }
        caster.statuses.evade = 2;
        caster.evadeStanceRate = rate;
        pendingFloats.push({ side: caster.side, row: caster.row, col: caster.col, text: `反击${Math.round(rate * 100)}%!`, color: '#8cefff', flash: false });
        log(`💨 <strong>${caster.name}</strong> 运起【${skill.name}】，2回合内闪避反击率达 <strong>${Math.round(rate * 100)}%</strong>！`, '#8cefff');
      } else if (mode === 'dual_shield' || mode === 'mech_shield') {
        const hits = [];
        for (const cell of affected) {
          const ally = targetPool.find(u => u.hp > 0 && u.row === cell.row && u.col === cell.col);
          if (!ally) continue;
          const shieldAmt = mode === 'dual_shield'
            ? Math.round(basePower + caster.attrs.con * skill.scaling.conMult + caster.attrs.str * skill.scaling.strMult)
            : Math.round(basePower + caster.attrs.con * skill.scaling.conMult + (caster.arts.mechanism || 0) * skill.scaling.mechMult);
          ally.shieldHp += shieldAmt;
          ally.statuses.shield = 2;
          pendingFloats.push({ side: targetSide, row: ally.row, col: ally.col, text: `🛡+${shieldAmt}`, color: '#ffd866', flash: false });
          hits.push(`${ally.name}(+${shieldAmt})`);
        }
        log(`🛡 <strong>${caster.name}</strong> 施展双维奇功【${skill.name}】，赋予 ${hits.join('、')} 护盾与 30% 减伤！`, '#ffd866');
      } else if (skill.targetSide === 'ally') {
        const hits = [];
        for (const cell of affected) {
          const ally = targetPool.find(u => u.hp > 0 && u.row === cell.row && u.col === cell.col);
          if (!ally) continue;
          const healAmt = Math.round(basePower * (0.20 + (caster.arts.medical || 0) / 110 + (caster.attrs.nei || 0) / 200));
          ally.hp = Math.min(ally.maxHp, ally.hp + healAmt);
          if (skill.cleanse) {
            delete ally.statuses.stun;
            delete ally.statuses.break;
            delete ally.statuses.poison;
            ally.poisonDmg = 0;
          }
          if (skill.applyBuff) ally.statuses[skill.applyBuff.type] = skill.applyBuff.turns;
          pendingFloats.push({ side: targetSide, row: ally.row, col: ally.col, text: `+${healAmt}`, color: '#63eb9e', flash: false });
          hits.push(ally.name);
        }
        log(`💚 <strong>${caster.name}</strong> 施展【${skill.name}】（医术${caster.arts.medical}），为 ${hits.join('、')} 回春驱毒！`, '#8df0b8');
      } else {
        const hitNames = [];
        let totalDmg = 0;

        for (const cell of affected) {
          const target = targetPool.find(u => u.hp > 0 && u.row === cell.row && u.col === cell.col);
          if (!target) continue;

          const totalDodge = target.statuses.evade > 0
            ? Math.max(target.dodgeRate, target.evadeStanceRate || 0.35)
            : target.dodgeRate;
          if (Math.random() < totalDodge) {
            pendingFloats.push({ side: targetSide, row: target.row, col: target.col, text: '闪避!', color: '#8cefff', flash: false });
            log(`💨 <strong>${target.name}</strong> 身法轻灵，完美闪避了【${caster.name}】的 ${skill.name}！`, '#8cefff');
            if (target.statuses.evade > 0 && caster.hp > 0) {
              const isSpear = target.evadeCounterType === 'spear';
              const wepStat = isSpear ? (target.weapons.spear || 20) : (target.weapons.sword || 15);
              const counterBase = (isSpear ? 112 : 88) * (0.28 + target.attrs.agi / 85 + wepStat / 140);
              const counterDmg = Math.max(14, Math.round(counterBase * (1 - caster.def / (caster.def + 75))));
              caster.hp = Math.max(0, caster.hp - counterDmg);
              target.qi = Math.min(target.maxQi, target.qi + 1);
              window.HanMo.Audio.slash();
              pendingFloats.push({ side: caster.side, row: caster.row, col: caster.col, text: `${isSpear ? '回马枪' : '反击'}-${counterDmg}`, color: '#7cefff', flash: true });
              log(`⚡ <strong>${target.name}</strong> 触发【${isSpear ? '龙胆回马枪' : '踏雪燕返'}】反击 ${caster.name} 造成 ${counterDmg} 伤害并回 +1 真气！`, '#7cefff');
            }
            continue;
          }

          const rawAtk = computeOffenseBase(caster, skill, basePower) * (1 + (attackerForm && attackerForm.bonuses.atkPct ? attackerForm.bonuses.atkPct : 0));
          let armorPen = (skill.armorPen || 0) + (attackerForm && attackerForm.bonuses.armorPen ? attackerForm.bonuses.armorPen : 0);
          if (target.statuses.break > 0) armorPen += 0.30;

          const effDef = Math.max(0, target.def * (1 - Math.min(0.75, armorPen)));
          const defMitigation = effDef / (effDef + 75);
          let raw = rawAtk * (1 - defMitigation);

          let reduce = 0;
          if (defenderForm && defenderForm.bonuses.dmgReduce) reduce += defenderForm.bonuses.dmgReduce;
          if (target.col === 0 && target.frontDmgReduce) reduce += target.frontDmgReduce;
          if (target.statuses.shield > 0) reduce += 0.30;
          raw *= (1 - Math.min(0.65, reduce));

          const critChance = caster.critRate + (attackerForm && attackerForm.bonuses.critRate ? attackerForm.bonuses.critRate : 0);
          const isCrit = Math.random() < critChance;
          if (isCrit) {
            raw *= 1.45;
            if (caster.critQi) caster.qi = Math.min(caster.maxQi, caster.qi + caster.critQi);
          }

          let dmg = Math.max(8, Math.round(raw));
          let absorbed = 0;
          if (target.shieldHp > 0) {
            absorbed = Math.min(target.shieldHp, dmg);
            target.shieldHp -= absorbed;
            dmg -= absorbed;
          }

          target.hp = Math.max(0, target.hp - dmg);
          totalDmg += (dmg + absorbed);
          hitNames.push(target.name);

          let finalRow = target.row;
          let finalCol = target.col;

          if (target.hp > 0 && skill.applyStatus) {
            target.statuses[skill.applyStatus.type] = skill.applyStatus.turns;
            if (skill.applyStatus.type === 'stun' && target.charging) {
              target.charging = false;
              log(`❄ <strong>${caster.name}</strong> 点中穴位，成功打断了【${target.name}】的大招蓄力！`, '#8ce0ff');
            }
            if (skill.applyStatus.type === 'poison') {
              const pDmg = Math.round((10 + (caster.arts.poison || 10) * 0.45) * Math.max(0.35, 1 - (target.arts.medical || 0) / 110));
              target.poisonDmg = Math.max(target.poisonDmg || 0, pDmg);
              log(`☠ <strong>${target.name}</strong> 中了剧毒（每回合扣血 ${target.poisonDmg}，受医术减免）！`, '#d18cff');
            }
          }

          // 击退与「岿然不动·免击退」判定
          if (target.hp > 0 && skill.knockback && target.col < 2) {
            if (target.immuneKnockback) {
              pendingFloats.push({ side: targetSide, row: target.row, col: target.col, text: '⚓岿然不动!', color: '#f5d27a', flash: false });
              log(`⚓ <strong>${target.name}</strong> 具备【岿然不动】，纹丝未动免疫了击退！`, '#f5d27a');
            } else {
              const destCol = target.col + 1;
              const blocker = targetPool.find(u => u.hp > 0 && u.row === target.row && u.col === destCol);
              if (!blocker) {
                target.col = destCol;
                finalCol = destCol;
                log(`💨 <strong>${target.name}</strong> 被震退至后一格！`, '#f5d27a');
              } else {
                const collideDmg = Math.round((dmg + absorbed) * 0.35);
                target.hp = Math.max(0, target.hp - collideDmg);
                blocker.hp = Math.max(0, blocker.hp - collideDmg);
                pendingFloats.push({ side: targetSide, row: blocker.row, col: blocker.col, text: `撞-${collideDmg}`, color: '#ffaa55', flash: true });
                log(`💥 <strong>${target.name}</strong> 撞上后排【${blocker.name}】，双方额外受损 ${collideDmg}！`, '#ffaa55');
              }
            }
          }

          const dmgLabel = absorbed > 0
            ? (dmg > 0 ? `盾挡${absorbed} -${dmg}` : `盾挡${absorbed}`)
            : `${isCrit ? '暴!' : ''}-${dmg}`;
          pendingFloats.push({
            side: targetSide, row: finalRow, col: finalCol,
            text: dmgLabel, color: absorbed > 0 && dmg === 0 ? '#ffd866' : isCrit ? '#ffd859' : '#ff7b70',
            flash: dmg > 0
          });
        }

        if (hitNames.length > 0) {
          log(`⚔ <strong>${caster.name}</strong> 施展【${skill.name}】（威力${basePower}），命中 ${hitNames.join('、')}（共伤 ${totalDmg}）`);
        }
      }

      refreshFormations(true);
      renderAll();
      for (const f of pendingFloats) showFloatingText(f.side, f.row, f.col, f.text, f.color, f.flash);

      setTimeout(() => {
        const pAlive = state.playerUnits.some(u => u.hp > 0);
        const eAlive = state.enemyUnits.some(u => u.hp > 0);
        if (!eAlive) { finishBattle(true); return; }
        if (!pAlive) { finishBattle(false); return; }
        state.busy = false;
        advanceNextTurn();
      }, delay(520));
    }, delay(170));
  }

  function advanceNextTurn() {
    if (state.turnQueue.length === 0) {
      state.round += 1;
      const alive = [...state.playerUnits, ...state.enemyUnits]
        .filter(u => u.hp > 0)
        .sort((a, b) => getEffectiveSpeed(b) - getEffectiveSpeed(a));
      state.turnQueue = alive.map(u => u.id);
      log(`—— 第 ${state.round} 回合 ——`, '#c4a468');
    }

    let nextUnit = null;
    while (state.turnQueue.length > 0 && !nextUnit) {
      const id = state.turnQueue.shift();
      const candidate = [...state.playerUnits, ...state.enemyUnits].find(u => u.id === id && u.hp > 0);
      if (candidate) nextUnit = candidate;
    }
    if (!nextUnit) { advanceNextTurn(); return; }

    state.activeUnit = nextUnit;
    nextUnit.actedCount += 1;

    const form = nextUnit.side === 'player' ? state.playerFormation : state.enemyFormation;
    const regenPct = (nextUnit.regenPct || 0) + (form && form.bonuses.regenPct ? form.bonuses.regenPct : 0);
    if (regenPct > 0 && nextUnit.hp < nextUnit.maxHp) {
      const amt = Math.max(6, Math.round(nextUnit.maxHp * regenPct));
      nextUnit.hp = Math.min(nextUnit.maxHp, nextUnit.hp + amt);
      showFloatingText(nextUnit.side, nextUnit.row, nextUnit.col, `+${amt}`, '#63eb9e', false);
    }
    const bonusQi = (nextUnit.qiRegen || 0) + (form && form.bonuses.qiRegen ? form.bonuses.qiRegen : 0);
    if (bonusQi > 0) nextUnit.qi = Math.min(nextUnit.maxQi, nextUnit.qi + bonusQi);

    if (nextUnit.statuses.poison > 0) {
      nextUnit.statuses.poison -= 1;
      const pd = nextUnit.poisonDmg || 14;
      nextUnit.hp = Math.max(0, nextUnit.hp - pd);
      renderAll();
      showFloatingText(nextUnit.side, nextUnit.row, nextUnit.col, `毒-${pd}`, '#d18cff', true);
      log(`☠ <strong>${nextUnit.name}</strong> 毒发受损 ${pd} 点气血！`, '#d18cff');
      if (nextUnit.hp <= 0) {
        refreshFormations(true);
        renderAll();
        const pAlive = state.playerUnits.some(u => u.hp > 0);
        const eAlive = state.enemyUnits.some(u => u.hp > 0);
        if (!eAlive) { finishBattle(true); return; }
        if (!pAlive) { finishBattle(false); return; }
        state.busy = true;
        setTimeout(() => { state.busy = false; advanceNextTurn(); }, delay(460));
        return;
      }
    }

    if (nextUnit.statuses.break > 0) nextUnit.statuses.break -= 1;
    if (nextUnit.statuses.shield > 0) {
      nextUnit.statuses.shield -= 1;
      if (nextUnit.statuses.shield === 0) nextUnit.shieldHp = 0;
    }
    if (nextUnit.statuses.evade > 0) nextUnit.statuses.evade -= 1;

    if (nextUnit.statuses.stun > 0) {
      nextUnit.statuses.stun -= 1;
      nextUnit.charging = false;
      renderAll();
      showFloatingText(nextUnit.side, nextUnit.row, nextUnit.col, '点穴封招!', '#8ce0ff', false);
      log(`❄️ <strong>${nextUnit.name}</strong> 被点穴封招，本回合无法行动！`, '#8ce0ff');
      state.busy = true;
      setTimeout(() => { state.busy = false; advanceNextTurn(); }, delay(600));
      return;
    }

    if (nextUnit.side === 'player') {
      state.selectedSkillId = nextUnit.skills.find(sid => nextUnit.qi >= window.HanMo.SKILLS[sid].cost) || nextUnit.skills[0];
      renderAll();
    } else {
      state.selectedSkillId = null;
      renderAll();
      runEnemyAI(nextUnit);
    }
  }

  function runEnemyAI(enemy) {
    state.busy = true;
    setTimeout(() => {
      if (enemy.charging && enemy.chargeSkill) {
        enemy.charging = false;
        const sk = window.HanMo.SKILLS[enemy.chargeSkill];
        const validChargeTargets = getValidTargetCells(enemy, sk);
        if (validChargeTargets.length > 0) {
          executeSkill(enemy, sk, validChargeTargets[0].row, validChargeTargets[0].col);
          return;
        }
      }

      if (enemy.chargeEvery && enemy.actedCount % enemy.chargeEvery === 0) {
        enemy.charging = true;
        renderAll();
        const chSk = window.HanMo.SKILLS[enemy.chargeSkill];
        showCastBanner(`🔥 ${enemy.name} 蓄力【${chSk ? chSk.name : '大招'}】！`, true);
        if (enemy.shouts && enemy.shouts.length > 0) showShoutBubble('enemy', enemy.row, enemy.col, enemy.shouts[0]);
        log(`🔥 <strong style="color:#ff8f85">${enemy.name} 正在蓄力【${chSk ? chSk.name : '大招'}】！快用点穴封招打断！</strong>`, '#ff8f85');
        window.HanMo.showToast(`警告：${enemy.name}正在蓄力大招，可用点穴打断！`);
        setTimeout(() => { state.busy = false; advanceNextTurn(); }, delay(680));
        return;
      }

      const affordable = enemy.skills
        .map(id => window.HanMo.SKILLS[id])
        .filter(sk => sk && enemy.qi >= sk.cost)
        .filter(sk => !(sk.scaling && (sk.scaling.mode === 'evade_stance' || sk.scaling.mode === 'spear_counter') && enemy.statuses.evade > 0))
        .filter(sk => !(sk.scaling && (sk.scaling.mode === 'dual_shield' || sk.scaling.mode === 'mech_shield') && enemy.shieldHp > 20))
        .sort((a, b) => b.cost - a.cost);
      const chosen = affordable[0] || window.HanMo.SKILLS.basic_blade;
      const valid = getValidTargetCells(enemy, chosen);
      if (valid.length === 0) { state.busy = false; advanceNextTurn(); return; }
      const pick = valid[Math.floor(Math.random() * valid.length)];
      executeSkill(enemy, chosen, pick.row, pick.col);
    }, delay(500));
  }

  function finishBattle(victory) {
    state.busy = true;
    if (victory) window.HanMo.Audio.victory();
    const modal = document.getElementById('battle-result-modal');
    const heading = document.getElementById('result-heading');
    const desc = document.getElementById('result-desc');
    const rewardsBox = document.getElementById('result-rewards');

    // 计算实战造诣成长
    const growthReport = [];
    const catNames = { sword: '剑法', blade: '刀法', spear: '枪戟', fist: '拳掌', dart: '暗器', medical: '医术', mechanism: '机关', poison: '毒术' };
    if (victory) {
      for (const u of state.playerUnits) {
        const entries = Object.entries(u.usedCategories || {}).sort((a, b) => b[1] - a[1]);
        if (entries.length > 0) {
          const topCat = entries[0][0];
          growthReport.push({ charId: u.id, charName: u.name, cat: topCat, label: catNames[topCat] || topCat });
        }
      }
    }

    heading.textContent = victory ? '大获全胜！' : '惜败撤退';
    desc.textContent = victory
      ? `成功击破【${state.encounter.title}】！`
      : '胜败乃兵家常事——不妨先打开【武学行囊 [C]】精进招式重数、点亮经脉、换上精良装备后再战！';

    if (victory) {
      const r = state.encounter.rewards || {};
      const lines = [];
      if (r.exp) lines.push(`• 获得修为 +${r.exp}`);
      if (r.silver) lines.push(`• 获得银钱 +${r.silver}`);
      if (r.unlockSkill && window.HanMo.SKILLS[r.unlockSkill]) {
        const sk = window.HanMo.SKILLS[r.unlockSkill];
        lines.push(`• 领悟新武学：【${sk.name}】（${sk.scalingTag}）`);
      }
      if (r.unlockFormation) {
        const f = window.HanMo.FORMATIONS.find(x => x.id === r.unlockFormation);
        if (f) lines.push(`• 习得新阵法：【${f.name}】`);
      }
      if (r.unlockNeigong && window.HanMo.NEIGONG[r.unlockNeigong]) {
        lines.push(`• 习得新内功：【${window.HanMo.NEIGONG[r.unlockNeigong].name}】`);
      }
      if (r.dropEquip && window.HanMo.EQUIPMENT[r.dropEquip]) {
        lines.push(`• 缴获装备：【${window.HanMo.EQUIPMENT[r.dropEquip].name}】`);
      }
      if (growthReport.length > 0) {
        lines.push(`• 实战悟道：${growthReport.map(g => `${g.charName}${g.label}+1`).join('、')}（全队羁绊+3）`);
      }
      rewardsBox.innerHTML = lines.join('<br/>') || '切磋增益，实战经验渐长！';
    } else {
      rewardsBox.innerHTML = '提示：点击战前【一键入阵】可快速激活阵法；面对带【⚓不动】的重装前排，请用穿透/破甲/毒术破局！';
    }

    modal.classList.remove('hidden');
    document.getElementById('btn-result-confirm').onclick = () => {
      modal.classList.add('hidden');
      document.getElementById('battle-overlay').classList.add('hidden');
      const cb = onBattleEnd;
      const enc = state.encounter;
      state = null;
      if (cb) cb(victory, enc, false, growthReport);
    };
  }

  // 键盘快捷键 1~4 快速切换招式
  window.addEventListener('keydown', (e) => {
    if (!state || state.busy || state.phase !== 'combat') return;
    if (!state.activeUnit || state.activeUnit.side !== 'player') return;
    const idx = ['1', '2', '3', '4'].indexOf(e.key);
    if (idx !== -1 && state.activeUnit.skills[idx]) {
      const sid = state.activeUnit.skills[idx];
      const sk = window.HanMo.SKILLS[sid];
      if (sk && state.activeUnit.qi >= sk.cost) {
        window.HanMo.Audio.click();
        state.selectedSkillId = sid;
        state.hoverCell = null;
        renderAll();
      }
    }
  });

  function start(encounterId, partyCharStates, unlockedFormations, skillLevels, callback) {
    const enc = window.HanMo.ENCOUNTERS[encounterId];
    if (!enc) return;
    onBattleEnd = callback;

    const pUnits = partyCharStates.slice(0, 5).map(c => buildBattleUnit(c, 'player'));
    const occupied = new Set();
    for (const u of pUnits) {
      let key = `${u.row},${u.col}`;
      if (occupied.has(key)) {
        outer: for (let c = 0; c < 3; c++) {
          for (let r = 0; r < 3; r++) {
            if (!occupied.has(`${r},${c}`)) { u.row = r; u.col = c; key = `${r},${c}`; break outer; }
          }
        }
      }
      occupied.add(key);
    }

    const defaultPreview = pUnits.length < 3 && unlockedFormations.includes('liangyi')
      ? 'liangyi'
      : (unlockedFormations.find(id => id !== 'liangyi') || unlockedFormations[0] || 'fengshi');

    state = {
      encounter: enc, phase: 'prep', round: 0, busy: false,
      skillLevels: skillLevels || {},
      unlockedFormations: [...unlockedFormations],
      previewFormationId: defaultPreview,
      playerUnits: pUnits, enemyUnits: enc.enemies.map(buildEnemyUnit),
      playerFormation: null, enemyFormation: null,
      playerFormationEverActive: false, enemyFormationEverActive: false,
      selectedPrepUnitId: null,
      inspectedUnitId: pUnits[0] ? pUnits[0].id : null,
      draggingUnitId: null,
      turnQueue: [], activeUnit: null, selectedSkillId: null, hoverCell: null
    };

    document.getElementById('battle-title').textContent = enc.title;
    const phaseTag = document.getElementById('battle-phase-tag');
    phaseTag.textContent = '战前布阵';
    phaseTag.classList.remove('combat');
    document.getElementById('prep-controls').classList.remove('hidden');
    document.getElementById('btn-battle-retreat').classList.remove('hidden');

    const spdBtn = document.getElementById('btn-battle-speed');
    if (spdBtn) {
      spdBtn.textContent = `倍速 ${speedMult}×`;
      spdBtn.onclick = () => {
        speedMult = speedMult === 1 ? 2 : 1;
        spdBtn.textContent = `倍速 ${speedMult}×`;
        window.HanMo.Audio.click();
        window.HanMo.showToast(`战斗演出速度已切换为 ${speedMult}×`);
      };
    }

    const alignBtn = document.getElementById('btn-auto-align');
    if (alignBtn) alignBtn.onclick = () => autoAlignToPreviewFormation();

    clearLog();
    log(`📜 ${enc.subtitle}`, '#f0d8a8');

    refreshFormations(false);
    renderFormationPicker();
    renderAll();

    document.getElementById('battle-overlay').classList.remove('hidden');

    document.getElementById('btn-start-battle').onclick = () => {
      window.HanMo.Audio.arrayActivate();
      state.phase = 'combat';
      state.previewFormationId = null;
      state.playerFormationEverActive = false;
      state.enemyFormationEverActive = false;
      refreshFormations(false);
      phaseTag.textContent = '交锋中';
      phaseTag.classList.add('combat');
      document.getElementById('prep-controls').classList.add('hidden');
      if (state.playerFormation && state.playerFormation.bonuses.startQi) {
        for (const u of state.playerUnits) u.qi = Math.min(u.maxQi, u.qi + state.playerFormation.bonuses.startQi);
      }
      log(`⚔ <strong>正式开战！</strong>我方：${state.playerFormation ? state.playerFormation.name : '散阵'}；敌方：${state.enemyFormation ? state.enemyFormation.name : '散阵'}`, '#ffe49e');
      advanceNextTurn();
    };

    document.getElementById('btn-battle-retreat').onclick = () => {
      document.getElementById('battle-overlay').classList.add('hidden');
      const cb = onBattleEnd;
      const e = state.encounter;
      state = null;
      if (cb) cb(false, e, true, []);
    };

    document.getElementById('btn-battle-help').onclick = () => {
      window.HanMo.showToast('战前可拖动或点【一键入阵】；交锋中可按 1~4 选招式再点高亮目标出招！');
    };
  }

  return { start, isActive() { return !!state; } };
})();
