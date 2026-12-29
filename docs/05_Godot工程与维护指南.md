# 05 · Godot 工程与维护指南

> **当前工程延续路线 A（HD-2D 3D 场景 + 2D 纸片人 + 静态 `.tscn` 容器 UI）。** 视觉与 UI 规范见[技术规范](09_HD2D视觉架构与UI重构技术规范.md)，本轮工作见[八幕操作与体验迭代](engineering/八幕操作与体验迭代.md)和[制作人迭代日志](04_制作人迭代日志.md)。

键鼠与手柄共用[操作分发](../godot/app/input_router.gd)。[手柄](../godot/app/controls/handset.gd)按前景画面和物理输入读取[按键表](../godot/app/controls/bindings.gd)，只把操作交给现有页面。F1 和 View 的[按键一览](../godot/ui/scenes/ControlSheet.tscn)也从此表生成。手柄行走只把方向、力度交给 Traveler，不能下发目的地。

[行旅偏好](../godot/app/preferences.gd)保存在 `user://preferences.cfg`，不写到行程里。[灯下回想](../godot/ui/travel_reader.gd)使用[当前会话的记录](../godot/app/travel_log.gd)，只接已经揭示的原话、已确认的选项和正式提示。合卷不触发回应。录图模式在创建音频服务、读取玩家偏好和行程前分流。卷首可在 `-- --artwork` 后附 `--plate=行旅设置`、`--plate=按键一览` 或 `--plate=行旅指南` 取正式页面附图。

12 月 17 日版覆盖《剑鸣燕赵》《黄巾初起》和燕赵演武场。后续六幕现依制作人新指令接入原生工程。以[交付清单](07_T0_T1完整版产品交付清单_PRD.md)及其引用的最新分册为准。制作人负责剧情、战斗与数值设计，工程按表实现。若新旧表冲突，先在相应模块记录具体差异，已核定的取值在[填表说明](08_战斗策划填表说明.md)维护。新增章节按 [逐场剧本](story/) 与 [数值分册](balance/) 并行维护。开发范围、资源和未验证项见[八幕工程台账](engineering/八幕工程台账.md)。

核心界面的编辑入口、容器挂载、焦点和遮罩见[静态界面导航](engineering/静态界面导航.md)。`1440×810` 是最小设计画布，`canvas_items` 配合 `expand` 允许较宽或较高的窗口继续显示两侧或上下内容。默认窗口 `1280×720`。卷首衣摆和河面共享原画等比居中裁切，转场墨幕由当前视口尺寸决定。对白和举证使用同一个安全区，证词进入举证板后会收起原对白。变更选项样式从 [DialogueChoice](../godot/ui/scenes/DialogueChoice.tscn) 开始。

[终卷服务](../godot/app/epilogue.gd) 记录当前会话主卷和传承分别是否写成。已经封卷后从标题续读只核对同一结局的传承。补记按钮只重试未写成的一项。读到备份后，回看终卷不会主动覆盖主卷。全程禁用测试文件，资料中的实机核对项仍由制作人实际游玩确认。

[实景巡览](engineering/八幕实景巡览.md) 可直接比对卷首、24 张正式地区入口与实际地标。需要调整门口、柜面或摄像机时，先翻查[模型摆放与交互](engineering/模型摆放与交互.md)。查战前探索时可跳至[十三场暗察战](engineering/后续战斗.md#十三场暗察战数值核定)。

## 1. 从哪里打开

窗口失焦由 [Game](../godot/app/game.gd) 管理。只有宿主本人触发的暂停才在重新聚焦时恢复，按键表原本持有的暂停仍由该页控制。回到探索时，键盘和左摇杆分别等待方向释放，世界层只读取新的移动意图。

新增会切换操作目标的子页时，要在页面的 `control_context()` 区分确认框、原页面与只读展开。这样手柄不会将进入确认框前仍按住的方向当成下一次选择。[按键一览](../godot/ui/control_sheet.gd)上的键位只说明合页后的操作，本页底部另用十字键左右选择和 A 确认。

新增整页时，在 [InputRouter](../godot/app/input_router.gd) 的 `_views` 登记一次前后顺序。手柄上下文和实际指令均由 `_front()` 取最前页。山河志与证物袋之间通过 `switch_tab` 翻页，不重新进入整个窗口；收藏与选择的清理仍在打开新卷时进行。

| 目的 | 入口与操作 |
| --- | --- |
| 玩 Windows 版 | 打开 [12 月 29 日体验版](../release/Windows-20261229/汉末游侠传.exe)，或解压[随附许可的压缩包](../release/汉末游侠传-Windows-x64-20261229.zip)。保留同级 `licenses` 目录。[12 月 21 日版](../release/Windows-20261221/汉末游侠传.exe)单独留存。 |
| 进入编辑器 | 本机标准版引擎在 `D:\GoDot\godot.exe`。在项目管理器导入 [godot/project.godot](../godot/project.godot)，等首次资源导入完成后打开 [main.tscn](../godot/main.tscn)。工作区根目录保留早期 HTML。 |
| 从头游玩或续读 | 编辑器按 F5 从主场景运行，选「踏入江湖」或有存档时选「再续前缘」。正常游戏内的 F5 是手动存档。 |
| 看地图与走动 | 打开 [Zhuojun.tscn](../godot/world/regions/Zhuojun.tscn)、[Changshan.tscn](../godot/world/regions/Changshan.tscn) 或 [Guangzong.tscn](../godot/world/regions/Guangzong.tscn)。F6 进入 HD-2D [自由漫游](../godot/world/free_roam.gd)，正北朝向 WASD / 方向键直接对应画面上下左右，滚轮缩放，鼠标拖动平移观察，重新行走即恢复跟随。此入口展示 3D 场景与活动人群，不启动任务或读写剧情存档。 |
| 选择 F6 漫游起点 | 在地区根节点的「编辑器预览」组先选 Season，再选 Preview Landmark。名称来自本时节已登记的地标。留空沿用地区的观察入口。主线行走、传送和读档从不读取此项。洛阳在 T4 与 T5 使用不同的布局。 |
| 编辑摆设 | 选地区根节点，在 2D 视图检查器中切换碰撞、剧情点与地名覆盖层，修改布局后按「重读地图布局」。选涿郡的 `InnChest` 可拖放宝箱；运行时 3D 舞台会自动按同一逻辑格生成可开合 3D 宝箱。 |
| 看标题与静态 UI 场景 | [标题场景](../godot/ui/frontispiece.tscn)、[战场场景](../godot/battle/BattleStage.tscn) 以及静态容器 UI [HudOverlay.tscn](../godot/ui/scenes/HudOverlay.tscn)、[DialogueBox.tscn](../godot/ui/scenes/DialogueBox.tscn)、[DeductionPanel.tscn](../godot/ui/scenes/DeductionPanel.tscn)、[DiningPanel.tscn](../godot/ui/scenes/DiningPanel.tscn) 均可直接在 Godot 编辑器内可视化调布局。 |

在项目根目录也可用 PowerShell 启动编辑器。

```powershell
& 'D:\GoDot\godot.exe' --editor --path 'D:\ai_game_test\godot'
```

## 2. 模块所有权

| 范围 | 文件入口 | 修改边界 |
| --- | --- | --- |
| 整个进程 | [game.gd](../godot/app/game.gd)、[preferences.gd](../godot/app/preferences.gd) | 资源表、存档与声音服务随游戏存在。步速、帧率、镜头震动、垂直同步属于本机偏好。 |
| 一次行程 | [campaign.gd](../godot/app/campaign.gd)、[输入分派](../godot/app/input_router.gd) | 一份运行状态，按层装配地图、导演、战斗、养成、饮食与对话。打开弹层会暂停探索。回标题时释放本次行程。 |
| 功能之间的通信 | [端口目录](../godot/app/ports/) | 基础能力读取状态、人物与推导结果。剧情端口交付待演对白、换图与开战。菜单端口提供读表、出行、饮食和保存，战斗视图通过呈现端口取图。避免在章节内查找场景树路径。 |
| 数值和内容 | [rules.gd](../godot/core/rules.gd)、[JSON 读取](../godot/core/json_store.gd)、[数据目录](../godot/data/) | 启动时合并 10 张主表与一张剧情点表。角色从模板深拷贝。属性与预览共用 `core`，由战斗域实际结算。 |
| 探索与 HD-2D 渲染 | [world.gd](../godot/world/world.gd)、[world_stage3d.gd](../godot/world/view3d/world_stage3d.gd)、[地区构建](../godot/world/regions/planner.gd) | 逻辑格（`40px = 1.0m`）由 [space3d.gd](../godot/world/view3d/space3d.gd) 映射到 3D `SubViewport("District")`；地形、汉风建筑、光影与纸片人由 `world/view3d/` 负责。UI 只做 `CameraRig3D` 投屏与射线命中检测，不能绕过距离、通行、视线或任务条件。 |
| 城中生活 | [life.gd](../godot/world/life.gd)、[居民](../godot/town/crowd.gd)、[动物](../godot/fauna/wildlife.gd) | 常驻居民日程与动物群落分别调度，随机序列与战斗隔离。可共享地图的行走格与路线查询，不可替玩家生成路径。 |
| 叙事 | [story.gd](../godot/story/story.gd)、[事件流](../godot/story/story_flow.gd)、[演出](../godot/direction/director.gd) | 台本提供句子、情绪与分支。事件流负责进度、奖励和恢复。导演借用演员和镜头，结束后还权，不写入人物位置。 |
| 战斗 | [battle.gd](../godot/battle/battle.gd)、[规则状态机](../godot/battle/rules.gd)、[战斗域](../godot/battle/domain/) | 棋盘统一验证合法落点和作用格。每次遭遇构造独立副本。敌方意图、计时、支援与目标过滤分开。视图不能直接改气血。 |
| 饮食与菜单 | [饮食](../godot/dining/dining.gd)、[养成与出行](../godot/menus/menus.gd) | 业务操作先验证资源，再统一扣除、刷新、保存。饮食的察验与反制只产生本次临时修正。 |
| 视觉与声音 | [图集索引](../godot/art/art_library.gd)、[动作采样](../godot/art/animation_library.gd)、[字色与控件](../godot/ui/ink.gd)、[气泡与姓名](../godot/ui/speech.gd)、[声效](../godot/audio/sounds.gd) | 用语义键取图，避免在规则中依赖图集下标。背景音乐与音效由本机合成。 |
| 存档 | [持久化](../godot/persistence/saves.gd)、[字段与签名](../godot/persistence/schema.gd)、[文件替换](../godot/persistence/slot_io.gd) | 字段白名单、战利品与队伍关系检查、校验摘要、主备份替换分开。只存可恢复的数据，不存节点、回调或临时战斗对象。 |

## 3. 地图和人物（HD-2D 架构）

- 蓝图仍以 40 像素的逻辑格摆放物件，存档保留原逻辑单位。角色朝向直接读本帧地面位移。建房与摆件变动要同时核对脚点和实际阻挡。运行时由 [space3d.gd](../godot/world/view3d/space3d.gd) 将逻辑 `(x, y)` 1:1 映射为 3D 地面坐标 `(x/40, ground_y, y/40)`。相机正北俯视（`yaw = 0°、pitch = -36°`、`FOV = 30°`），默认与分镜镜头使用滚轮行程的 50%（高 8.4 m）。WASD 与角色四向均直接读取逻辑位移。
- 制作新据点时先维护 [地区表](../godot/data/regions.json) 的入口、时节和主题，再在 [地区目录](../godot/world/regions/) 编排街巷、建筑、通道和可交互物件；3D 地形、桥洞与建筑由 [terrain3d.gd](../godot/world/view3d/terrain3d.gd) 和 [architecture3d.gd](../godot/world/view3d/architecture3d.gd) 自动生成。旧幕沿用 [story_points.json](../godot/data/story_points.json)。后续地区在 [地区表](../godot/data/regions.json) 写入 scene 和 pointSources，点位文件为 story_t2.json 至 story_t7.json，章节显隐与距离触发在 [acts](../godot/story/acts/) 登记。编辑器平面检查、F6、剧情共用 [RegionCatalog](../godot/core/region_catalog.gd)。图纸使用正北逻辑格，只有 F6 和 F5 下的 District 呈现三维实景。
- 室内外遮挡与绕屋层次由 3D 硬件深度缓冲直接完成；`ZhuojunInn3D` 与廊厅屋顶在主角靠近室内区域时自动淡出（`InnRoofShell`），无需再维护二维斜切前后层画布。[宝箱](../godot/world/view3d/interiors/lockbox.gd) 的定位来自 Location 内的 TreasureChest 实例。3D 模型交给 Architecture3D。开箱后不显示箱体，只清箱子所属的 MOVABLE 阻挡。
- 地图运行在开启 3D 与 2× MSAA 的 `SubViewport("District")` 内，主视口独立叠加天气、清晰文字标签、导演特效以及静态 `.tscn` 容器 UI，不把帧数、内部标记或场景编号投到画面。
- [声画分镜](engineering/演出.md)、[居民与养成](07_人物养成与市井生态.md)、[动物群落](engineering/走兽与家禽.md)与[HD-2D 视觉规范](09_HD2D视觉架构与UI重构技术规范.md)分别维护。源图不烘焙可移动居民、家禽或可开宝箱。

- [旧幕占地](engineering/旧幕占地.md)与[后续地区占地](engineering/后续地区占地.md)分别记录各图门洞、桥栏和重点触发范围。单格通行掩码按地表、固定物和活动物区分。铺路只改地表，墙体和建筑用 `obstacle`，门与宝箱用 `movable`，可清一部分的路障使用 `obstruction`。导航和舆图按掩码非零判定阻挡。用 `paint` 重铺一块地不会抹掉其上的房基。
- [Grounds](../godot/core/grounds.gd) 依据交互脚点建立地区的具名格区。剧情层通过 `Section.grounds` 查可达范围，施工层通过 `District.grounds` 取同一对象。新场地需要门的墙面使用 `partition`，四边封闭使用 `enclosure`。同一实物在剧情前后有两个交互名时用 `share_prop`。模型接受鼠标射线，但仍须检查实际距离、视线与操作许可。
- 当地天气按已提交进度切换，入口见 [SceneWeather](../godot/world/scene_weather.gd)。同一座长安依次可见春昼、宴后夜色、初夏、烽火与朱雀门夕照。[灯影](engineering/烽火与灯影.md)、[机关](engineering/地图机关表现.md)和[车驾](engineering/鸿都门车驾.md)是独立三维组件，不能反写剧情结果。
- [护送](engineering/后续市井与动物.md)按真实移动轨迹取脚点。车轴朝向和转弯行程由护送层传递给 [车轮与装载物](../godot/world/view3d/medicine_cart.gd)。药车回长社，粮车去阳人，交割以剧情确认生效。切勿把同行者的路线赋给主角。
- 全员名册与出战顺序分离。临时援兵由 [Lineup](../godot/menus/domain/lineup.gd) 在战前投影，地图只显示上阵五人。角色历练、跨幕续读、物证与药效通过 [存档规范化](../godot/persistence/schema.gd)。

三处涿郡院落沿用既有药堂、学舍和县寺空间关系。院内外门共用 [出入资格](../godot/core/thresholds.gd)，在 [interior_points.json](../godot/data/interior_points.json) 登记人物。室内行脚图不可直达城外，退出回原门外。新场地列表见 [八幕工程台账](engineering/八幕工程台账.md)。[居民与动物](engineering/后续市井与动物.md) 使用相同的通行网络，动物按正北四向选帧。

## 4. 章节与数值改动顺序

1. 阅读[制作人规划](00_项目总览与开发路线图.md)、[时间线](01_世界观与方案A全人物时间线总表.md)和涉及场次的最新台本。核对时节、角色出场和离队、可见条件及战败后的落点。
2. 按[双幕剧情与存档](engineering/剧情与存档.md)在 `story/content` 维护台词和选项，章节脚本维护选择结果、证物和奖励。若加入新标记，维护 `chronicle.json` 的可见说明及存档还原。新触发点需区分主动查看、进入区域、视野锥与走近自动接管，避免用自动赶路替代探索。
3. 人物在 `heroes.json`，招式在 `skills.json`，内功和经脉在 `training.json`，装备与商店在 `equipment.json`，阵法在 `formations.json`，饮食和毒药在 `items.json`。角色装备与内功提供的属性应交给 [Attributes](../godot/core/attributes.gd) 推导。具体口径见[饮食](engineering/饮食.md)及[战斗填表](08_战斗策划填表说明.md)。
4. 遭遇与敌人按 `encounters.json` 填写，通用系数在 `battle_tuning.json`。按[分册 12](balance/12_NPC技能AI优先级与战术决策规范.md)分别记录指定轮次、血线、权重、冷却与无效状态条件。选招器可识别后续驱散与反震等条件，后续破局条件、战利品分界见[后续战斗](engineering/后续战斗.md)，未定数值见[制作人核定索引](engineering/需制作人最终核定的暂用数值.md)。
5. 任何数据改动均回到[双幕交付对照](engineering/双幕交付对照.md)检查受影响的交互与结算，并在[迭代日志](04_制作人迭代日志.md)注明证据和体验限制。不要把静态核对写成通关结论。

## 5. 本地记录

本机原生版使用 `%APPDATA%\HanMoYouXia`。主档为 `campaign.json`，备份为 `campaign.backup.json`，本机选项为 `preferences.cfg`。读档优先主档，必要时回退备份。内容校验和用于发现损坏，不能替代权限或安全签名。玩家的真实存档不作为开发样本。网页的浏览器存档不参与迁移。

跨幕卷轴可在新幕时节保留旧地区，确认落地后才写入目标地图。读档不要用地图索引猜测时节。四项终卷传承在本地用户目录分开写出，文件名、容量与格式见 [SlotIO](../godot/persistence/slot_io.gd)、[Legacy](../godot/core/legacy.gd) 和 [Limits](../godot/core/limits.gd)。终卷传承与当前行程、上一份可读备份互不覆盖。

[灯前去向](../godot/story/acts/t7/gate.gd)由 `_allowed_endings` 统一决定主选项及落卷资格。传承 `partyIds` 在计算摘要前按 `state.party` 的名册次序写入，含后备，不含临时助阵和已离队者。离队赵云仍可在 `affinities` 留下辞行羁绊。旧传承缺少名册时沿用终卷补记入口，回看时不会自动写盘。

## 6. 构建与交付

本机引擎为 [Godot 4.8 标准版](https://github.com/godotengine/godot/releases/tag/4.8-stable)，控制台入口为 `D:\GoDot\godot_console.exe`，模板放在 `D:\GoDot\export_templates\4.8.stable`。更换电脑可从 [Godot 下载页](https://godotengine.org/download/windows/) 安装对应标准版与同版本导出模板。工程使用 GL Compatibility，无需安装 .NET。

在项目根目录用 PowerShell 7 调用[构建脚本](../tools/build_windows.ps1)。正式资源导入和 Windows x64 导出使用[预设](../godot/export_presets.cfg)，不会运行任何测试文件。

```powershell
& .\tools\build_windows.ps1 -GodotPath 'D:\GoDot\godot_console.exe' -Archive
```

- 输出目录为 `release/Windows/`，包含单文件游戏和第三方许可，另生成 `release/汉末游侠传-Windows-x64.zip`、`release/SHA256SUMS.txt`。日志在 `release/logs/`。压缩包只包含程序与许可，源文件、制作文档、测试目录和玩家记录不随包分发。
- 正式脚本可用控制台的 `--check-only --script res://app/game.gd` 做静态解析。禁止运行任何测试文件或借临时脚本模拟。构建结果、场景渲染、交互实玩与数值平衡是不同证据。
- 美术离线输出必须显式采用 `--write-movie` 加 `-- --artwork`。此时[录制隔离](../godot/app/recording.gd)关闭本机输入，主场景仅显示卷首，不载入或创建行程。Godot 的逐帧写盘速度不能代替实时帧率。玩家正常游戏不使用离线参数。正式地区录图还可在 `-- --artwork` 后加 `--season=T5 --landmark=相府书房`。这两个参数仅供现有正式地区取景，不能创建剧情旗标、执行输入或移动主线角色。完整开关示例见[取景说明](engineering/八幕工程台账.md)。
- Windows 版使用嵌入游戏数据的单个可执行文件，未用发行证书签名。发布说明可参考 [Godot 的 Windows 导出说明](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)。
