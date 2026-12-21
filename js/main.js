window.HanMo = window.HanMo || {};

// v2.2 主控引擎：水墨标题页、本地自动存档、打字机神态对话、九州多地图切换、T0 序章 + T1 第一幕（赵云/墨衡/周仓跨幕回响/卢植/关张切磋/张梁终战）完整闭环
(function () {
  const SAVE_KEY = 'hanmo_youxia_save_v2';

  function clone(obj) {
    return JSON.parse(JSON.stringify(obj));
  }

  function createFreshState() {
    return {
      version: 2,
      currentSeason: 'T0',
      currentMapId: 'zhuojun_inn',
      t0Stage: 0, // 0:见师姐 -> 1:暗桩战 -> 2:见史阿 -> 3:玄符Boss -> 4:T0完结
      t1Stage: 0, // 0:初入184春赴常山/广宗 -> 1:卢植授命/张梁现身 -> 2:T1完结
      exp: 30,
      silver: 40,
      party: [
        clone(window.HanMo.CHARACTER_TEMPLATES.protagonist),
        clone(window.HanMo.CHARACTER_TEMPLATES.su_qingyi)
      ],
      unlockedSkills: ['basic_sword', 'basic_needle', 'pierce_cloud', 'qingxin_heal'],
      skillLevels: { basic_sword: 1, basic_needle: 1, pierce_cloud: 1, qingxin_heal: 1 },
      unlockedNeigong: ['daoyin_basic'],
      unlockedFormations: ['liangyi', 'fengshi'],
      inventory: [],
      worldFlags: {},
      openedChests: {},
      playerPos: { x: 11 * 40 + 20, y: 6 * 40 + 20, walkFrame: 0, animTimer: 0 }
    };
  }

  let gameState = createFreshState();
  let inTitleScreen = true;

  window.HanMo.getPartyMember = function (id) {
    return gameState.party.find(c => c.id === id);
  };

  window.HanMo.showToast = function (msg) {
    const container = document.getElementById('toast-container');
    const existing = Array.from(container.children).find(el => el.textContent === msg);
    if (existing) existing.remove();
    const div = document.createElement('div');
    div.className = 'toast';
    div.textContent = msg;
    container.appendChild(div);
    setTimeout(() => div.remove(), 2800);
  };

  window.HanMo.saveGame = function (silent) {
    if (inTitleScreen) return;
    try {
      localStorage.setItem(SAVE_KEY, JSON.stringify(gameState));
      if (!silent) {
        window.HanMo.Audio.click();
        window.HanMo.showToast('进度已保存至本地存档！');
      }
    } catch (e) {
      if (!silent) window.HanMo.showToast('当前浏览器环境暂不支持本地存档');
    }
  };

  function loadSavedGame() {
    try {
      const raw = localStorage.getItem(SAVE_KEY);
      if (!raw) return null;
      const parsed = JSON.parse(raw);
      if (!parsed || !parsed.party || !parsed.currentSeason) return null;
      // 兼容性自检，防止跨版本读档缺字段
      parsed.currentMapId = parsed.currentMapId || 'zhuojun_inn';
      parsed.skillLevels = parsed.skillLevels || {};
      parsed.inventory = parsed.inventory || [];
      parsed.worldFlags = parsed.worldFlags || {};
      parsed.openedChests = parsed.openedChests || {};
      for (const ch of parsed.party) {
        ch.equipment = ch.equipment || { weapon: null, armor: null, accessory: null };
        if (typeof ch.affinity !== 'number') ch.affinity = 30;
      }
      return parsed;
    } catch (e) {
      return null;
    }
  }

  function getQuestTrackerText() {
    if (gameState.currentSeason === 'T0') {
      const mapT0 = {
        0: '主线：与客栈内师姐【苏清漪】商议洛阳密信',
        1: '主线：走出客栈查探官道上的【黄巾暗桩】',
        2: '主线：与王越亲传【史阿】会合商议破敌',
        3: '主线：联手史阿，迎战暗使【玄符道人】',
        4: '序章完结！与苏清漪交谈踏入 T1（184春·黄巾初起）'
      };
      return mapT0[gameState.t0Stage] || '';
    }
    if (gameState.t1Stage === 0) {
      if (!gameState.worldFlags.FLAG_T1_ZHAOYUN_JOINED) return '主线：赴【常山真定村】助青年赵云护村（按 M 开行脚图）';
      return '主线：赴【广宗北军大营】拜见北中郎将卢植';
    }
    if (gameState.t1Stage === 1) {
      if (!gameState.worldFlags.FLAG_T1_MOHENG_JOINED) return '主线：在广宗大营助【墨衡】守粮，随后夜破张梁';
      return '主线：备齐四人阵法与装备，决战【人公将军·张梁】！';
    }
    return '第一幕 T1 完结！可切磋关张/演武修炼，或点卢植预览 T2 颍川篇';
  }

  window.HanMo.updateHUD = function () {
    const seasonInfo = window.HanMo.TIMELINE.find(t => t.id === gameState.currentSeason);
    const mapCfg = window.HanMo.MAPS[gameState.currentMapId] || window.HanMo.MAPS.zhuojun_inn;
    document.getElementById('hud-season').textContent = seasonInfo ? `${seasonInfo.id} · ${seasonInfo.era}` : gameState.currentSeason;
    document.getElementById('hud-location').textContent = mapCfg.name;
    document.getElementById('hud-exp').textContent = gameState.exp;
    document.getElementById('hud-silver').textContent = gameState.silver;
    document.getElementById('hud-quest').textContent = getQuestTrackerText();

    // 右下角小队状态简览
    const mini = document.getElementById('party-mini-hud');
    if (mini) {
      mini.innerHTML = gameState.party.map(c => {
        const st = window.HanMo.computeUnitStats(c);
        return `<div class="party-mini-chip"><span>${c.name}</span> 血${st.hp}</div>`;
      }).join('');
    }
  };

  function travelToMap(mapId) {
    const cfg = window.HanMo.MAPS[mapId];
    if (!cfg) return;
    gameState.currentMapId = mapId;
    gameState.playerPos.x = cfg.spawn.x * 40 + 20;
    gameState.playerPos.y = cfg.spawn.y * 40 + 20;
    walkTarget = null;
    window.HanMo.Audio.arrayActivate();
    window.HanMo.updateHUD();
    window.HanMo.saveGame(true);
    window.HanMo.showToast(`已抵达【${cfg.name}】`);
  }

  // ================= 打字机神态对话引擎 =================
  let activeDialogue = null;
  let typeTimer = null;

  function startDialogue(steps, onFinish) {
    activeDialogue = { steps, idx: 0, onFinish, typingDone: false, fullText: '' };
    document.getElementById('dialogue-overlay').classList.remove('hidden');
    renderDialogueStep();
  }

  function renderDialogueStep() {
    if (!activeDialogue) return;
    const step = activeDialogue.steps[activeDialogue.idx];
    if (!step) { closeDialogue(); return; }

    document.getElementById('dlg-name').textContent = step.name;
    document.getElementById('dlg-title').textContent = step.title || '';

    const moodEl = document.getElementById('dlg-mood');
    if (step.mood) {
      moodEl.textContent = step.mood;
      moodEl.classList.remove('hidden');
    } else {
      moodEl.classList.add('hidden');
    }

    const portraitBox = document.getElementById('dlg-portrait');
    if (step.palette) {
      const url = window.HanMo.PixelRenderer.createMiniSpriteDataURL(step.palette, !!step.isBoss, step.spriteStyle);
      portraitBox.innerHTML = `<img src="${url}" width="76" height="76" style="image-rendering:pixelated" />`;
    } else {
      portraitBox.textContent = step.name.slice(0, 1);
    }

    const textEl = document.getElementById('dlg-text');
    const choicesBox = document.getElementById('dlg-choices');
    const cont = document.getElementById('dlg-continue');
    choicesBox.innerHTML = '';
    cont.classList.add('hidden');

    clearInterval(typeTimer);
    activeDialogue.fullText = step.text;
    activeDialogue.typingDone = false;
    textEl.textContent = '';

    let pos = 0;
    typeTimer = setInterval(() => {
      pos += 2;
      if (pos >= step.text.length) {
        finishTypingCurrentStep();
      } else {
        textEl.textContent = step.text.slice(0, pos);
      }
    }, 22);
  }

  function finishTypingCurrentStep() {
    if (!activeDialogue) return;
    clearInterval(typeTimer);
    const step = activeDialogue.steps[activeDialogue.idx];
    document.getElementById('dlg-text').textContent = activeDialogue.fullText;
    activeDialogue.typingDone = true;

    const choicesBox = document.getElementById('dlg-choices');
    const cont = document.getElementById('dlg-continue');
    if (step && step.choices && step.choices.length > 0) {
      cont.classList.add('hidden');
      choicesBox.innerHTML = '';
      for (const ch of step.choices) {
        const btn = document.createElement('button');
        btn.className = 'choice-btn';
        btn.textContent = ch.label;
        btn.onclick = () => {
          window.HanMo.Audio.click();
          closeDialogue(true);
          if (ch.action) ch.action();
        };
        choicesBox.appendChild(btn);
      }
    } else {
      cont.classList.remove('hidden');
    }
  }

  function advanceDialogue() {
    if (!activeDialogue) return;
    if (!activeDialogue.typingDone) {
      finishTypingCurrentStep();
      return;
    }
    const step = activeDialogue.steps[activeDialogue.idx];
    if (step && step.choices && step.choices.length > 0) return;
    window.HanMo.Audio.click();
    activeDialogue.idx += 1;
    if (activeDialogue.idx >= activeDialogue.steps.length) closeDialogue();
    else renderDialogueStep();
  }

  function closeDialogue(skipOnFinish) {
    clearInterval(typeTimer);
    const cb = activeDialogue && !skipOnFinish ? activeDialogue.onFinish : null;
    activeDialogue = null;
    document.getElementById('dialogue-overlay').classList.add('hidden');
    if (cb) cb();
  }

  // 结算战后奖励 + 实战兵器/奇艺自然成长 + 羁绊提升 + 自动存档
  function applyRewards(enc, growthReport) {
    const r = enc.rewards || {};
    if (r.exp) gameState.exp += r.exp;
    if (r.silver) gameState.silver += r.silver;
    if (r.unlockSkill && !gameState.unlockedSkills.includes(r.unlockSkill)) {
      gameState.unlockedSkills.push(r.unlockSkill);
      gameState.skillLevels[r.unlockSkill] = 1;
      const skObj = window.HanMo.SKILLS[r.unlockSkill];
      const preferredId = skObj && skObj.weaponType === 'medical'
        ? 'su_qingyi'
        : skObj && skObj.weaponType === 'spear'
          ? 'zhao_yun'
          : 'protagonist';
      const targetChar = gameState.party.find(c => c.id === preferredId) || gameState.party[0];
      if (targetChar && targetChar.equippedSkills.length < 4 && !targetChar.equippedSkills.includes(r.unlockSkill)) {
        targetChar.equippedSkills.push(r.unlockSkill);
      }
    }
    if (r.unlockNeigong && !gameState.unlockedNeigong.includes(r.unlockNeigong)) {
      gameState.unlockedNeigong.push(r.unlockNeigong);
    }
    if (r.unlockFormation && !gameState.unlockedFormations.includes(r.unlockFormation)) {
      gameState.unlockedFormations.push(r.unlockFormation);
    }
    if (r.dropEquip && window.HanMo.EQUIPMENT[r.dropEquip]) {
      gameState.inventory.push(r.dropEquip);
    }

    // 实战造诣自然成长 & 队伍并肩羁绊提升
    if (growthReport && growthReport.length > 0) {
      for (const g of growthReport) {
        const ch = gameState.party.find(c => c.id === g.charId);
        if (!ch) continue;
        if (['sword', 'blade', 'spear', 'fist', 'dart'].includes(g.cat)) {
          ch.weapons[g.cat] = (ch.weapons[g.cat] || 0) + 1;
        } else if (['medical', 'poison', 'mechanism', 'formation'].includes(g.cat)) {
          ch.arts[g.cat] = (ch.arts[g.cat] || 0) + 1;
        }
      }
    }
    for (const ch of gameState.party) {
      ch.affinity = Math.min(100, (ch.affinity || 0) + 3);
    }

    window.HanMo.updateHUD();
    window.HanMo.saveGame(true);
  }

  function showIntermission(era, title, text, onDone) {
    document.getElementById('inter-era').textContent = era;
    document.getElementById('inter-title').textContent = title;
    document.getElementById('inter-text').textContent = text;
    document.getElementById('intermission-overlay').classList.remove('hidden');
    document.getElementById('btn-inter-continue').onclick = () => {
      window.HanMo.Audio.arrayActivate();
      document.getElementById('intermission-overlay').classList.add('hidden');
      if (onDone) onDone();
    };
  }

  function openSeasonAdvanceModal() {
    const flagsHit = Object.keys(gameState.worldFlags).filter(k => gameState.worldFlags[k]);
    const titleEl = document.getElementById('season-advance-title');
    const descEl = document.getElementById('season-advance-desc');
    const warnEl = document.getElementById('season-advance-warning');
    const confirmBtn = document.getElementById('btn-confirm-advance');

    if (gameState.currentSeason === 'T0') {
      titleEl.textContent = '时节将变 · 甲子春雷动';
      descEl.innerHTML = `你已圆满完成序章 <strong>T0（光和六年·冬 · 剑鸣燕赵）</strong>！<br/>本季已记录改命/关键标记：<strong>${flagsHit.length}</strong> 条。`;
      warnEl.innerHTML = '<strong>提醒：</strong>推进至 <strong>T1（184春·黄巾初起）</strong> 后，史阿将按约先行返回洛阳禀报王越，正式开启<strong>【九州行脚图】</strong>，开放<strong>常山真定村（赵云）</strong>与<strong>广宗北军大营（墨衡 / 卢植 / 周仓 / 张梁）</strong>！';
      confirmBtn.textContent = '步入 T1 · 中平元年·春 ▸';
      confirmBtn.onclick = () => {
        document.getElementById('season-advance-modal').classList.add('hidden');
        transitionT0ToT1();
      };
    } else {
      titleEl.textContent = '第一幕完结 · 中原烽火待续';
      descEl.innerHTML = `你已击败人公将军张梁，圆满打通 <strong>T0 序章 + T1 第一幕（黄巾初起）</strong>！<br/>当前累计记录改命标记：<strong>${flagsHit.length}</strong> 条。`;
      warnEl.innerHTML = '<strong>下一幕预告（T2 · 中平元年夏 · 颍川风云）</strong>：南下颍川与陈留己吾山林，结识山林游侠<strong>典韦</strong>、白衣剑客<strong>徐庶</strong>与医圣<strong>华佗</strong>（开启奇经八脉）！当前可留在本季继续切磋关张、精进武学重数或演武试阵。';
      confirmBtn.textContent = '保存功绩 · 静候 T2';
      confirmBtn.onclick = () => {
        document.getElementById('season-advance-modal').classList.add('hidden');
        window.HanMo.saveGame(false);
      };
    }
    document.getElementById('season-advance-modal').classList.remove('hidden');
  }

  // 正式执行 T0 → T1 跨幕演进（史阿暂别回洛阳并归还其穿戴装备，解锁常山与广宗大地图！）
  function transitionT0ToT1() {
    gameState.currentSeason = 'T1';
    gameState.t1Stage = 0;
    const shia = gameState.party.find(c => c.id === 'shi_a');
    if (shia && shia.equipment) {
      ['weapon', 'armor', 'accessory'].forEach(slot => {
        if (shia.equipment[slot]) {
          gameState.inventory.push(shia.equipment[slot]);
          shia.equipment[slot] = null;
        }
      });
    }
    gameState.party = gameState.party.filter(c => c.id !== 'shi_a');

    showIntermission(
      '中平元年 · 春（公元 184 年）',
      '第一幕 · 黄巾初起',
      '光和七年二月，巨鹿张角祭天起事，改元中平，三十六方黄巾一时俱起，旬日之间天下震动。\n\n' +
      '史阿星夜赶回洛阳向师伯王越禀报马元义逆谋，临别与你约于洛阳再会。\n' +
      '而幽州常山与冀州广宗已是烽烟四起——北中郎将卢植率北军主力围剿张角，常山村落更遭黄巾流寇劫掠。\n\n' +
      '【九州行脚图】已开启！你与师姐苏清漪策马南下常山，乱世群雄的画卷就此展开……',
      () => {
        travelToMap('changshan_village');
        window.HanMo.showToast('已进入【T1 · 184春】！走近村口长枪青年【赵云】，或按 M 随时切换三处据点！');
      }
    );
  }

  // ================= 全 NPC 与机关交互剧本（T0 + T1 完整人物塑造） =================
  function interactWithNpc(npc) {
    if (!npc) return;
    window.HanMo.Audio.click();

    const pPal = window.HanMo.CHARACTER_TEMPLATES.protagonist.palette;
    const suPal = window.HanMo.CHARACTER_TEMPLATES.su_qingyi.palette;
    const shiaPal = window.HanMo.CHARACTER_TEMPLATES.shi_a.palette;
    const zyPal = window.HanMo.CHARACTER_TEMPLATES.zhao_yun.palette;
    const mhPal = window.HanMo.CHARACTER_TEMPLATES.mo_heng.palette;

    // 路碑 → 九州行脚图
    if (npc.isSign) {
      window.HanMo.CultivationUI.openWorldMap(gameState, travelToMap);
      return;
    }

    // 商铺与军需
    if (npc.id === 'inn_merchant') {
      window.HanMo.CultivationUI.openShop('inn_shop', gameState);
      return;
    }
    if (npc.id === 'camp_quartermaster') {
      window.HanMo.CultivationUI.openShop('camp_shop', gameState);
      return;
    }

    // 机关宝箱交互
    if (npc.isChest) {
      if (npc.id === 'chest_sword') {
        gameState.openedChests[npc.id] = true;
        gameState.exp += 50;
        gameState.silver += 30;
        const mc = gameState.party.find(c => c.id === 'protagonist');
        if (mc && mc.arts) mc.arts.mechanism = (mc.arts.mechanism || 0) + 4;
        if (!gameState.unlockedSkills.includes('acupoint_strike')) {
          gameState.unlockedSkills.push('acupoint_strike');
          gameState.skillLevels.acupoint_strike = 1;
          const su = gameState.party.find(c => c.id === 'su_qingyi');
          if (su && su.equippedSkills.length < 4) su.equippedSkills.push('acupoint_strike');
        }
        window.HanMo.Audio.levelUp();
        window.HanMo.updateHUD();
        window.HanMo.saveGame(true);
        window.HanMo.showToast('【机关检定成功】破解行囊暗锁（机关+4）：苏清漪领悟【寒霜点穴指】，修为+50！');
      } else if (npc.id === 'chest_waterwheel') {
        gameState.openedChests[npc.id] = true;
        gameState.exp += 60;
        gameState.silver += 55;
        const mc = gameState.party.find(c => c.id === 'protagonist');
        if (mc && mc.arts) mc.arts.mechanism = (mc.arts.mechanism || 0) + 5;
        window.HanMo.Audio.levelUp();
        window.HanMo.updateHUD();
        window.HanMo.saveGame(true);
        window.HanMo.showToast('【机关检定成功】修好常山溪畔水车（林昭机关+5）：乡民酬谢修为+60、银钱+55！');
      }
      return;
    }

    // ==================== T0 序章 NPC ====================
    if (npc.id === 'su_qingyi') {
      if (gameState.t0Stage === 0) {
        startDialogue([
          { name: '苏清漪', title: '同门师姐', mood: '忧虑', palette: suPal, spriteStyle: 'maiden', text: '师弟，师父临走前留下的洛阳密信我又细看了一遍——信中嘱咐，若腊月前他未回山，便让我们北上涿郡寻师伯「王越」门下故交。' },
          { name: '林昭', title: '游侠剑客传人', mood: '沉思', palette: pPal, spriteStyle: 'swordsman', text: '这一路北上，四处都在暗传巨鹿张角「苍天已死，黄天当立」。师父向来淡泊名利，此番失踪恐怕卷进了洛阳朝堂与太平道的暗涌。' },
          { name: '苏清漪', title: '同门师姐', mood: '警觉', palette: suPal, spriteStyle: 'maiden', text: '嘘……别动，你听客栈门外雪地里的脚步声！方才我进门就瞥见几个缠黄巾的生面孔盯住了咱们的剑匣，怕是冲着洛阳密信来的！' },
          { name: '苏清漪', title: '同门师姐', mood: '坚定', palette: suPal, spriteStyle: 'maiden', text: '走吧师弟，去门外会会他们！顺手也可以翻一下墙角那只机簧行囊箱，找找师父留下的点穴手札。' }
        ], () => {
          gameState.t0Stage = 1;
          window.HanMo.updateHUD();
          window.HanMo.saveGame(true);
          window.HanMo.showToast('主线更新：走出醉雪客栈查探【黄巾暗桩】（可先找货郎或开墙角宝箱）');
        });
      } else if (gameState.t0Stage === 4) {
        startDialogue([
          { name: '苏清漪', title: '同门师姐', mood: '肃然', palette: suPal, spriteStyle: 'maiden', text: '玄符道人已伏诛，史阿师兄也连夜赶回洛阳禀报王越师伯。密令上说「甲子年春二月，三十六方齐举」……师弟，咱们立刻动身踏入中平元年春吗？', choices: [
            { label: '【推进主线】踏入 T1（184春·黄巾初起：常山与广宗）', action: () => openSeasonAdvanceModal() },
            { label: '暂留涿郡再切磋游方道人、买点装备', action: () => {} }
          ]}
        ]);
      } else {
        startDialogue([
          { name: '苏清漪', title: '同门师姐', mood: '关切', palette: suPal, spriteStyle: 'maiden', text: '外头风雪正紧，记得按 [C] 打开【武学行囊】精进招式重数或点亮经脉，也可以跟【燕赵货郎】买几件称手兵器再战。' }
        ]);
      }
      return;
    }

    if (npc.id === 'innkeeper') {
      if (gameState.currentSeason === 'T0') {
        startDialogue([
          { name: '老赵掌柜', title: '醉雪客栈东家', mood: '压低声音', palette: npc.palette, spriteStyle: 'armored', text: '客官喝碗热酒！今年这光和六年冬冷得邪乎，听说巨鹿那边太平道暗中串联，明年开春天下怕是要翻天喽……' },
          { name: '老赵掌柜', title: '醉雪客栈东家', mood: '赞叹', palette: npc.palette, spriteStyle: 'armored', text: '不过咱涿郡也不缺好汉！前两日集市上有个红脸长髯的河东大汉，跟卖草鞋的刘家后生、杀猪的张屠户结义喝酒，看着就不是凡人！' }
        ]);
      } else {
        startDialogue([
          { name: '老赵掌柜', title: '醉雪客栈东家', mood: '唏嘘', palette: npc.palette, spriteStyle: 'armored', text: '唉，果不其然真打起来了！涿郡那三位结义好汉（刘备、关羽、张飞）已经拉起义军去援救幽冀了——方才关、张二位大汉还在店外官道歇脚呢！' }
        ]);
      }
      return;
    }

    if (npc.id === 'daoist_wanderer') {
      if (gameState.worldFlags.FLAG_T0_WON_DAOIST_DUEL) {
        startDialogue([
          { name: '青衣游方道', title: '隐世奇人', mood: '欣慰', palette: npc.palette, spriteStyle: 'daoist', text: '小友硬破三才阵的风采令人难忘！记着：遇到带【⚓岿然不动】的重装前排时，震退掌推不动他们，须改用穿刺、毒术或破甲硬拆。' }
        ]);
      } else {
        startDialogue([
          { name: '青衣游方道', title: '隐世奇人', mood: '玩味', palette: npc.palette, spriteStyle: 'daoist', text: '贫道观小友步伐暗合燕赵剑脉。敢不敢凭真本事硬破贫道的【三才守阵】？若能胜出，贫道将压箱底的破阵秘技《惊鸿震退掌》与三才阵图相赠！', choices: [
            {
              label: '【支线奇遇】请道长赐教！（九宫格硬实力破阵）',
              action: () => {
                window.HanMo.BattleEngine.start('t0_daoist_duel', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
                  if (win) {
                    gameState.worldFlags.FLAG_T0_WON_DAOIST_DUEL = true;
                    const mc = gameState.party.find(c => c.id === 'protagonist');
                    if (mc && mc.arts) mc.arts.formation = (mc.arts.formation || 0) + 6;
                    applyRewards(enc, growth);
                    window.HanMo.showToast('奇遇达成（林昭阵法+6）！领悟【惊鸿震退掌】与【三才守阵】！');
                  }
                });
              }
            },
            { label: '容我先精进武学，稍后再来讨教', action: () => {} }
          ]}
        ]);
      }
      return;
    }

    if (npc.id === 'ambush_scout') {
      startDialogue([
        { name: '黄巾暗桩', title: '太平道眼线', mood: '凶狠', palette: npc.palette, spriteStyle: 'swordsman', text: '站住！奉马元义大人之命，携洛阳密信者格杀勿论！兄弟们，摆开【锋矢阵】拿下他们！' }
      ], () => {
        window.HanMo.BattleEngine.start('t0_ambush', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
          if (!win) return;
          applyRewards(enc, growth);
          startDialogue([
            { name: '黄巾流民兵', title: '被裹挟的冀州农夫', mood: '颤抖求饶', palette: npc.palette, spriteStyle: 'swordsman', text: '大侠饶命！小人是广宗那边逃荒来的庄稼汉，家破人亡才被强塞了黄巾充数……求大侠放小人回家看老娘一眼！', choices: [
              {
                label: '【仁心改命】放你归家，莫再助纣为虐（记录 FLAG_T0_SPARED_PEASANT，影响 T1 周仓！）',
                action: () => {
                  gameState.worldFlags.FLAG_T0_SPARED_PEASANT = true;
                  gameState.exp += 30;
                  gameState.t0Stage = 2;
                  window.HanMo.updateHUD();
                  window.HanMo.saveGame(true);
                  window.HanMo.showToast('已记录改命标记：FLAG_T0_SPARED_PEASANT（将于 T1 广宗产生回响）');
                  startDialogue([
                    { name: '史阿', title: '王越亲传弟子', mood: '赞许', palette: shiaPal, spriteStyle: 'swordsman', text: '（雪夜中一道红影凌空落地）好一套燕赵剑法，更有侠者仁心！前方那位可是师叔门下的林昭师弟？速来官道东侧一叙！' }
                  ]);
                }
              },
              {
                label: '【铁血守法】乱党岂能姑息，绑交官府（银钱 +55）',
                action: () => {
                  gameState.silver += 55;
                  gameState.t0Stage = 2;
                  window.HanMo.updateHUD();
                  window.HanMo.saveGame(true);
                  window.HanMo.showToast('获官府悬赏银钱 +55！官道东侧出现了一位红衣剑客【史阿】');
                }
              }
            ]}
          ]);
        });
      });
      return;
    }

    if (npc.id === 'shi_a') {
      if (gameState.t0Stage === 2) {
        startDialogue([
          { name: '史阿', title: '王越亲传弟子', mood: '肃穆', palette: shiaPal, spriteStyle: 'swordsman', text: '在下史阿，奉恩师王越之命在涿郡接应。你师父查到了太平道首领马元义潜入洛阳勾结中常侍的秘辛，才遭暗算失踪！' },
          { name: '史阿', title: '王越亲传弟子', mood: '凌厉', palette: shiaPal, spriteStyle: 'swordsman', text: '马元义的心腹「玄符道人」正率毒术死士杀来！此刻你我三人正好凑齐三才/锋矢阵眼——我暂且入队助你破阵！' }
        ], () => {
          if (!gameState.party.some(c => c.id === 'shi_a')) {
            gameState.party.push(clone(window.HanMo.CHARACTER_TEMPLATES.shi_a));
            if (!gameState.unlockedSkills.includes('wangyue_cross')) {
              gameState.unlockedSkills.push('wangyue_cross');
              gameState.skillLevels.wangyue_cross = 1;
            }
          }
          gameState.t0Stage = 3;
          window.HanMo.Audio.levelUp();
          window.HanMo.updateHUD();
          window.HanMo.saveGame(true);
          window.HanMo.showToast('王越亲传【史阿】临时助战入队！战前可点【一键入阵】激活锋矢阵！');
        });
      } else if (gameState.t0Stage === 3) {
        startDialogue([
          { name: '史阿', title: '王越亲传弟子', mood: '沉着', palette: shiaPal, spriteStyle: 'swordsman', text: '玄符道人就在东侧官道！他擅使毒雾与五雷蓄力，切记让苏姑娘备好【寒霜点穴指】打断其蓄力，并用【清心回春诀】解毒！' }
        ]);
      } else {
        startDialogue([
          { name: '史阿', title: '王越亲传弟子', mood: '抱拳', palette: shiaPal, spriteStyle: 'swordsman', text: '今日并肩破阵痛快之极！我须连夜返京向恩师禀报，来日洛阳城（T4）再与师弟把酒论剑！' }
        ]);
      }
      return;
    }

    if (npc.id === 'xuanfu_boss') {
      startDialogue([
        { name: '玄符道人', title: '太平道毒术暗使', mood: '阴笑', palette: npc.palette, spriteStyle: 'daoist', isBoss: true, text: '桀桀桀……王越门下竟也敢阻拦大贤良师甲子大业？且尝尝贫道的【五毒蚀骨符】与【太平五雷咒】！' },
        { name: '林昭', title: '游侠剑客传人', mood: '拔剑', palette: pPal, spriteStyle: 'swordsman', text: '装神弄鬼！师姐、史阿师兄，摆阵破他妖法！' }
      ], () => {
        window.HanMo.BattleEngine.start('t0_boss', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
          if (!win) return;
          applyRewards(enc, growth);
          gameState.worldFlags.FLAG_T0_HELPED_SHIA = true;
          gameState.t0Stage = 4;
          window.HanMo.updateHUD();
          window.HanMo.saveGame(true);
          startDialogue([
            { name: '史阿', title: '王越亲传弟子', mood: '震动', palette: shiaPal, spriteStyle: 'swordsman', text: '玄符道人怀中这封血书密令写着——「甲子年春二月，三十六方齐举」！黄巾大乱近在咫尺，我即刻赶回洛阳示警，师弟切记保重！' },
            { name: '苏清漪', title: '同门师姐', mood: '坚定', palette: suPal, spriteStyle: 'maiden', text: '师弟，既已摸清黄巾动向，我们这就启程奔赴常山与冀州前线吧！' }
          ], () => openSeasonAdvanceModal());
        });
      });
      return;
    }

    // ==================== T1（184春·黄巾初起）全新人物剧情 ====================
    if (npc.id === 't1_zhaoyun') {
      startDialogue([
        { name: '赵云（子龙）', title: '常山青年豪杰', mood: '英姿飒爽', palette: zyPal, spriteStyle: 'spearman', text: '二位少侠止步！前方正是黄巾劫粮先锋，他们烧杀抢掠无恶不作，乡亲们都躲在村后祠堂里——在下常山赵云，决不容贼子踏过此桥半步！' },
        { name: '林昭', title: '游侠剑客传人', mood: '豪迈', palette: pPal, spriteStyle: 'swordsman', text: '好一条常山好汉！在下林昭，这是家师姐苏清漪。救民水火义不容辞，子龙兄，我们与你并肩破贼！' }
      ], () => {
        const tempParty = [...gameState.party, clone(window.HanMo.CHARACTER_TEMPLATES.zhao_yun)];
        window.HanMo.BattleEngine.start('t1_changshan_raid', tempParty, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
          if (!win) return;
          if (!gameState.party.some(c => c.id === 'zhao_yun')) {
            const zy = clone(window.HanMo.CHARACTER_TEMPLATES.zhao_yun);
            gameState.party.push(zy);
            ['basic_spear', 'changshan_spear', 'dragon_counter'].forEach(sid => {
              if (!gameState.unlockedSkills.includes(sid)) {
                gameState.unlockedSkills.push(sid);
                gameState.skillLevels[sid] = 1;
              }
            });
          }
          gameState.worldFlags.FLAG_T1_ZHAOYUN_JOINED = true;
          applyRewards(enc, growth);
          startDialogue([
            { name: '赵云（子龙）', title: '常山青年豪杰', mood: '抱拳敬重', palette: zyPal, spriteStyle: 'spearman', text: '二位剑法精妙、配合默契，子龙佩服！如今贼寇虽退，然冀州广宗战火正烈，卢植将军正孤军围剿张角主力。' },
            { name: '赵云（子龙）', title: '常山青年豪杰', mood: '坚定', palette: zyPal, spriteStyle: 'spearman', text: '乡亲们已由乡勇安顿妥当。若不嫌弃，子龙愿携亮银龙胆枪随二位同赴广宗前线，共护冀州苍生！' }
          ], () => {
            window.HanMo.Audio.levelUp();
            window.HanMo.showToast('常山豪杰【赵云】正式常驻入队！已解锁枪术与上乘奇功【龙胆回马枪】！');
          });
        });
      });
      return;
    }

    if (npc.id === 't1_injured_elder') {
      if (gameState.worldFlags.FLAG_T1_HEALED_ELDER) {
        startDialogue([
          { name: '负伤老丈', title: '常山村乡老', mood: '感激', palette: npc.palette, spriteStyle: 'daoist', text: '多亏苏女侠妙手回春，老汉这把老骨头总算保住了！那只【百草青囊】还请姑娘好生佩戴，广宗那边听说妖道爱使毒雾呢！' }
        ]);
      } else {
        const su = gameState.party.find(c => c.id === 'su_qingyi');
        const suMed = su ? window.HanMo.computeUnitStats(su).arts.medical : 30;
        startDialogue([
          { name: '负伤老丈', title: '常山村乡老', mood: '痛苦', palette: npc.palette, spriteStyle: 'daoist', text: '咳咳……方才黄巾贼箭上淬了毒，老汉胸口发黑动弹不得……' },
          { name: '苏清漪', title: '同门师姐', mood: '凝重', palette: suPal, spriteStyle: 'maiden', text: `（检查箭伤）这毒与昨冬客栈暗桩同出一脉！好在我医术造诣已有 ${suMed} 点，容我以青囊银针为老丈逼毒！`, choices: [
            {
              label: `【医术检定】由苏清漪施针拔毒（当前医术 ${suMed} ≥ 25，必然成功！）`,
              action: () => {
                gameState.worldFlags.FLAG_T1_HEALED_ELDER = true;
                if (su) {
                  su.arts.medical = (su.arts.medical || 34) + 5;
                  su.affinity = Math.min(100, (su.affinity || 35) + 10);
                }
                gameState.inventory.push('herbal_pouch');
                gameState.exp += 45;
                window.HanMo.Audio.levelUp();
                window.HanMo.updateHUD();
                window.HanMo.saveGame(true);
                window.HanMo.showToast('救治成功！苏清漪医术+5、羁绊+10，获赠饰品【百草青囊】（按 C 穿戴）！');
              }
            }
          ]}
        ]);
      }
      return;
    }

    if (npc.id === 't1_luzhi') {
      if (gameState.t1Stage === 0) {
        const hasZhaoYun = !!gameState.worldFlags.FLAG_T1_ZHAOYUN_JOINED;
        const greetText = hasZhaoYun
          ? '哦？你们便是王越故交门下与常山赵子龙？久仰！如今张角据广宗固守，其弟人公将军张梁屡次夜袭我军粮道，颇为棘手。'
          : '哦？你们便是王越故交门下的燕赵少侠？久仰！如今张角据广宗固守，其弟张梁屡次夜袭粮道。（听说常山村落亦有位使亮银枪的青年豪杰正独守乡里，若有余力不妨先去相助邀其同行！）';
        startDialogue([
          { name: '卢植（子干）', title: '北中郎将·汉末名儒', mood: '儒雅持重', palette: npc.palette, spriteStyle: 'armored', text: greetText },
          { name: '林昭', title: '游侠剑客传人', mood: '低声禀报', palette: pPal, spriteStyle: 'swordsman', text: '将军，晚辈查得洛阳亦有朝中宦官与太平道暗中勾结，且方才进营时见一名自称小黄门左丰亲信之人在辕门外窥探军需……' },
          { name: '卢植（子干）', title: '北中郎将·汉末名儒', mood: '正色叹息', palette: npc.palette, spriteStyle: 'armored', text: '（抚须微叹）军粮尚且紧缺，我岂肯拿士卒性命去贿赂阉宦？多谢小友示警，老夫心中有数了。（已记录改命伏笔 FLAG_T1_LUZHI_WARNING）' },
          { name: '卢植（子干）', title: '北中郎将·汉末名儒', mood: '托付', palette: npc.palette, spriteStyle: 'armored', text: '眼下西侧工坊的墨家侠士【墨衡】正独守粮仓机关，劳烦诸位先去助他一臂之力，再联手夜破东侧前哨的【人公将军·张梁】！' }
        ], () => {
          gameState.worldFlags.FLAG_T1_LUZHI_WARNING = true;
          gameState.t1Stage = 1;
          window.HanMo.updateHUD();
          window.HanMo.saveGame(true);
          window.HanMo.showToast('主线推进：先助西侧【墨衡】守粮入队，再迎战东侧【人公将军·张梁】！');
        });
      } else if (gameState.t1Stage === 1) {
        startDialogue([
          { name: '卢植（子干）', title: '北中郎将·汉末名儒', mood: '叮嘱', palette: npc.palette, spriteStyle: 'armored', text: '张梁所布【奇门八卦阵】极其凶险，前排力士更是【岿然不动】难以震退。务必先邀【墨衡】入队凑齐四人阵，再去军需官处添置护甲！' }
        ]);
      } else {
        startDialogue([
          { name: '卢植（子干）', title: '北中郎将·汉末名儒', mood: '大喜赞叹', palette: npc.palette, spriteStyle: 'armored', text: '诸位少侠夜破张梁奇门阵，立下不世之功！只是老夫刚得密报，颍川波才与陈留山林皆起波澜，且你师父那封密信的落款正是「颍川」……', choices: [
            { label: '查看【T1 第一幕通关功绩与 T2 颍川篇预告】', action: () => openSeasonAdvanceModal() },
            { label: '暂留燕赵冀州继续切磋修炼', action: () => {} }
          ]}
        ]);
      }
      return;
    }

    if (npc.id === 't1_moheng') {
      startDialogue([
        { name: '墨衡', title: '墨家机关游侠', mood: '皱眉敲打机括', palette: mhPal, spriteStyle: 'armored', text: '喂！看什么看，没见过墨家修拒马连弩吗？……等等，你腰间那套行囊暗锁的拆解手法，倒有几分机关门道。' },
        { name: '墨衡', title: '墨家机关游侠', mood: '警觉抄刀', palette: mhPal, spriteStyle: 'armored', text: '废话少说！黄巾纵火工兵摸进粮仓了，带头的盾兵稳如泰山推不动！帮我挡住这波偷袭，我就跟你混！' }
      ], () => {
        const tempParty = [...gameState.party, clone(window.HanMo.CHARACTER_TEMPLATES.mo_heng)];
        window.HanMo.BattleEngine.start('t1_camp_supply', tempParty, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
          if (!win) return;
          if (!gameState.party.some(c => c.id === 'mo_heng')) {
            gameState.party.push(clone(window.HanMo.CHARACTER_TEMPLATES.mo_heng));
            ['basic_blade', 'iron_bulwark', 'mechanism_bolt', 'mojia_aegis'].forEach(sid => {
              if (!gameState.unlockedSkills.includes(sid)) {
                gameState.unlockedSkills.push(sid);
                gameState.skillLevels[sid] = 1;
              }
            });
          }
          gameState.worldFlags.FLAG_T1_MOHENG_JOINED = true;
          applyRewards(enc, growth);
          startDialogue([
            { name: '墨衡', title: '墨家机关游侠', mood: '咧嘴一笑', palette: mhPal, spriteStyle: 'armored', text: '痛快！我的【墨守玄甲阵】护着前排，配赵子龙的枪、苏姑娘的针和你的剑，天下哪座大阵破不开？算我墨衡入伙了！' }
          ], () => {
            window.HanMo.Audio.levelUp();
            window.HanMo.showToast('墨家游侠【墨衡】正式入队！4人主力齐阵，解锁【奇门八卦阵】与双维护盾！');
          });
        });
      });
      return;
    }

    if (npc.id === 't1_zhoucang') {
      if (gameState.worldFlags.FLAG_T1_ZHOUCANG_TRUST) {
        startDialogue([
          { name: '周仓', title: '黄巾义士', mood: '豪爽大笑', palette: npc.palette, spriteStyle: 'armored', text: '林兄弟！今日虽各为其主，但周仓认准你这条汉子了！来日若太平道事败、弟兄们没了活路，周仓定来寻你！' }
        ]);
        return;
      }

      // 真正的跨幕 WorldFlag 回响：检测 T0 是否仁心放走流民！
      if (gameState.worldFlags.FLAG_T0_SPARED_PEASANT) {
        startDialogue([
          { name: '周仓', title: '黄巾义士', mood: '惊喜抱拳', palette: npc.palette, spriteStyle: 'armored', text: '（本已提刀戒备，细看林昭面容后猛然收刀）且慢！阁下莫非就是去年腊月在涿郡醉雪客栈，放回我冀州同乡王二牛的那位游侠林昭？！' },
          { name: '林昭', title: '游侠剑客传人', mood: '微笑抱拳', palette: pPal, spriteStyle: 'swordsman', text: '原来壮士认识那位农夫！他本就是走投无路的百姓，林某岂能滥杀？我看壮士方才也在暗中护送流民避开战火。' },
          { name: '周仓', title: '黄巾义士', mood: '豪气干云', palette: npc.palette, spriteStyle: 'armored', text: '哈哈哈哈！好一个真侠客！俺周仓生平最敬重恩怨分明的好汉——手痒得紧，敢不敢跟俺痛痛快快切磋一局？赢了俺把《裂山破军斩》送你！', choices: [
            {
              label: '【跨幕善缘·以武会友】正合我意，周大哥请赐教！',
              action: () => {
                window.HanMo.BattleEngine.start('t1_zhoucang_spar', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
                  if (win) {
                    gameState.worldFlags.FLAG_T1_ZHOUCANG_TRUST = true;
                    applyRewards(enc, growth);
                    window.HanMo.showToast('跨幕善缘达成！记录 FLAG_T1_ZHOUCANG_TRUST，领悟紫阶刀法【裂山破军斩】！');
                  }
                });
              }
            },
            { label: '容我整备一番再来讨教', action: () => {} }
          ]}
        ]);
      } else {
        startDialogue([
          { name: '周仓', title: '黄巾义士', mood: '怒目横刀', palette: npc.palette, spriteStyle: 'armored', text: '哼，官军鹰犬也敢追到此处！去年腊月连逃荒的庄稼汉都要绑交官府领赏，今日先吃俺周仓一刀再说话！', choices: [
            {
              label: '【硬仗化怨】接招！打完再论是非',
              action: () => {
                window.HanMo.BattleEngine.start('t1_zhoucang_spar', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
                  if (win) {
                    gameState.worldFlags.FLAG_T1_ZHOUCANG_TRUST = true;
                    applyRewards(enc, growth);
                    window.HanMo.showToast('不打不相识！周仓叹服你的身手与胸襟，记录 FLAG_T1_ZHOUCANG_TRUST 并赠【裂山破军斩】！');
                  }
                });
              }
            },
            { label: '暂避锋芒，稍后再来', action: () => {} }
          ]}
        ]);
      }
      return;
    }

    if (npc.id === 't1_guanyu') {
      if (gameState.worldFlags.FLAG_T1_LIUBEI_SPAR) {
        startDialogue([
          { name: '关羽（云长）', title: '涿郡豪杰', mood: '捋须微笑', palette: npc.palette, spriteStyle: 'armored', text: '小友竟能接住关某与三弟联手攻势，果真英雄出少年！《春秋青龙斩》刀意已授，望你行侠仗义不负手中神兵！' }
        ]);
      } else {
        startDialogue([
          { name: '关羽（云长）', title: '涿郡豪杰', mood: '丹凤微睁', palette: npc.palette, spriteStyle: 'armored', text: '吾乃河东关云长，旁侧乃涿郡张翼德。听老赵掌柜言少侠昨冬在客栈剑破黄巾妖道，特来结识！' },
          { name: '张飞（翼德）', title: '涿郡豪杰', mood: '哈哈大笑', palette: { cloak: '#2c2520', robe: '#473629', hair: '#12100e', accent: '#e07946' }, spriteStyle: 'spearman', text: '俺大哥刘玄德正忙着整军，咱俩手痒得紧！少侠可敢带齐人马跟俺们兄弟切磋一番？（高难挑战，胜出可得金阶绝学【春秋青龙斩】！）', choices: [
            {
              label: '【传奇切磋】求之不得！请关、张二位前辈指教！',
              action: () => {
                window.HanMo.BattleEngine.start('t1_guanyu_spar', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
                  if (win) {
                    gameState.worldFlags.FLAG_T1_LIUBEI_SPAR = true;
                    applyRewards(enc, growth);
                    window.HanMo.showToast('传奇切磋胜出！领悟金阶绝学【春秋青龙斩】！');
                  }
                });
              }
            },
            { label: '二位神威惊人，容晚辈精进武学后再来请教', action: () => {} }
          ]}
        ]);
      }
      return;
    }

    if (npc.id === 't1_zhangliang') {
      const hasZY = gameState.party.some(c => c.id === 'zhao_yun');
      const hasMH = gameState.party.some(c => c.id === 'mo_heng');
      const rallyStep = hasZY
        ? { name: '赵云（子龙）', title: '常山青年豪杰', mood: '挺枪', palette: zyPal, spriteStyle: 'spearman', text: '妖言惑众，残害生灵！林兄、诸位，摆阵破贼！' }
        : { name: '林昭', title: '游侠剑客传人', mood: '拔剑', palette: pPal, spriteStyle: 'swordsman', text: '残害百姓还敢妄称黄天！诸位稳住阵脚，今日便破他奇门阵！' };
      startDialogue([
        { name: '人公将军·张梁', title: '太平道三公 Boss', mood: '狂傲', palette: npc.palette, spriteStyle: 'daoist', isBoss: true, text: '区区江湖游侠也敢挡我黄天大军？前排铁卫【岿然不动】，中枢大祭酒剧毒封阵——今日便拿你们祭我【黄天雷狱阵】！' },
        rallyStep
      ], () => {
        window.HanMo.BattleEngine.start('t1_boss_zhangliang', gameState.party, gameState.unlockedFormations, gameState.skillLevels, (win, enc, retreat, growth) => {
          if (!win) return;
          gameState.worldFlags.FLAG_T1_ZHANGLIANG_DEFEATED = true;
          gameState.t1Stage = 2;
          applyRewards(enc, growth);
          const secondStep = hasMH
            ? { name: '墨衡', title: '墨家机关游侠', mood: '赞叹', palette: mhPal, spriteStyle: 'armored', text: '哈哈，缴获的【墨家机括戒】正好归队里阵法最高的人戴上！去向卢植将军复命，准备南下颍川吧！' }
            : { name: '林昭', title: '游侠剑客传人', mood: '凝神', palette: pPal, spriteStyle: 'swordsman', text: '竟还缴获了一枚精巧的【墨家机括戒】！走，先向卢植将军复命，再筹划南下颍川！' };
          startDialogue([
            { name: '苏清漪', title: '同门师姐', mood: '长舒一口气', palette: suPal, spriteStyle: 'maiden', text: '张梁败退回城，广宗之危暂解！而且从大祭酒身上搜出了下一条关于师父的线索——竟指向中原【颍川】！' },
            secondStep
          ], () => openSeasonAdvanceModal());
        });
      });
    }
  }

  // ================= 像素地图移动与输入循环 =================
  const keys = {};
  let walkTarget = null;
  let currentNearestNpc = null;

  function canStand(px, py) {
    const TILE = window.HanMo.PixelRenderer.TILE;
    const mapCfg = window.HanMo.MAPS[gameState.currentMapId] || window.HanMo.MAPS.zhuojun_inn;
    const layout = mapCfg.layout;
    const solid = window.HanMo.SOLID_TILES;
    const margin = 10;
    const corners = [
      [px - margin, py - 4], [px + margin, py - 4],
      [px - margin, py + 10], [px + margin, py + 10]
    ];
    for (const [cx, cy] of corners) {
      const gx = Math.floor(cx / TILE);
      const gy = Math.floor(cy / TILE);
      if (gy < 0 || gy >= layout.length || gx < 0 || gx >= layout[0].length) return false;
      if (solid.has(layout[gy][gx])) return false;
    }
    return true;
  }

  function isOverlayOpen() {
    return inTitleScreen ||
      !!activeDialogue ||
      window.HanMo.BattleEngine.isActive() ||
      !document.getElementById('intermission-overlay').classList.contains('hidden') ||
      !document.getElementById('cultivation-modal').classList.contains('hidden') ||
      !document.getElementById('chronicle-modal').classList.contains('hidden') ||
      !document.getElementById('worldmap-modal').classList.contains('hidden') ||
      !document.getElementById('shop-modal').classList.contains('hidden') ||
      !document.getElementById('season-advance-modal').classList.contains('hidden');
  }

  function closeAllModals() {
    ['cultivation-modal', 'chronicle-modal', 'worldmap-modal', 'shop-modal', 'season-advance-modal']
      .forEach(id => document.getElementById(id).classList.add('hidden'));
  }

  window.addEventListener('keydown', (e) => {
    const k = e.key.toLowerCase();
    keys[k] = true;

    if (inTitleScreen) return;
    if (activeDialogue) {
      if (k === ' ' || k === 'e' || k === 'enter') { e.preventDefault(); advanceDialogue(); }
      return;
    }
    if (k === 'escape') { closeAllModals(); return; }
    if (window.HanMo.BattleEngine.isActive()) return;

    if (k === 'c') {
      const m = document.getElementById('cultivation-modal');
      if (m.classList.contains('hidden')) { closeAllModals(); window.HanMo.CultivationUI.openCultivation(gameState); }
      else m.classList.add('hidden');
    } else if (k === 'j') {
      const m = document.getElementById('chronicle-modal');
      if (m.classList.contains('hidden')) { closeAllModals(); window.HanMo.CultivationUI.openChronicle(gameState); }
      else m.classList.add('hidden');
    } else if (k === 'm') {
      const m = document.getElementById('worldmap-modal');
      if (m.classList.contains('hidden')) { closeAllModals(); window.HanMo.CultivationUI.openWorldMap(gameState, travelToMap); }
      else m.classList.add('hidden');
    } else if ((k === 'e' || k === ' ') && !isOverlayOpen() && currentNearestNpc) {
      e.preventDefault();
      interactWithNpc(currentNearestNpc);
    }
  });

  window.addEventListener('keyup', (e) => { keys[e.key.toLowerCase()] = false; });

  const canvas = document.getElementById('world-canvas');
  canvas.addEventListener('click', (e) => {
    if (isOverlayOpen()) return;
    const rect = canvas.getBoundingClientRect();
    const sx = (e.clientX - rect.left) * (canvas.width / rect.width);
    const sy = (e.clientY - rect.top) * (canvas.height / rect.height);
    const TILE = window.HanMo.PixelRenderer.TILE;
    const mapCfg = window.HanMo.MAPS[gameState.currentMapId] || window.HanMo.MAPS.zhuojun_inn;

    for (const npc of mapCfg.npcs) {
      if (!npc.visible(gameState)) continue;
      const nx = npc.x * TILE + TILE / 2;
      const ny = npc.y * TILE + TILE / 2;
      if (Math.hypot(sx - nx, sy - ny) < 34) {
        if (Math.hypot(gameState.playerPos.x - nx, gameState.playerPos.y - ny) < 78) {
          interactWithNpc(npc);
        } else {
          walkTarget = { x: nx, y: ny, interactNpc: npc };
        }
        return;
      }
    }
    walkTarget = { x: sx, y: sy, interactNpc: null };
  });

  document.getElementById('dialogue-overlay').addEventListener('click', (e) => {
    if (e.target.classList.contains('choice-btn')) return;
    advanceDialogue();
  });

  // 顶部栏按钮绑定
  document.getElementById('btn-worldmap').onclick = () => {
    if (inTitleScreen || window.HanMo.BattleEngine.isActive()) return;
    window.HanMo.Audio.click();
    closeAllModals();
    window.HanMo.CultivationUI.openWorldMap(gameState, travelToMap);
  };
  document.getElementById('btn-cultivation').onclick = () => {
    if (inTitleScreen || window.HanMo.BattleEngine.isActive()) return;
    window.HanMo.Audio.click();
    closeAllModals();
    window.HanMo.CultivationUI.openCultivation(gameState);
  };
  document.getElementById('btn-chronicle').onclick = () => {
    if (inTitleScreen) return;
    window.HanMo.Audio.click();
    closeAllModals();
    window.HanMo.CultivationUI.openChronicle(gameState);
  };
  document.getElementById('btn-save').onclick = () => window.HanMo.saveGame(false);
  document.getElementById('btn-arena').onclick = () => {
    if (inTitleScreen || window.HanMo.BattleEngine.isActive()) return;
    window.HanMo.Audio.click();
    closeAllModals();
    const testParty = [...gameState.party];
    if (!testParty.some(c => c.id === 'zhao_yun')) testParty.push(clone(window.HanMo.CHARACTER_TEMPLATES.zhao_yun));
    if (!testParty.some(c => c.id === 'mo_heng')) testParty.push(clone(window.HanMo.CHARACTER_TEMPLATES.mo_heng));
    window.HanMo.BattleEngine.start('arena_test', testParty, ['fengshi', 'sancai', 'heyi', 'bagua', 'liangyi'], gameState.skillLevels, (win, enc, retreat, growth) => {
      if (win) applyRewards(enc, growth);
    });
  };
  document.getElementById('btn-mute').onclick = (e) => {
    const muted = window.HanMo.Audio.toggleMute();
    e.target.textContent = muted ? '🔇' : '🔊';
  };
  document.querySelectorAll('.close-btn').forEach(btn => {
    btn.onclick = () => {
      window.HanMo.Audio.click();
      document.getElementById(btn.dataset.close).classList.add('hidden');
    };
  });
  document.getElementById('btn-stay-season').onclick = () => {
    document.getElementById('season-advance-modal').classList.add('hidden');
    window.HanMo.showToast('可继续自由探索、逛商铺、精进武学重数或演武试阵！');
  };

  // ================= 标题页初始化与读档检测 =================
  function initTitleScreen() {
    const saved = loadSavedGame();
    const contBtn = document.getElementById('btn-continue-game');
    const infoEl = document.getElementById('title-save-info');
    if (saved) {
      const mCfg = window.HanMo.MAPS[saved.currentMapId];
      contBtn.classList.remove('hidden');
      infoEl.textContent = `检测到本地存档：${saved.currentSeason} · ${mCfg ? mCfg.name : '涿郡'} · 队伍 ${saved.party.length} 人 · 修为 ${saved.exp}`;
      contBtn.onclick = () => {
        window.HanMo.Audio.arrayActivate();
        gameState = saved;
        inTitleScreen = false;
        document.getElementById('title-overlay').classList.add('hidden');
        window.HanMo.updateHUD();
        window.HanMo.showToast('已读取本地存档，欢迎重返乱世江湖！');
      };
    }

    document.querySelectorAll('.origin-card.locked').forEach(el => {
      el.onclick = () => window.HanMo.showToast('该开局身世已记入项目路线图，首发先体验「游侠剑客传人」主线！');
    });

    document.getElementById('btn-new-game').onclick = () => {
      window.HanMo.Audio.arrayActivate();
      gameState = createFreshState();
      inTitleScreen = false;
      document.getElementById('title-overlay').classList.add('hidden');
      window.HanMo.updateHUD();
      window.HanMo.saveGame(true);
      setTimeout(() => {
        window.HanMo.showToast('欢迎来到【光和六年·冬】涿郡醉雪客栈！走近【苏清漪】按 E 或点击开启序章');
      }, 250);
    };
  }

  // 主渲染循环
  const ctx = canvas.getContext('2d');
  const titleCanvas = document.getElementById('title-bg-canvas');
  const titleCtx = titleCanvas ? titleCanvas.getContext('2d') : null;
  let lastTs = performance.now();

  function tick(ts) {
    const dt = Math.min(0.05, (ts - lastTs) / 1000);
    lastTs = ts;
    const timeSec = ts / 1000;

    if (inTitleScreen && titleCtx) {
      window.HanMo.PixelRenderer.renderTitleBg(titleCtx, dt);
    }

    if (!isOverlayOpen()) {
      let vx = 0, vy = 0;
      if (keys['w'] || keys['arrowup']) vy -= 1;
      if (keys['s'] || keys['arrowdown']) vy += 1;
      if (keys['a'] || keys['arrowleft']) vx -= 1;
      if (keys['d'] || keys['arrowright']) vx += 1;

      if (vx !== 0 || vy !== 0) {
        walkTarget = null;
        const len = Math.hypot(vx, vy);
        vx /= len; vy /= len;
      } else if (walkTarget) {
        const dx = walkTarget.x - gameState.playerPos.x;
        const dy = walkTarget.y - gameState.playerPos.y;
        const dist = Math.hypot(dx, dy);
        if (dist < (walkTarget.interactNpc ? 52 : 8)) {
          const targetNpc = walkTarget.interactNpc;
          walkTarget = null;
          if (targetNpc) interactWithNpc(targetNpc);
        } else {
          vx = dx / dist;
          vy = dy / dist;
        }
      }

      const speed = 158;
      if (vx !== 0 || vy !== 0) {
        const nx = gameState.playerPos.x + vx * speed * dt;
        const ny = gameState.playerPos.y + vy * speed * dt;
        if (canStand(nx, gameState.playerPos.y)) gameState.playerPos.x = nx;
        if (canStand(gameState.playerPos.x, ny)) gameState.playerPos.y = ny;

        gameState.playerPos.animTimer += dt;
        if (gameState.playerPos.animTimer > 0.14) {
          gameState.playerPos.animTimer = 0;
          gameState.playerPos.walkFrame = (gameState.playerPos.walkFrame + 1) % 4;
        }
      } else {
        gameState.playerPos.walkFrame = 0;
      }
    }

    currentNearestNpc = window.HanMo.PixelRenderer.renderWorld(ctx, gameState, dt, timeSec);
    requestAnimationFrame(tick);
  }

  initTitleScreen();
  window.HanMo.updateHUD();
  requestAnimationFrame(tick);
})();
