# 12 · NPC 技能 AI 优先级与战术决策规范（Godot `enemy.gd` 升级指南）

> **问题背景**：实测复核发现，仅按“最高可负担耗气 + 同耗按配置顺序/机械轮换”选招，会导致：① 带多门同耗招式的 NPC（如董明、大祭酒、黄巾符兵）长期放不出招牌技（如【南宗猛火罐】）或胡乱交招；② 进入 T2+ 后，带【反弹 / 驱散 / 属性 Buff】的强敌若不懂“无 Buff 不放驱散、已有反震不重开、残血先急救”，战术博弈会彻底失真。  
> **设计目标**：在不破坏现有 `enemy.gd` 架构的前提下，建立**「六档战术优先级 + `skillPriority` 显式权重 + `cooldown` / 状态条件过滤」**的数据驱动 AI 规范！

---

## 一、全局六档 AI 决策优先级阶梯（`enemy.gd` 统一决策流）

敌方每回合出手时，按 **`P0 → P5`** 严格顺序筛选最优合法技能（前提：气槽足够、不在技能 `cooldown` 内、存在至少 1 个合法落点）：

| 优先级 | 决策档位 | 触发条件与选目标规则 | 设计意图 |
| :---: | :--- | :--- | :--- |
| **`P0`** | **定时蓄力 / 必杀节点** | 已处于 `charging`（释放蓄力大招），或 `scheduledSkill` 到达指定周期（`everyRounds` / `atRound`）；未到点前自动执行 `_reserve_qi` 留气。 | 保障玄符道人五雷咒、张梁雷狱、黑煞绝命刺等核心机制节拍稳定。 |
| **`P1`** | **急救治疗与解毒** | 持有任意 `scaling.mode == "medical"` 招式（兼容 `qingxin_heal`、`baicao_needle`、`qingnang_salvation`，**取消硬编码单招名**）：当存在友方（或指定 `healTarget`）气血低于 `healBelowPct`（默认 `60%`，Boss 专属祭酒 `70%`）或身中 `stun/poison` 且可惠及多人时优先施放！ | 奶妈不再傻输出看着 Boss 死，也不在全员满血时浪费治疗。 |
| **`P2`** | **精准破法驱散（T2+）** | 持有 `mode == "dispel_strike"` 招式：**仅当合法落点内至少存在 1 名带有可驱散正面增益（优先级：`reflect > shield > evade/spear_counter > attr_buff`）的我方单位时激活！** 并强制瞄准该带增益目标。<br>*★ 若我方场上无人带可驱散增益，跳过本档绝不拿低伤驱散技瞎砍！* | 让暗司影刺、御医、终极裴无咎真正成为聪明克制我方 Buff/反震的致命对手！ |
| **`P3`** | **核心防反与团队 Buff（T2+）** | 按条件检查状态防浪费：<br>• `reflect_stance`（反弹技）：自身无 `reflect` 状态时优先开启；已有则跳过！<br>• `ally_buff`（属性增益）：目标友方（优先 Boss/主力输出）尚无同类 `attr_buff` 时优先施放；已有则跳过！<br>• `shield`（铁壁盾）：`shieldHp <= skipShieldAbove` 且当前无护体时施放！ | 高顺、铁傀、樊稠、妖师开局精准起反震/团队号令，且绝不重复空转浪费真气。 |
| **`P4`** | **显式权重招牌输出 (`skillPriority`)** | 从剩余可用攻击技中按每名 NPC 配置的 **`skillPriority` 降序**挑最高分招式！<br>• **异常防溢出加分**：若招式配置了 `preferNoStatus: "burn"/"poison"/"break"`，优先选尚未带该异常的合法目标；若所有合法目标均已带该异常，该招临时权重 `-25`（自然切换为另一门直伤技补刀！）。<br>• **自然冷却 `cooldown`**：招牌特技（如猛火罐）配置 `cooldown: 2`（施放后间隔 1 轮再可用），确保先丢招牌技，再穿插第二招，节奏自然不复读！ | **彻底解决“董明不扔猛火罐、大祭酒乱放技能”的问题！** |
| **`P5`** | **同分轮换 & 回气兜底** | 若 `P4` 有多招分数完全相同，沿用现有 `_last_by_cost` 轮换；若真气不足以施放消耗技，选最高回气 0 气普攻；若无 0 气普攻则执行 `rest` 调息。 | 零死循环，兜底稳健。 |

---

## 二、标准 `encounters.json` 扩展字段模板（向后兼容现有 `ai` 结构）

在任意敌人配置对象的 `ai` 字段中追加可选键值（未配置时自动退回默认耗气降序 + 同耗轮换）：

```json
"ai": {
  "healBelowPct": 65,
  "healTarget": "boss_zhangliang",
  "scheduledSkill": "yellow_heaven_wrath",
  "everyRounds": 3,
  "skillPriority": {
    "enemy_fire_oil": 95,
    "enemy_talisman_slash": 75,
    "basic_sword": 10
  },
  "skillConditions": {
    "enemy_fire_oil": { "cooldown": 2, "preferNoStatus": "burn" },
    "dispel_break_qi": { "requireTargetHasBuff": true },
    "reflect_iron_bell": { "skipIfSelfHas": "reflect" },
    "buff_gallop_qi": { "skipIfAllyHas": "attr_buff" }
  }
}
```

---

## 三、T0 & T1 全部多技能 NPC 精确优先级配置表（本轮必装校准！）

> 彻底解决“同耗招永远选第一项”问题——所有 T0–T1 携带 2 门以上消耗技的 NPC 均已标定明确 `skillPriority`、冷却与战术循环：

| 战斗 ID | NPC 名称 | 携带技能列表 | 显式优先级 `skillPriority`（从高到低） | 关键条件 (`skillConditions`) 与实战观感 |
| :--- | :--- | :--- | :--- | :--- |
| `t0_daoist_duel` | **炼气童子** | `basic_needle`, `qingxin_heal` | `qingxin_heal (P1)` > `basic_needle (10)` | `healBelowPct: 65`（优先奶血量最低友军，满血才平 A） |
| `t0_boss` | **玄符道人** | `basic_sword`, `poison_talisman`, `boss_thunder_t` | `boss_thunder_t (P0·第2/5轮蓄力)` > `poison_talisman (85)` > `basic_sword (10)` | 蓄力轮必留气；非蓄力轮优先放五毒符压血 |
| `t1_changshan_raid` | **邓茂部先锋校尉** | `basic_blade`, `sweep_wind`, `split_mountain` | `split_mountain (P0·第3轮)` > `sweep_wind (80)` > `basic_blade (10)` | 保留 3 气于第 3 轮砸出【裂山破军斩】纵扫破甲，其余回合攒气或横扫 |
| `t1_guanyu_spar` | **关羽（云长）** | `basic_blade`, `split_mountain`, `chunqiu_blade` | `chunqiu_blade (P0·每3轮)` > `split_mountain (85)` > `basic_blade (10)` | 提前留气确保每 3 轮必挥出金阶【春秋青龙斩】，压迫感拉满 |
| `t1_guanyu_spar` | **张飞（翼德）** | `basic_spear`, `changshan_spear`, `iron_bulwark` | `iron_bulwark (P3·无盾开)` > `changshan_spear (85)` > `basic_spear (10)` | 盾破即补铁壁，盾在则放常山七探枪贯穿直刺 |
| **`t1_camp_supply`** | **叛徒副校尉·董明** | `basic_sword`, `enemy_talisman_slash`, `enemy_fire_oil` | **`enemy_fire_oil (95)`** > `enemy_talisman_slash (75)` > `basic_sword (10)` | **`enemy_fire_oil`: `{ cooldown: 2, preferNoStatus: "burn" }`**！首有 2 气必扔【南宗猛火罐】挂 T 字灼烧，间隔轮顺切【黄巾妖符斩】穿行补刀！ |
| **`t1_camp_supply`** | **纵火工兵甲/乙** | `basic_blade`, `enemy_fire_oil` | **`enemy_fire_oil (95)`** > `basic_blade (10)` | `preferNoStatus: "burn"`，满 2 气第一时间轰出【南宗猛火罐】还原火海守粮氛围！ |
| **`t1_camp_supply`** | **黄巾重盾先锋** | `basic_blade`, `enemy_shield_slam` | **`enemy_shield_slam (90)`** > `basic_blade (10)` | 有 2 气优先铁壁震岳撞破甲并自补 55 盾，立住前排铜墙铁壁！ |
| `t1_zhoucang_spar` | **周仓（元福）** | `basic_blade`, `split_mountain`, `iron_bulwark` | `iron_bulwark (P3·血<75%且无盾)` > `split_mountain (95)` > `basic_blade (10)` | 满血豪爽优先挥【裂山破军斩】猛劈，掉血后才补铁壁盾，极符合猛将性格！ |
| **`t1_boss_zhangliang`** | **人公将军·张梁** | `basic_sword`, `poison_talisman`, `yellow_heaven_wrath` | `yellow_heaven_wrath (P0·定时/狂暴)` > `poison_talisman (85)` > `basic_sword (10)` | 0/3 拆灯每 2 轮蓄力、拆灯后延至第 4 轮；低于 40% 血量狂暴优先准备雷狱！ |
| **`t1_boss_zhangliang`** | **太平道大祭酒** | `qingxin_heal`, `hidden_poison_dart`, `poison_talisman` | `qingxin_heal (P1·张梁<65%血)` > **`hidden_poison_dart (92)`** > **`poison_talisman (80)`** | **`hidden_poison_dart`: `{ cooldown: 2, targetPolicy: "rearmost" }`**；张梁残血必急救，其余回合交替“狙杀后排苏清漪 + 纵扫五毒符”，绝不复读单一招！ |
| **`t1_boss_zhangliang`** | **黄巾符兵** | `enemy_talisman_slash`, `poison_talisman` | **`poison_talisman (88)`** > `enemy_talisman_slash (78)` | `poison_talisman`: `{ cooldown: 2, preferNoStatus: "poison" }`，先铺毒瘴再切穿行符斩！ |
| **`t1_boss_zhangliang`** | **黄天力士统领** | `basic_blade`, `enemy_shield_slam` | **`enemy_shield_slam (90)`** > `basic_blade (10)` | 满 2 气稳定砸盾破甲自补护盾，撑起八卦阵上路阵眼！ |

---

## 四、T2 – T7 核心铁三角 Boss（反弹 / 驱散 / Buff）标准 AI 模板

> 供后续 T2–T7 实装直接套用，确保反震、驱散与团队 Buff 发挥最高策略水准：

| 敌人原型 (`ai.profile`) | 代表 Boss / 精英 | 严格决策顺序（`P0 → P4`） |
| :--- | :--- | :--- |
| **`reflect_bulwark`**<br>*(反震铁壁前排)* | T2 南宗玄铁傀、T3 城头渠帅、T5/T6 **高顺**、T3 岳磐 | 1. 自身无 `reflect` → 必开【虎贲金钟震 / 不动泰山壁】(`P3`)；<br>2. 已有 `reflect` 且缺盾 → 开【浩然守元气】或【铁壁震岳撞】；<br>3. 两者皆在 → 施放【玄铁连矢 / 铁血斩骄】重击输出！ |
| **`tactical_dispeller`**<br>*(智能破法驱散手)* | T2 暗司影刺、T3 王酷、T4 暗司御医、T7 **终极裴无咎** | 1. 扫描我方合法目标：若有人带 `reflect / shield / evade / attr_buff` → 立刻以最高优先级 (`P2`) 对其施放【散灵破势剑 / 分筋错骨银针 / 太虚无极斩】扒皮！<br>2. 若我方场上无人带增益 → **直接跳过驱散技**，改用高伤主攻技（如【孤鸿裂空斩 / 万毒蚀心雾】）暴力输出！ |
| **`war_commander`**<br>*(号令增益主将)* | T2 黑煞判官、T3 暗司火油妖师、T4 裴无咎、T6 华雄、T7 **樊稠** | 1. 开局或 Buff 断档（`skipIfAllyHas: "attr_buff"`）→ 优先施放【疾风助威诀 / 燕赵悲歌阵 / 九州虎贲令】(`P3`)；<br>2. Buff 持续期间 → 专注留气打蓄力大招与招牌范围技，绝不空转重复刷 Buff！ |
| **`master_healer`**<br>*(高阶群疗毒医)* | T4 暗司御医、T7 郿坞暗司大药师 | 1. Boss 或任意 2 名友军低于 `70%` 血量 → 必放 `baicao_needle` / `qingnang_salvation` (`P1`)；<br>2. 友军血线健康且我方带强 Buff → 放 `dispel_needle_wind` 隔山驱散 (`P2`)；<br>3. 其余回合施放 `venom_bloom` 挂毒！ |
