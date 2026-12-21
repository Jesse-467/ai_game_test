window.HanMo = window.HanMo || {};

// 多主题像素箱庭渲染器（冬雪客栈 / 春花常山 / 烽火广宗军营）+ 五类古风像素角色原型
window.HanMo.PixelRenderer = (function () {
  const TILE = 40;
  const particles = [];

  for (let i = 0; i < 65; i++) {
    particles.push({
      x: Math.random() * 960,
      y: Math.random() * 600,
      size: Math.random() > 0.65 ? 3 : 2,
      speedY: 16 + Math.random() * 22,
      driftX: -10 + Math.random() * 20
    });
  }

  // 精细古风像素侠客绘制（支持 swordsman / maiden / spearman / armored / daoist 五种造型！）
  function drawPixelHero(ctx, cx, cy, scale, palette, walkFrame, isBoss, style) {
    const p = palette || { cloak: '#2c4c6b', robe: '#e8dfd0', hair: '#1d1917', accent: '#d9a441' };
    const st = style || 'swordsman';
    const s = scale;
    const ox = Math.round(cx - 8 * s);
    const oy = Math.round(cy - 11 * s);
    const bob = walkFrame % 2 === 1 ? -s : 0;

    // 脚下阴影
    ctx.fillStyle = 'rgba(0,0,0,0.44)';
    ctx.fillRect(ox + 3 * s, oy + 14 * s, 10 * s, 2 * s);

    // 披风/肩甲外廓
    ctx.fillStyle = p.cloak;
    if (st === 'armored') {
      ctx.fillRect(ox + 2 * s, oy + 6 * s + bob, 12 * s, 7 * s);
      ctx.fillStyle = p.accent;
      ctx.fillRect(ox + 2 * s, oy + 6 * s + bob, 3 * s, 2 * s);
      ctx.fillRect(ox + 11 * s, oy + 6 * s + bob, 3 * s, 2 * s);
    } else if (st === 'maiden') {
      ctx.fillRect(ox + 4 * s, oy + 6 * s + bob, 8 * s, 7 * s);
      ctx.fillRect(ox + 3 * s, oy + 10 * s + bob, 10 * s, 3 * s);
    } else {
      ctx.fillRect(ox + 3 * s, oy + 6 * s + bob, 10 * s, 7 * s);
      ctx.fillRect(ox + 2 * s, oy + 8 * s + bob, 12 * s, 4 * s);
    }

    // 内袍与腰带
    ctx.fillStyle = p.robe;
    ctx.fillRect(ox + 5 * s, oy + 6 * s + bob, 6 * s, 7 * s);
    ctx.fillStyle = p.accent;
    ctx.fillRect(ox + 4 * s, oy + 9 * s + bob, 8 * s, 1 * s);

    // 双腿
    ctx.fillStyle = '#241e1a';
    if (walkFrame === 1) {
      ctx.fillRect(ox + 5 * s, oy + 13 * s, 2 * s, 2 * s);
      ctx.fillRect(ox + 9 * s, oy + 12 * s, 2 * s, 2 * s);
    } else if (walkFrame === 3) {
      ctx.fillRect(ox + 5 * s, oy + 12 * s, 2 * s, 2 * s);
      ctx.fillRect(ox + 9 * s, oy + 13 * s, 2 * s, 2 * s);
    } else {
      ctx.fillRect(ox + 5 * s, oy + 13 * s, 2 * s, 2 * s);
      ctx.fillRect(ox + 9 * s, oy + 13 * s, 2 * s, 2 * s);
    }

    // 头部
    ctx.fillStyle = '#f2cfa9';
    ctx.fillRect(ox + 5 * s, oy + 2 * s + bob, 6 * s, 4 * s);

    // 发髻 / 冠饰按风格区分
    ctx.fillStyle = p.hair;
    ctx.fillRect(ox + 4 * s, oy + 1 * s + bob, 8 * s, 2 * s);
    if (st === 'maiden') {
      // 侠女双髻 + 玉簪
      ctx.fillRect(ox + 3 * s, oy + 1 * s + bob, 2 * s, 2 * s);
      ctx.fillRect(ox + 11 * s, oy + 1 * s + bob, 2 * s, 2 * s);
      ctx.fillStyle = p.accent;
      ctx.fillRect(ox + 4 * s, oy + 0 * s + bob, 8 * s, 1 * s);
    } else if (st === 'daoist') {
      // 道冠
      ctx.fillStyle = p.accent;
      ctx.fillRect(ox + 6 * s, oy - 1 * s + bob, 4 * s, 2 * s);
    } else {
      ctx.fillRect(ox + 6 * s, oy + 0 * s + bob, 4 * s, 1 * s);
      ctx.fillStyle = p.accent;
      ctx.fillRect(ox + 7 * s, oy + 0 * s + bob, 2 * s, 1 * s);
    }

    if (isBoss) {
      ctx.fillStyle = '#ffcf5c';
      ctx.fillRect(ox + 4 * s, oy - 2 * s + bob, 8 * s, 1 * s);
    }

    // 眼睛
    ctx.fillStyle = '#1b1613';
    ctx.fillRect(ox + 6 * s, oy + 4 * s + bob, 1 * s, 1 * s);
    ctx.fillRect(ox + 9 * s, oy + 4 * s + bob, 1 * s, 1 * s);

    // 特色兵器
    if (st === 'spearman') {
      // 长枪 + 红缨
      ctx.fillStyle = '#755333';
      ctx.fillRect(ox + 13 * s, oy + 3 * s + bob, 1 * s, 11 * s);
      ctx.fillStyle = '#e6f2ff';
      ctx.fillRect(ox + 13 * s, oy + 0 * s + bob, 1 * s, 3 * s);
      ctx.fillStyle = '#d93d32';
      ctx.fillRect(ox + 12 * s, oy + 3 * s + bob, 3 * s, 1 * s);
    } else if (st === 'armored') {
      // 宽背环首大刀
      ctx.fillStyle = '#c9d4de';
      ctx.fillRect(ox + 13 * s, oy + 4 * s + bob, 2 * s, 7 * s);
      ctx.fillStyle = p.accent;
      ctx.fillRect(ox + 12 * s, oy + 10 * s + bob, 3 * s, 1 * s);
    } else if (st === 'daoist') {
      // 法剑/道符
      ctx.fillStyle = '#f5cf6b';
      ctx.fillRect(ox + 13 * s, oy + 5 * s + bob, 2 * s, 5 * s);
    } else {
      // 侠客长剑
      ctx.fillStyle = '#d6e2ed';
      ctx.fillRect(ox + 13 * s, oy + 4 * s + bob, 1 * s, 7 * s);
      ctx.fillStyle = p.accent;
      ctx.fillRect(ox + 12 * s, oy + 10 * s + bob, 3 * s, 1 * s);
    }
  }

  function createMiniSpriteDataURL(palette, isBoss, style) {
    const c = document.createElement('canvas');
    c.width = 40;
    c.height = 40;
    const g = c.getContext('2d');
    g.imageSmoothingEnabled = false;
    drawPixelHero(g, 20, 25, 2, palette, 0, isBoss, style);
    return c.toDataURL();
  }

  function drawTile(ctx, code, gx, gy, timeSec, theme) {
    const x = gx * TILE;
    const y = gy * TILE;
    const isWinter = theme === 'winter';
    const isCamp = theme === 'war_camp';
    const isSpring = theme === 'spring_village' || theme === 'spring_inn';

    // 地面底色
    if (code === 'S' || code === 'T' || code === 'P' || code === 'K') {
      if (isWinter) {
        ctx.fillStyle = (gx + gy) % 2 === 0 ? '#cdd7e0' : '#c3cfd9';
        ctx.fillRect(x, y, TILE, TILE);
        ctx.fillStyle = '#e4edf5';
        ctx.fillRect(x + 6, y + 8, 6, 3);
      } else if (isCamp) {
        ctx.fillStyle = (gx + gy) % 2 === 0 ? '#6e5c45' : '#65543e';
        ctx.fillRect(x, y, TILE, TILE);
        ctx.fillStyle = '#7d694f';
        ctx.fillRect(x + 8, y + 22, 7, 3);
      } else {
        ctx.fillStyle = (gx + gy) % 2 === 0 ? '#4d7349' : '#466942';
        ctx.fillRect(x, y, TILE, TILE);
        if ((gx * 5 + gy * 7) % 4 === 0) {
          ctx.fillStyle = '#6b9460';
          ctx.fillRect(x + 10, y + 12, 4, 4);
        }
      }
    }

    if (code === 'R') {
      ctx.fillStyle = isCamp ? '#80694c' : '#5c5955';
      ctx.fillRect(x, y, TILE, TILE);
      ctx.fillStyle = isCamp ? '#8c7456' : '#6c6863';
      ctx.fillRect(x + 2, y + 2, 16, 16);
      ctx.fillRect(x + 22, y + 20, 16, 16);
      ctx.fillStyle = isCamp ? '#635038' : '#474440';
      ctx.fillRect(x, y + 19, TILE, 2);
      ctx.fillRect(x + 19, y, 2, TILE);
    } else if (code === 'A') {
      // 清溪水流波光
      ctx.fillStyle = '#2d627d';
      ctx.fillRect(x, y, TILE, TILE);
      const shimmer = Math.floor(timeSec * 3 + gy) % 2 === 0 ? 6 : 16;
      ctx.fillStyle = '#5fa4c4';
      ctx.fillRect(x + shimmer, y + 10, 12, 3);
      ctx.fillRect(x + 22 - shimmer / 2, y + 26, 10, 3);
    } else if (code === 'G') {
      // 木桥
      ctx.fillStyle = '#2d627d';
      ctx.fillRect(x, y, TILE, TILE);
      ctx.fillStyle = '#7a5432';
      ctx.fillRect(x, y + 3, TILE, TILE - 6);
      ctx.fillStyle = '#573a20';
      for (let i = 4; i < TILE; i += 8) ctx.fillRect(x + i, y + 3, 2, TILE - 6);
    } else if (code === 'F' || code === 'B' || code === 'H' || code === 'D') {
      ctx.fillStyle = isCamp ? ((gy % 2 === 0) ? '#7a6347' : '#705a40') : ((gy % 2 === 0) ? '#6e4e32' : '#63452b');
      ctx.fillRect(x, y, TILE, TILE);
      ctx.fillStyle = '#4d341f';
      ctx.fillRect(x, y + TILE - 2, TILE, 2);
    }

    if (code === 'W') {
      ctx.fillStyle = isCamp ? '#4a3d2d' : '#3b2b20';
      ctx.fillRect(x, y, TILE, TILE);
      ctx.fillStyle = isCamp ? '#c9b897' : '#573f2d';
      ctx.fillRect(x + 2, y + 6, TILE - 4, TILE - 8);
      ctx.fillStyle = isWinter ? '#dce6f0' : isCamp ? '#8c2d23' : '#4a3c32';
      ctx.fillRect(x, y, TILE, 7);
      ctx.fillStyle = '#8c6d3f';
      ctx.fillRect(x, y + 7, TILE, 3);
    } else if (code === 'K') {
      // 飘扬的北军大旗
      ctx.fillStyle = '#5e4326';
      ctx.fillRect(x + 18, y + 4, 4, 34);
      const wave = Math.sin(timeSec * 6) > 0 ? 2 : 0;
      ctx.fillStyle = '#a82c24';
      ctx.fillRect(x + 22, y + 6 + wave, 16, 14);
      ctx.fillStyle = '#f2c963';
      ctx.fillRect(x + 25, y + 10 + wave, 8, 5);
    } else if (code === 'D') {
      ctx.fillStyle = '#8c2d23';
      ctx.fillRect(x + 4, y + 2, TILE - 8, 6);
      ctx.fillStyle = 'rgba(255, 166, 77, 0.24)';
      ctx.fillRect(x, y, TILE, TILE);
    } else if (code === 'B') {
      ctx.fillStyle = '#3e2715';
      ctx.fillRect(x + 4, y + 8, TILE - 8, TILE - 12);
      ctx.fillStyle = '#8a5d36';
      ctx.fillRect(x + 6, y + 6, TILE - 12, TILE - 16);
      ctx.fillStyle = '#e0d6c3';
      ctx.fillRect(x + 14, y + 12, 5, 6);
    } else if (code === 'H') {
      ctx.fillStyle = '#332c28';
      ctx.fillRect(x + 8, y + 10, 24, 22);
      const flicker = Math.sin(timeSec * 8 + gx) > 0 ? '#ff9d3b' : '#ff632e';
      ctx.fillStyle = flicker;
      ctx.fillRect(x + 12, y + 11, 16, 14);
      ctx.fillStyle = '#fff099';
      ctx.fillRect(x + 16, y + 15, 8, 7);
    } else if (code === 'T') {
      ctx.fillStyle = '#4a3220';
      ctx.fillRect(x + 16, y + 26, 8, 12);
      ctx.fillStyle = isSpring ? '#2f633d' : isCamp ? '#3a4a30' : '#254738';
      ctx.fillRect(x + 6, y + 16, 28, 12);
      ctx.fillRect(x + 10, y + 8, 20, 10);
      ctx.fillRect(x + 14, y + 2, 12, 8);
      if (isWinter) {
        ctx.fillStyle = '#e6f0f7';
        ctx.fillRect(x + 14, y + 2, 12, 4);
        ctx.fillRect(x + 9, y + 11, 22, 4);
      } else if (isSpring && (gx + gy) % 3 === 0) {
        // 春日桃花点缀
        ctx.fillStyle = '#f2a2b4';
        ctx.fillRect(x + 12, y + 6, 5, 4);
        ctx.fillRect(x + 22, y + 14, 5, 4);
      }
    } else if (code === 'P') {
      ctx.fillStyle = '#634329';
      ctx.fillRect(x + 4, y + 12, 6, 22);
      ctx.fillRect(x + 28, y + 12, 6, 22);
      ctx.fillRect(x, y + 18, TILE, 5);
    }
  }

  function drawChest(ctx, cx, cy) {
    ctx.fillStyle = 'rgba(0,0,0,0.4)';
    ctx.fillRect(cx - 12, cy + 7, 24, 6);
    ctx.fillStyle = '#6e4522';
    ctx.fillRect(cx - 12, cy - 8, 24, 16);
    ctx.fillStyle = '#996432';
    ctx.fillRect(cx - 10, cy - 6, 20, 6);
    ctx.fillStyle = '#e4ba63';
    ctx.fillRect(cx - 12, cy - 1, 24, 3);
    ctx.fillRect(cx - 3, cy - 3, 6, 6);
  }

  function drawSignpost(ctx, cx, cy) {
    ctx.fillStyle = 'rgba(0,0,0,0.4)';
    ctx.fillRect(cx - 8, cy + 8, 16, 5);
    ctx.fillStyle = '#5c3c20';
    ctx.fillRect(cx - 3, cy - 10, 6, 20);
    ctx.fillStyle = '#8c6036';
    ctx.fillRect(cx - 14, cy - 12, 28, 11);
    ctx.fillStyle = '#f2d07a';
    ctx.fillRect(cx - 10, cy - 8, 20, 3);
  }

  function drawBadge(ctx, text, x, y, bgColor) {
    ctx.font = 'bold 11px "Microsoft YaHei", sans-serif';
    const w = ctx.measureText(text).width + 10;
    ctx.fillStyle = bgColor || 'rgba(20,16,12,0.85)';
    ctx.fillRect(Math.round(x - w / 2), Math.round(y - 11), w, 16);
    ctx.strokeStyle = '#d4af6a';
    ctx.lineWidth = 1;
    ctx.strokeRect(Math.round(x - w / 2), Math.round(y - 11), w, 16);
    ctx.fillStyle = '#fff3d4';
    ctx.textAlign = 'center';
    ctx.fillText(text, x, y + 1);
  }

  function renderWorld(ctx, state, dt, timeSec) {
    ctx.imageSmoothingEnabled = false;
    const mapCfg = window.HanMo.MAPS[state.currentMapId] || window.HanMo.MAPS.zhuojun_inn;
    const theme = typeof mapCfg.theme === 'function' ? mapCfg.theme(state) : mapCfg.theme;
    const layout = mapCfg.layout;

    for (let gy = 0; gy < layout.length; gy++) {
      const row = layout[gy];
      for (let gx = 0; gx < row.length; gx++) {
        drawTile(ctx, row[gx], gx, gy, timeSec, theme);
        // 烽火/火盆暖光
        if (row[gx] === 'H') {
          const lx = gx * TILE + 20, ly = gy * TILE + 20;
          const grd = ctx.createRadialGradient(lx, ly, 4, lx, ly, 66);
          grd.addColorStop(0, 'rgba(255, 145, 55, 0.36)');
          grd.addColorStop(1, 'rgba(255, 145, 55, 0)');
          ctx.fillStyle = grd;
          ctx.beginPath();
          ctx.arc(lx, ly, 66, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    }

    // 场景牌匾
    if (mapCfg.signTitle && mapCfg.signPos) {
      const sx = mapCfg.signPos.x * TILE;
      const sy = mapCfg.signPos.y * TILE;
      ctx.fillStyle = '#291a10';
      ctx.fillRect(sx - 56, sy - 22, 112, 22);
      ctx.strokeStyle = '#d4af6a';
      ctx.strokeRect(sx - 56, sy - 22, 112, 22);
      ctx.fillStyle = '#f5d282';
      ctx.font = 'bold 13px "Microsoft YaHei", sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText(mapCfg.signTitle, sx, sy - 6);
    }

    // 实体按 Y 排序
    const entities = [];
    for (const npc of mapCfg.npcs) {
      if (!npc.visible(state)) continue;
      entities.push({
        type: npc.isChest ? 'chest' : npc.isSign ? 'sign' : 'npc',
        data: npc,
        px: npc.x * TILE + TILE / 2,
        py: npc.y * TILE + TILE / 2
      });
    }
    entities.push({ type: 'player', px: state.playerPos.x, py: state.playerPos.y });
    entities.sort((a, b) => a.py - b.py);

    let nearestNpc = null;
    let nearestDist = 74;

    for (const ent of entities) {
      if (ent.type === 'player') {
        const pal = window.HanMo.CHARACTER_TEMPLATES.protagonist.palette;
        drawPixelHero(ctx, ent.px, ent.py, 2, pal, state.playerPos.walkFrame, false, 'swordsman');
        drawBadge(ctx, '林昭', ent.px, ent.py - 28, 'rgba(30, 56, 78, 0.88)');
      } else if (ent.type === 'chest') {
        drawChest(ctx, ent.px, ent.py);
        const tag = typeof ent.data.badge === 'function' ? ent.data.badge(state) : ent.data.badge;
        drawBadge(ctx, `[${tag}] ${ent.data.name}`, ent.px, ent.py - 18, 'rgba(92, 62, 24, 0.92)');
      } else if (ent.type === 'sign') {
        drawSignpost(ctx, ent.px, ent.py);
        drawBadge(ctx, `[行脚] ${ent.data.name}`, ent.px, ent.py - 20, 'rgba(42, 86, 68, 0.92)');
      } else {
        drawPixelHero(ctx, ent.px, ent.py, 2, ent.data.palette, 0, !!ent.data.isBoss, ent.data.spriteStyle);
        const tag = typeof ent.data.badge === 'function' ? ent.data.badge(state) : ent.data.badge;
        const badgeColor =
          tag === '主线' || tag === '决战' || tag === '战斗'
            ? 'rgba(150, 42, 34, 0.92)'
            : tag === '招募' || tag === '奇遇' || tag === '医术'
              ? 'rgba(34, 102, 120, 0.92)'
              : tag === '商铺' || tag === '军需'
                ? 'rgba(110, 78, 28, 0.92)'
                : 'rgba(35, 30, 24, 0.88)';
        drawBadge(ctx, `[${tag}] ${ent.data.name}`, ent.px, ent.py - 28, badgeColor);
      }

      if (ent.type !== 'player') {
        const d = Math.hypot(ent.px - state.playerPos.x, ent.py - state.playerPos.y);
        if (d < nearestDist) { nearestDist = d; nearestNpc = ent; }
      }
    }

    if (nearestNpc) {
      const floatY = Math.sin(timeSec * 5) * 3;
      drawBadge(ctx, '按 [E] 或点击交互', nearestNpc.px, nearestNpc.py - 46 + floatY, 'rgba(184, 59, 50, 0.95)');
    }

    // 天气氛围粒子：冬雪 / 春花 / 军营火星
    ctx.fillStyle = theme === 'winter'
      ? 'rgba(245, 250, 255, 0.78)'
      : theme === 'war_camp'
        ? 'rgba(255, 165, 80, 0.65)'
        : 'rgba(255, 196, 212, 0.72)';

    for (const f of particles) {
      f.y += (theme === 'war_camp' ? -f.speedY * 0.7 : f.speedY) * dt;
      f.x += f.driftX * dt;
      if (f.y > 600) { f.y = -4; f.x = Math.random() * 960; }
      if (f.y < -4) { f.y = 602; f.x = Math.random() * 960; }
      if (f.x < 0) f.x = 960;
      if (f.x > 960) f.x = 0;

      const gx = Math.floor(f.x / TILE);
      const gy = Math.floor(f.y / TILE);
      const insideInn = mapCfg.id === 'zhuojun_inn' && gx >= 4 && gx <= 18 && gy >= 2 && gy <= 6;
      if (!insideInn) {
        ctx.fillRect(Math.round(f.x), Math.round(f.y), f.size, f.size);
      }
    }

    const vig = ctx.createRadialGradient(480, 300, 240, 480, 300, 590);
    vig.addColorStop(0, 'rgba(0,0,0,0)');
    vig.addColorStop(1, 'rgba(6,8,12,0.42)');
    ctx.fillStyle = vig;
    ctx.fillRect(0, 0, 960, 600);

    return nearestNpc ? nearestNpc.data : null;
  }

  function renderTitleBg(ctx, dt) {
    ctx.clearRect(0, 0, 960, 600);
    ctx.fillStyle = 'rgba(245, 232, 200, 0.55)';
    for (const f of particles) {
      f.y += f.speedY * 0.8 * dt;
      f.x += f.driftX * 0.6 * dt;
      if (f.y > 600) { f.y = -4; f.x = Math.random() * 960; }
      if (f.x < 0) f.x = 960;
      if (f.x > 960) f.x = 0;
      ctx.fillRect(Math.round(f.x), Math.round(f.y), f.size, f.size);
    }
  }

  return { TILE, drawPixelHero, createMiniSpriteDataURL, renderWorld, renderTitleBg };
})();
