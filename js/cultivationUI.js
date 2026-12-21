window.HanMo = window.HanMo || {};

// 武学精进 / 内功 / 经脉 / 装备羁绊 + 九州行脚图 + 补给商铺 + 山河志
window.HanMo.CultivationUI = (function () {
  let activeCharId = 'protagonist';
  let activeTab = 'skills';
  let activeChronicleTab = 'timeline';

  function openCultivation(gameState) {
    if (!gameState.party.some(c => c.id === activeCharId)) {
      activeCharId = gameState.party[0].id;
    }
    renderCultivation(gameState);
    document.getElementById('cultivation-modal').classList.remove('hidden');
  }

  function renderCultivation(gameState) {
    document.getElementById('cult-exp').textContent = gameState.exp;
    const silverEl = document.getElementById('cult-silver');
    if (silverEl) silverEl.textContent = gameState.silver;

    const list = document.getElementById('cult-char-list');
    list.innerHTML = '';

    for (const c of gameState.party) {
      const btn = document.createElement('button');
      btn.className = 'char-select-item' + (c.id === activeCharId ? ' active' : '');
      const bondLabel = c.bond && (c.affinity || 0) >= c.bond.threshold ? '✦羁绊激活' : `羁绊 ${c.affinity || 0}`;
      btn.innerHTML = `<strong>${c.name}</strong><small>${c.title}</small><small style="color:#d4af6a">${c.role}</small><small style="color:#7ee3ad">${bondLabel}</small>`;
      btn.onclick = () => {
        window.HanMo.Audio.click();
        activeCharId = c.id;
        renderCultivation(gameState);
      };
      list.appendChild(btn);
    }

    const ch = gameState.party.find(c => c.id === activeCharId) || gameState.party[0];
    const stats = window.HanMo.computeUnitStats(ch);
    const ng = window.HanMo.NEIGONG[ch.neigong];
    const a = stats.attrs;
    const w = stats.weapons;
    const art = stats.arts;

    document.getElementById('cult-char-summary').innerHTML = `
      <div style="width:100%;display:flex;flex-wrap:wrap;gap:11px;border-bottom:1px dashed #3d3022;padding-bottom:5px">
        <span>臂力 <strong>${a.str}</strong></span>
        <span>体质 <strong>${a.con}</strong></span>
        <span>身法 <strong>${a.agi}</strong></span>
        <span>内力 <strong>${a.nei}</strong></span>
        <span>悟性 <strong>${a.int}</strong></span>
        <span style="color:#8cd9ff">气血 <strong>${stats.hp}</strong> · 外防 <strong>${stats.def}</strong> · 轻功 <strong>${stats.spd}</strong> · 会心 <strong>${Math.round(stats.critRate * 100)}%</strong> · 闪避 <strong>${Math.round(stats.dodgeRate * 100)}%</strong></span>
      </div>
      <div style="width:100%;display:flex;flex-wrap:wrap;gap:11px;padding-top:3px;font-size:11px;color:#cbbba2">
        <span>兵器：剑<strong>${w.sword || 0}</strong> 刀<strong>${w.blade || 0}</strong> 枪<strong>${w.spear || 0}</strong> 拳<strong>${w.fist || 0}</strong> 暗<strong>${w.dart || 0}</strong></span>
        <span style="color:#85e6b5">奇艺：医术<strong>${art.medical || 0}</strong> · 毒术<strong>${art.poison || 0}</strong> · 机关<strong>${art.mechanism || 0}</strong> · 阵法<strong>${art.formation || 0}</strong></span>
        <span>内功 <strong style="color:#f0c76e">${ng ? ng.name : '无'}</strong></span>
      </div>
    `;

    document.querySelectorAll('#cultivation-modal .tab-btn').forEach(btn => {
      btn.classList.toggle('active', btn.dataset.tab === activeTab);
      btn.onclick = () => {
        window.HanMo.Audio.click();
        activeTab = btn.dataset.tab;
        renderCultivation(gameState);
      };
    });

    const content = document.getElementById('cult-tab-content');
    content.innerHTML = '';

    if (activeTab === 'skills') {
      const tip = document.createElement('p');
      tip.style.cssText = 'font-size:12px;color:#b3a48c;margin-bottom:8px';
      tip.textContent = `当前已装备外功 ${ch.equippedSkills.length}/4 招；消耗修为可将任意已解锁武学精进至 5 重（每重威力 +12%）：`;
      content.appendChild(tip);

      const grid = document.createElement('div');
      grid.className = 'card-grid-2';

      for (const sid of gameState.unlockedSkills) {
        const sk = window.HanMo.SKILLS[sid];
        if (!sk) continue;
        const equipped = ch.equippedSkills.includes(sid);
        const lv = (gameState.skillLevels && gameState.skillLevels[sid]) || 1;
        const maxLv = window.HanMo.SKILL_MAX_LEVEL || 5;
        const upCost = window.HanMo.SKILL_LEVEL_COSTS[lv];
        const liveNote = window.HanMo.getSkillLivePreviewNote(sk, stats, lv);

        const card = document.createElement('div');
        card.className = 'info-item-card' + (equipped ? ' equipped' : '');
        card.innerHTML = `
          <div class="info-item-head">
            <strong class="tier-${sk.tier}">${sk.name} <span style="font-size:11px;color:#f5d27a">[${lv}重]</span></strong>
            <span style="color:${equipped ? '#6ee8a8' : '#a89a84'}">${equipped ? '已装备' : '未装备'}</span>
          </div>
          <div style="color:#e4ba63;font-size:11px">${sk.shapeLabel} · <span style="color:#8cd9ff">${sk.scalingTag}</span> · ${sk.cost === 0 ? `回气 +${sk.qiGain}` : `耗气 ${sk.cost}`}</div>
          <div style="color:#ffe299;font-size:11px">${liveNote}</div>
          <div style="color:#c4b69f">${sk.desc}</div>
        `;

        const actions = document.createElement('div');
        actions.className = 'info-item-actions';

        const eqBtn = document.createElement('button');
        eqBtn.className = 'mini-btn';
        eqBtn.textContent = equipped ? '卸下招式' : '装配上阵';
        eqBtn.onclick = () => {
          if (equipped) {
            if (ch.equippedSkills.length <= 1) {
              window.HanMo.showToast('至少需保留 1 门外功招式！');
              return;
            }
            ch.equippedSkills = ch.equippedSkills.filter(x => x !== sid);
          } else {
            if (ch.equippedSkills.length >= 4) {
              window.HanMo.showToast('每名角色最多携带 4 门外功，请先卸下一门');
              return;
            }
            ch.equippedSkills.push(sid);
          }
          window.HanMo.Audio.click();
          window.HanMo.saveGame(true);
          renderCultivation(gameState);
        };
        actions.appendChild(eqBtn);

        if (lv < maxLv && upCost) {
          const upBtn = document.createElement('button');
          upBtn.className = 'mini-btn upgrade';
          upBtn.textContent = `精进至${lv + 1}重 (修为${upCost})`;
          upBtn.onclick = () => {
            if (gameState.exp < upCost) {
              window.HanMo.showToast(`修为不足（需 ${upCost}）`);
              return;
            }
            gameState.exp -= upCost;
            gameState.skillLevels[sid] = lv + 1;
            window.HanMo.Audio.levelUp();
            window.HanMo.showToast(`【${sk.name}】突破至 ${lv + 1} 重！威力大幅提升！`);
            window.HanMo.updateHUD();
            window.HanMo.saveGame(true);
            renderCultivation(gameState);
          };
          actions.appendChild(upBtn);
        } else {
          const maxTag = document.createElement('span');
          maxTag.style.cssText = 'font-size:11px;color:#ffd866;align-self:center;margin-left:4px';
          maxTag.textContent = '★ 登峰造极';
          actions.appendChild(maxTag);
        }

        card.appendChild(actions);
        grid.appendChild(card);
      }
      content.appendChild(grid);
    } else if (activeTab === 'neigong') {
      const grid = document.createElement('div');
      grid.className = 'card-grid-2';
      for (const ngId of gameState.unlockedNeigong) {
        const item = window.HanMo.NEIGONG[ngId];
        if (!item) continue;
        const equipped = ch.neigong === ngId;
        const card = document.createElement('div');
        card.className = 'info-item-card' + (equipped ? ' equipped' : '');
        card.style.cursor = 'pointer';
        card.innerHTML = `
          <div class="info-item-head">
            <strong style="color:#f0c76e">${item.name}</strong>
            <span style="color:${equipped ? '#6ee8a8' : '#a89a84'}">${equipped ? '运转中' : '切换主修'}</span>
          </div>
          <div style="color:#c4b69f;line-height:1.5">${item.desc}</div>
        `;
        card.onclick = () => {
          ch.neigong = ngId;
          window.HanMo.Audio.arrayActivate();
          window.HanMo.showToast(`${ch.name} 已切换主修内功：【${item.name}】`);
          window.HanMo.saveGame(true);
          renderCultivation(gameState);
        };
        grid.appendChild(card);
      }
      content.appendChild(grid);
    } else if (activeTab === 'meridians') {
      const tip = document.createElement('p');
      tip.style.cssText = 'font-size:12px;color:#b3a48c;margin-bottom:8px';
      tip.textContent = '消耗战斗/探索获得的【修为】打通穴位，决定角色的刚猛/重装/轻灵流派方向：';
      content.appendChild(tip);

      const mGrid = document.createElement('div');
      mGrid.className = 'meridian-grid';

      for (const branch of window.HanMo.MERIDIAN_TREE) {
        const box = document.createElement('div');
        box.className = 'meridian-branch';
        box.innerHTML = `<h4>${branch.branch}</h4>`;
        const nodesRow = document.createElement('div');
        nodesRow.className = 'meridian-nodes';

        branch.nodes.forEach((node, idx) => {
          const unlocked = ch.meridians.includes(node.id);
          const prevUnlocked = idx === 0 || ch.meridians.includes(branch.nodes[idx - 1].id);
          const canUnlock = !unlocked && prevUnlocked && gameState.exp >= node.cost;

          const btn = document.createElement('button');
          btn.className = 'acupoint-btn' + (unlocked ? ' unlocked' : canUnlock ? ' available' : '');
          btn.innerHTML = `
            <strong>${node.name}</strong><br/>
            <span>${node.bonusText}</span><br/>
            <span style="color:${unlocked ? '#7ff5b7' : '#e4ba63'}">${unlocked ? '✓ 已贯通' : `修为 ${node.cost}`}</span>
          `;
          btn.onclick = () => {
            if (unlocked) return;
            if (!prevUnlocked) { window.HanMo.showToast('需先打通本脉前置穴位！'); return; }
            if (gameState.exp < node.cost) { window.HanMo.showToast(`修为不足（需 ${node.cost}）`); return; }
            gameState.exp -= node.cost;
            ch.meridians.push(node.id);
            window.HanMo.Audio.levelUp();
            window.HanMo.showToast(`${ch.name} 打通【${node.name}】穴！${node.bonusText}`);
            window.HanMo.updateHUD();
            window.HanMo.saveGame(true);
            renderCultivation(gameState);
          };
          nodesRow.appendChild(btn);
        });

        box.appendChild(nodesRow);
        mGrid.appendChild(box);
      }

      const lockedBox = document.createElement('div');
      lockedBox.className = 'meridian-branch';
      lockedBox.style.opacity = '0.58';
      lockedBox.innerHTML = `
        <h4 style="color:#9c8f7c">奇经八脉（待开启）</h4>
        <div style="font-size:11px;color:#a89b87;line-height:1.6">
          前期聚焦督、任、跷三脉共 6 处核心穴位。<br/>
          高阶奇经八脉将于 <strong>T2 颍川华佗指点</strong> 或 <strong>T4 洛阳王越传功</strong> 后贯通。
        </div>
      `;
      mGrid.appendChild(lockedBox);
      content.appendChild(mGrid);
    } else if (activeTab === 'equipment') {
      ch.equipment = ch.equipment || { weapon: null, armor: null, accessory: null };
      const slotNames = { weapon: '兵器槽', armor: '护甲槽', accessory: '饰品槽' };
      const slotsRow = document.createElement('div');
      slotsRow.className = 'equip-slot-row';

      ['weapon', 'armor', 'accessory'].forEach(slot => {
        const eqId = ch.equipment[slot];
        const eqItem = eqId ? window.HanMo.EQUIPMENT[eqId] : null;
        const box = document.createElement('div');
        box.className = 'equip-slot-box';
        box.innerHTML = `
          <div style="color:#a89a84;font-size:11px;margin-bottom:4px">${slotNames[slot]}</div>
          ${eqItem
            ? `<strong class="tier-${eqItem.tier}">${eqItem.name}</strong><div style="color:#85e6b5;font-size:11px;margin:3px 0">${eqItem.bonusText}</div>`
            : `<span style="color:#6e6253">（空槽）</span>`}
        `;
        if (eqItem) {
          const unBtn = document.createElement('button');
          unBtn.className = 'mini-btn';
          unBtn.textContent = '卸下入囊';
          unBtn.onclick = () => {
            gameState.inventory.push(eqId);
            ch.equipment[slot] = null;
            window.HanMo.Audio.click();
            window.HanMo.saveGame(true);
            renderCultivation(gameState);
          };
          box.appendChild(unBtn);
        }
        slotsRow.appendChild(box);
      });
      content.appendChild(slotsRow);

      // 行囊内待穿戴装备
      const bagTitle = document.createElement('div');
      bagTitle.style.cssText = 'font-size:12px;color:#d4af6a;margin-bottom:6px;font-weight:bold';
      bagTitle.textContent = `队伍行囊（${gameState.inventory.length} 件待穿戴，可在客栈货郎或广宗军需处购置）`;
      content.appendChild(bagTitle);

      if (gameState.inventory.length === 0) {
        const empty = document.createElement('div');
        empty.style.cssText = 'font-size:12px;color:#8c7f6c;padding:8px;background:#16120f;border-radius:4px';
        empty.textContent = '行囊空空如也——去客栈找【燕赵货郎】或去广宗大营找【北军军需官】挑几件神兵护甲吧！';
        content.appendChild(empty);
      } else {
        const grid = document.createElement('div');
        grid.className = 'card-grid-2';
        gameState.inventory.forEach((eqId, idx) => {
          const item = window.HanMo.EQUIPMENT[eqId];
          if (!item) return;
          const card = document.createElement('div');
          card.className = 'info-item-card';
          card.innerHTML = `
            <div class="info-item-head">
              <strong class="tier-${item.tier}">${item.name}</strong>
              <span class="flag-badge">${slotNames[item.slot]}</span>
            </div>
            <div style="color:#85e6b5;font-size:11px">${item.bonusText}</div>
            <div style="color:#b8aa95">${item.desc}</div>
          `;
          const wearBtn = document.createElement('button');
          wearBtn.className = 'mini-btn upgrade';
          wearBtn.style.alignSelf = 'flex-start';
          wearBtn.textContent = `给${ch.name}穿戴`;
          wearBtn.onclick = () => {
            const oldEq = ch.equipment[item.slot];
            gameState.inventory.splice(idx, 1);
            if (oldEq) gameState.inventory.push(oldEq);
            ch.equipment[item.slot] = eqId;
            window.HanMo.Audio.arrayActivate();
            window.HanMo.showToast(`${ch.name} 已穿戴【${item.name}】！`);
            window.HanMo.saveGame(true);
            renderCultivation(gameState);
          };
          card.appendChild(wearBtn);
          grid.appendChild(card);
        });
        content.appendChild(grid);
      }

      // 人物列传与羁绊面板
      const bondDiv = document.createElement('div');
      bondDiv.className = 'bond-card';
      const bondActive = ch.bond && (ch.affinity || 0) >= ch.bond.threshold;
      bondDiv.innerHTML = `
        <strong style="color:#f0c76e">人物列传 · ${ch.name}（${ch.personality || '乱世游侠'}）</strong>
        <div style="color:#d4c5ad;margin:4px 0">${ch.bio || ''}</div>
        <div style="color:${bondActive ? '#7ef0b5' : '#e4ba63'}">
          羁绊值：<strong>${ch.affinity || 0}</strong> · 专属羁绊【${ch.bond ? ch.bond.name : '无'}】：${ch.bond ? ch.bond.desc : ''}（${bondActive ? '✓ 已生效' : '并肩作战或完成事件可提升'}）
        </div>
      `;
      content.appendChild(bondDiv);
    }
  }

  // ================= 九州行脚大地图 =================
  function openWorldMap(gameState, onTravel) {
    const body = document.getElementById('worldmap-body');
    body.innerHTML = '';

    const order = ['zhuojun_inn', 'changshan_village', 'guangzong_camp'];
    const seasonRank = { T0: 0, T1: 1, T2: 2, T3: 3, T4: 4, T5: 5, T6: 6, T7: 7 };
    const curRank = seasonRank[gameState.currentSeason] || 0;

    for (const mapId of order) {
      const m = window.HanMo.MAPS[mapId];
      const unlocked = curRank >= (seasonRank[m.unlockSeason] || 0);
      const isHere = gameState.currentMapId === mapId;

      const card = document.createElement('div');
      card.className = 'map-node-card' + (isHere ? ' current' : '') + (!unlocked ? ' locked' : '');
      card.innerHTML = `
        <div>
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px">
            <h3>${m.region}</h3>
            <span class="flag-badge ${unlocked ? 'done' : ''}">${isHere ? '当前所在' : unlocked ? '可前往' : m.unlockSeason + ' 解锁'}</span>
          </div>
          <div style="font-size:12px;color:#ffe2a6;margin-bottom:4px">${m.name}</div>
          <p>${m.desc}</p>
        </div>
      `;

      const btn = document.createElement('button');
      btn.className = isHere ? 'hud-btn' : 'primary-btn';
      btn.disabled = !unlocked || isHere;
      btn.textContent = isHere ? '已在此地' : unlocked ? '策马前往 ▸' : `需推进至 ${m.unlockSeason}`;
      btn.onclick = () => {
        document.getElementById('worldmap-modal').classList.add('hidden');
        if (onTravel) onTravel(mapId);
      };
      card.appendChild(btn);
      body.appendChild(card);
    }

    // 远期州郡预告卡片
    const teasers = [
      { region: '豫州·颍川 / 陈留', season: 'T2（184夏）', desc: '典韦逐虎过涧、白衣徐庶击剑、医圣华佗疫区开启奇经八脉。' },
      { region: '司隶·洛阳皇城', season: 'T4（189夏）', desc: '王越武馆史阿正式入队、十常侍宫变、曹操刺董出逃。' },
      { region: '司隶·长安与郿坞', season: 'T7（192春）', desc: '连环计终局决战、大牢救蔡邕父女、高顺隐藏劝义线。' }
    ];
    for (const t of teasers) {
      const card = document.createElement('div');
      card.className = 'map-node-card locked';
      card.innerHTML = `
        <div>
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px">
            <h3>${t.region}</h3>
            <span class="flag-badge">${t.season}</span>
          </div>
          <p>${t.desc}</p>
        </div>
        <button class="hud-btn" disabled>后续章节开放</button>
      `;
      body.appendChild(card);
    }

    document.getElementById('worldmap-modal').classList.remove('hidden');
  }

  // ================= 行商 / 军需商铺 =================
  function openShop(shopId, gameState) {
    const shop = window.HanMo.SHOPS[shopId];
    if (!shop) return;
    document.getElementById('shop-title').textContent = shop.title;
    renderShop(shop, gameState);
    document.getElementById('shop-modal').classList.remove('hidden');
  }

  function isEquipOwnedAnywhere(eqId, gameState) {
    if (gameState.inventory.includes(eqId)) return true;
    return gameState.party.some(c => c.equipment && Object.values(c.equipment).includes(eqId));
  }

  function renderShop(shop, gameState) {
    document.getElementById('shop-silver').textContent = gameState.silver;
    const body = document.getElementById('shop-body');
    body.innerHTML = '';

    const grid = document.createElement('div');
    grid.className = 'card-grid-2';

    for (const entry of shop.items) {
      const card = document.createElement('div');
      card.className = 'info-item-card';

      if (entry.type === 'consumable') {
        card.innerHTML = `
          <div class="info-item-head">
            <strong style="color:#7ee3ad">${entry.name}</strong>
            <span class="flag-badge">银钱 ${entry.price}</span>
          </div>
          <div style="color:#c9bba4">${entry.desc}</div>
        `;
        const buyBtn = document.createElement('button');
        buyBtn.className = 'mini-btn upgrade';
        buyBtn.style.alignSelf = 'flex-start';
        buyBtn.textContent = `购入并立刻使用 (${entry.price} 银钱)`;
        buyBtn.onclick = () => {
          if (gameState.silver < entry.price) {
            window.HanMo.showToast('银钱不足！多打战斗或探索机关可赚取银钱');
            return;
          }
          gameState.silver -= entry.price;
          if (entry.expGain) gameState.exp += entry.expGain;
          if (entry.artBonus) {
            const mc = gameState.party.find(c => c.id === 'protagonist');
            if (mc && mc.arts) {
              for (const [k, v] of Object.entries(entry.artBonus)) mc.arts[k] = (mc.arts[k] || 0) + v;
            }
          }
          window.HanMo.Audio.levelUp();
          window.HanMo.showToast(`购入【${entry.name}】！修为 +${entry.expGain}`);
          window.HanMo.updateHUD();
          window.HanMo.saveGame(true);
          renderShop(shop, gameState);
        };
        card.appendChild(buyBtn);
      } else {
        const eq = window.HanMo.EQUIPMENT[entry.id];
        if (!eq) continue;
        const owned = isEquipOwnedAnywhere(eq.id, gameState);
        card.innerHTML = `
          <div class="info-item-head">
            <strong class="tier-${eq.tier}">${eq.name}</strong>
            <span class="flag-badge ${owned ? 'done' : ''}">${owned ? '已拥有' : '银钱 ' + eq.price}</span>
          </div>
          <div style="color:#85e6b5;font-size:11px">${eq.bonusText}</div>
          <div style="color:#c9bba4">${eq.desc}</div>
        `;
        const buyBtn = document.createElement('button');
        buyBtn.className = 'mini-btn upgrade';
        buyBtn.style.alignSelf = 'flex-start';
        buyBtn.disabled = owned;
        buyBtn.textContent = owned ? '行囊/队员已持有' : `购入行囊 (${eq.price} 银钱)`;
        buyBtn.onclick = () => {
          if (gameState.silver < eq.price) {
            window.HanMo.showToast('银钱不足！');
            return;
          }
          gameState.silver -= eq.price;
          gameState.inventory.push(eq.id);
          window.HanMo.Audio.arrayActivate();
          window.HanMo.showToast(`购得【${eq.name}】！请按 [C] 打开【装备与羁绊】穿戴`);
          window.HanMo.updateHUD();
          window.HanMo.saveGame(true);
          renderShop(shop, gameState);
        };
        card.appendChild(buyBtn);
      }
      grid.appendChild(card);
    }
    body.appendChild(grid);
  }

  // ================= 山河志 =================
  function openChronicle(gameState) {
    renderChronicle(gameState);
    document.getElementById('chronicle-modal').classList.remove('hidden');
  }

  function renderChronicle(gameState) {
    document.querySelectorAll('#chronicle-tabs .tab-btn').forEach(btn => {
      btn.classList.toggle('active', btn.dataset.ctab === activeChronicleTab);
      btn.onclick = () => {
        window.HanMo.Audio.click();
        activeChronicleTab = btn.dataset.ctab;
        renderChronicle(gameState);
      };
    });

    const body = document.getElementById('chronicle-body');
    body.innerHTML = '';

    if (activeChronicleTab === 'timeline') {
      for (const item of window.HanMo.TIMELINE) {
        const isCurrent = item.id === gameState.currentSeason;
        const row = document.createElement('div');
        row.className = 'timeline-row' + (isCurrent ? ' current' : '');
        row.innerHTML = `
          <div>
            <strong style="color:#f0c76e">${item.id} · ${item.era}（${item.year}） — ${item.title}</strong>
            <div style="color:#c4b69f;margin-top:3px">${item.summary}</div>
            <div style="color:#8fa69b;font-size:11px;margin-top:2px">据点：${item.regions.join(' / ')}</div>
          </div>
          <div style="white-space:nowrap;color:${isCurrent ? '#6bf0b4' : '#7d7060'};font-weight:bold">
            ${isCurrent ? '▶ 当前时节' : item.id === 'T0' && gameState.currentSeason === 'T1' ? '✓ 已历经' : '后续章节'}
          </div>
        `;
        body.appendChild(row);
      }
    } else if (activeChronicleTab === 'roster') {
      const grid = document.createElement('div');
      grid.className = 'card-grid-2';
      for (const r of window.HanMo.ROSTER_ARCHIVE) {
        const inParty = gameState.party.some(c => r.name.includes(c.name));
        const card = document.createElement('div');
        card.className = 'info-item-card' + (inParty ? ' equipped' : '');
        card.innerHTML = `
          <div class="info-item-head">
            <strong style="color:#f0c76e">${r.name}</strong>
            <span class="flag-badge ${inParty ? 'done' : ''}">${inParty ? '✓ 已在队中' : r.type}</span>
          </div>
          <div style="color:#8ce0ff;font-size:11px">登场/招募时机：${r.window}</div>
          <div style="color:#d4b374;font-size:11px">九宫格定位：${r.role}</div>
          <div style="color:#b8aa95">${r.note}</div>
        `;
        grid.appendChild(card);
      }
      body.appendChild(grid);
    } else if (activeChronicleTab === 'flags') {
      for (const f of window.HanMo.WORLD_FLAGS_META) {
        const triggered = !!gameState.worldFlags[f.key];
        const row = document.createElement('div');
        row.className = 'timeline-row';
        row.innerHTML = `
          <div>
            <span class="flag-badge ${triggered ? 'done' : ''}">${f.key}</span>
            <strong style="margin-left:8px;color:${triggered ? '#7ef0b5' : '#e0d2ba'}">${f.label}</strong>
            <div style="color:#b8aa95;margin-top:4px">${f.desc}</div>
          </div>
          <div style="white-space:nowrap;color:${triggered ? '#7ef0b5' : '#807465'}">
            ${triggered ? '✓ 已记录' : `[${f.season}] 未触发`}
          </div>
        `;
        body.appendChild(row);
      }
    }
  }

  return { openCultivation, openChronicle, openWorldMap, openShop };
})();
