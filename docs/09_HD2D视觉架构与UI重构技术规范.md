# 09 · HD-2D 视觉架构（3D 场景 + 2D 纸片人）与静态容器 UI 重构技术规范

> **制定背景**：经对当前 Godot 4.8 代码实审（`world/district.gd`、`world/view/street.gd`、`world/world.gd`、`app/campaign.gd`），现行美术与交互 Bug 频发的根因有二：  
> 1. **纯 2D 手写等距投影 (`Iso.project`) 与假深度排序**：在 `district.gd` 中不得不硬编码大量魔数锚点（如 `[0.83, 0.76, 0.715...]`、`long_side * 0.244`）和 `_rear` 后院双画布拆层，导致极易出现脚点飘移、遮挡穿模、屋顶错位、斜向坐标与走位手感割裂；  
> 2. **纯代码绝对坐标拼装 UI (`Ink.place`)**：战斗、养成、饮食、举证和 HUD 大量由代码手算像素坐标，极易发生元素重叠、点击穿透/吞事件、分辨率适配错乱。  
>
> **重构目标（路线 A · HD-2D）**：对标《逸剑风云决》《八方旅人》——**用 Godot 原生 3D 渲染管线承载场景、建筑、地形、光影与硬件深度遮挡（彻底废除假等距排序）；100% 复用现有 2D 像素角色贴图作为 `Sprite3D` 纸片人；同时把全部交互 UI 迁移为 Godot 静态容器 `.tscn` 预制场景！**

---

## 一、严格禁区与保护边界（严禁破坏既有逻辑！）

本轮为**「表现层 + UI 容器层」外科手术式升级**，以下既有模块与数据契约**严禁修改核心业务规则**：
* ✅ **严格保留不动**：`godot/core/`（属性/公式）、`godot/battle/domain/`（九宫格战斗内核与六档 NPC AI）、`godot/persistence/`（存档结构）、`godot/story/content/`（全部 29 场剧本台词与分支）、`godot/data/*.json`（全部数值、招式、遭遇、饮食、剧情点数据）。
* ✅ **100% 复用既有 2D 角色/头像/图标资产**：`godot/art/art_library.gd` 与 `animation_library.gd` 已完备全部 48+ 角色立绘、四向八帧行走图与图标，**绝不改成 3D 人物建模，绝不重画角色贴图！**
* 🎯 **唯一替换边界**：
  1. `godot/world/` 下 `SubViewport("District")` 内部的渲染层（由 2D `Iso` 改为 3D `World3D`）；
  2. `godot/world/view/` 的投影接口与演出挂载（统一通过 `Camera3D.unproject_position` 映射到屏幕层）；
  3. `godot/ui/`、`godot/battle/view/`、`godot/menus/`、`godot/dining/` 的布局方式（改为静态 `.tscn` 自适应容器）。

---

## 二、HD-2D 核心坐标系与 3D 摄像机规范（彻底消灭坐标错乱）

### 1. 逻辑格 ↔ 3D 世界坐标 1:1 极简映射（废除 `Iso.project`！）
* 保持既有逻辑网格 `Grid.TILE = 40.0`（存档坐标、寻路 `navigation.gd`、触发距离 `PROXIMITY_RADIUS` 全部继续使用原 `Vector2` 逻辑像素，零存档迁移成本！）。
* **唯一换算函数**（放于 `world/space3d.gd`）：
  * `1 逻辑格 (40px)` = **`1.0` 3D 米**。
  * `to_world3d(pos: Vector2, y: float = 0.0) -> Vector3`: 返回 `Vector3(pos.x / 40.0, y, pos.y / 40.0)`。
  * `to_logical2d(pos3: Vector3) -> Vector2`: 返回 `Vector2(pos3.x * 40.0, pos3.z * 40.0)`。
* **方向完全正交直观**：
  * 屏幕 **上/下/左/右** 严格对应 3D `-Z / +Z / -X / +X`，即按 `W/S/A/D` 直线上下左右移动，**角色面向、屏幕视觉、碰撞格、触发半径 100% 统一，再无斜向偏移 Bug！**

### 2. 电影级 HD-2D `Camera3D` 参数（《逸剑风云决》/《八方旅人》同款长焦感）
* **挂载方式**：在 `SubViewport("District")` 内设 `viewport.disable_3d = false`、`msaa_3d = Viewport.MSAA_2X`。
* **摄像机硬性参数**：
  * `projection = Camera3D.PROJECTION_PERSPECTIVE`
  * **`fov = 30.0`**（窄视角长焦透视！既有 3D 立体纵深感，又不会出现廉价广角鱼眼畸变！）
  * 正北朝向固定为 `rotation_degrees = Vector3(-36.0, 0.0, 0.0)`。
  * 默认与分镜镜头取 `CameraRig3D.DEFAULT_ZOOM`。滚轮范围 0.82 至 1.38，取中点 1.10，对应高度 8.4 m，后退 11.4 m。镜头沿逻辑目标阻尼跟随，摇镜只影响显示。
  * **3D 镜头震动**：`CutsceneDirector` 的三档震屏（`SHAKE:L/M/H`）直接叠加在 `Camera3D.h_offset / v_offset` 上，平滑衰减无抖像素撕裂！
  * **统一屏幕投影接口**：`world.gd` 对外提供 `world_to_screen(logical_pos: Vector2, height: float = 1.1) -> Vector2`，内部调用 `camera3d.unproject_position(to_world3d(logical_pos, height))`——供 2D 层的头顶姓名、街谈气泡、情绪图标 (`!/💢/💦/💡`)、导演特效无缝贴合 3D 角色头顶！

---

## 三、3D 场景与古风建筑模块化搭建规范（拒绝丑陋纯色方块！）

> **美术红线**：严禁直接放未贴图、纯红纯绿的原生 `BoxMesh` 像低劣原型！所有 3D 表面均须使用**像素化古风材质（`TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`、低高光 `roughness = 0.85~0.95`、开启漫反射阴影）**，直接复用或程序化生成古风青砖、夯土、木纹、青瓦、积雪、青草像素贴图！

### 1. 地形与水体层次（直接由 `district.ground`、`river_cells`、`bridges` 生成）
* **基础地表网格 (`Terrain3D`)**：按 `district.ground` 网格直接生成连续地形片，支持微起伏高度：
  * `GRASS / SNOW / EARTH`：`Y = 0.0`；
  * `PATH / STONE / BOARD`：微抬 `Y = +0.025`，边缘配深色石缘过渡；
  * `WATER`（如常山清溪）：河床下沉至 **`Y = -0.38`**，在 `Y = -0.16` 放置带**流动波纹 UV 动画 + 轻微反光半透明水面 Shader**，河岸自动生成 **`0.38m` 高青石驳岸立面**！
  * `BRIDGES`（清溪断桥）：真实 3D 拱形木桥（微拱至 `Y = +0.22`），两侧带真实 3D 木栏杆柱与横梁！主角走过桥面时脚点 `Y` 随桥面平滑抬高！

### 2. 模块化汉代古风建筑（直接由 `district.objects` 与 `rooms` 自动生成）
为所有据点（涿郡醉雪客栈、常山村落祠堂水车、广宗北军帅帐营盘）构建 **6 套可复用 3D 古风建筑预制体 (`world/assets3d/`)**：
1. **`HanInn3D`（醉雪客栈 / 民居建筑）**：
   * 3D 青石台基 (`0.18m` 高) + 深褐木柱框架 + 夯土/白灰像素砖墙 + **双坡悬山/歇山青瓦大屋顶**（屋脊带翘角与雪层开关 `winter == true` 时屋顶覆厚雪！）+ 门前悬挂暖色发光纸灯笼 (`OmniLight3D`) + 夜间/雪天窗户透出暖黄微光 (`emission`)！
   * **室内屋顶自动渐隐（彻底取代旧 `_rear` 画布！）**：将每栋可进入建筑拆为 `FloorAndInterior`（地板、桌凳、柜台、暖炉、`InnChest` 真实 3D 开合宝箱）、`BackWalls`、`FrontWallAndRoof`。当主角逻辑坐标进入 `room_rect` 或处于建筑正后方阴影区时，仅用 0.25s 平滑隐藏/淡出 `FrontWallAndRoof`，**硬件深度自动处理一切前后遮挡，永不穿模！**
2. **`CampTent3D`（广宗帅帐 / 军营营帐）**：
   * 八角/双坡帆布军帐 + 木桩拉绳 + 帐前飘动红黑旌旗（顶点着色器轻风摆动）+ 拒马鹿角与粮草麻袋垛！
3. **`Waterwheel3D`（常山受损水车）**：
   * 真实 3D 木轮辐条与竹水槽，未修复时静止歪斜，一旦 `openedChests["chest_waterwheel"]` 拆掉铁楔，立刻绕 3D 轴心平滑旋转并伴随水花粒子！
4. **`Props3D`（村口木栅、火盆、粮仓、酒坛、石碑、草垛）**：
   * 全部按 `footprint` 精准落地在 `Y = 0.0`，零透明边距误差！
5. **`Foliage3D`（雪松、桃树、枯枝、矮草丛）**：
   * 采用经典 HD-2D **十字交叉像素树片 / 树冠多层 `Sprite3D`**（`ALPHA_CUT_DISCARD`），自带真实树荫投射，角色从树冠下方经过时自然被上方枝叶遮挡一半而不穿帮！
6. **`PatrolCone3D`（夜雾/草营潜行火把视野锥）**：
   * 在 `Y = 0.04` 直接绘制半透明暖黄扇形 3D 贴地网格，随巡逻兵朝向平滑转动，踩入判定与视觉 100% 重合！

---

## 四、2D 像素纸片人 `Sprite3D` 渲染规范（100% 复用 `art_library.gd`）

主角、剧情 NPC、居民、禽畜与哨兵由 [Actors3D](../godot/world/view3d/actors3d.gd) 创建。正北移动和四向动画读取 Grid.facing 的逻辑位移。脚点高度由地形或拱桥给出。换帧需要按原图测量鞋底与横向支撑轴，详见 [chapter_cast.gd](../godot/art/chapter_cast.gd)。

```gdscript
# 核心配置红线（每一项都决定 HD-2D 颜值与零穿模！）
sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
sprite.rotation_degrees = Vector3.ZERO
sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
sprite.shaded = true                                 # ★必须开启！让纸片人真实吃暖灯火光与阴影！
sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD    # ★必须开启！写入真实深度缓存且投射真实地面影子！
sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
sprite.pixel_size = height_m / maxf(1.0, tex_h)
sprite.centered = false
sprite.offset = Vector2(-tex_w * support, -(1.0 - contact) * tex_h)
```

* **脚底微影增强**：除实时方向光投影外，在每个角色脚下 `Y = 0.015` 附带一个极淡的椭圆接触软影（`Decal` 或小圆面片），彻底杜绝“悬空纸片感”！
* 分镜演员在清晰的 2D 演出层绘制。`camera.project(foot)` 返回脚点，`camera.actor_scale(foot)` 根据同一位置 1.72 m 的投影高度确定比例。跳跃保留地面影子，疾冲残影和投掷物按各自脚点缩放。平面鼠标只用于交互命中，禁止参与角色行进方向。

---

## 五、电影级 HD-2D 光影、气候与后处理配方（颜值质变核心）

在 `WorldEnvironment` + `DirectionalLight3D` 中按 `district.climate` 自动切换四套预设：

| 气候主题 | 环境光与主光源 (`DirectionalLight3D`) | 体积雾/距离雾 (`Fog`) | 动态点光源 (`OmniLight3D`) 与粒子 |
| :--- | :--- | :--- | :--- |
| **`winter`**<br>*(涿郡雪夜)* | 冷靛青月光 (`#8fb3e8`, energy `0.65`)，阴影柔和偏蓝 | 幽蓝冷雾 (`#1c2738`, density `0.014`) | 客栈门灯与室内暖炉强暖橘光 (`#ff9c42`, energy `2.4`, range `7m`)，**冷蓝雪夜 × 暖橘灯火强烈冷暖对比** + 3D 飘雪粒子！ |
| **`spring`**<br>*(常山春村)* | 温暖午后日光 (`#fff0cf`, energy `1.15`) | 淡青春岚 (`#b8cfc4`, density `0.008`) | 清溪水面微闪 + 飘落粉色桃花瓣 3D 粒子 + 炊烟微升！ |
| **`war_camp`**<br>*(广宗大营)* | 肃杀夕阳琥珀光 (`#ffb570`, energy `1.05`) | 尘土烽烟雾 (`#4a3728`, density `0.012`) | 营地火盆、粮仓失火处剧烈摇曳赤红点光源 (`#ff5a22`) + 升腾火星粒子！ |
| **`night`**<br>*(夜雾林脊)* | 深墨暗月 (`#5670a6`, energy `0.45`) | 浓重夜雾 (`#121926`, density `0.025`) | 巡逻火把真实移动点光源 + 引雷铜灯幽紫/金光 + 毒香炉紫雾粒子！ |

* **统一 Tonemap & Glow**：`tonemap_mode = Environment.TONE_MAPPER_ACES`、`glow_enabled = true`、`glow_intensity = 0.35`、`glow_bloom = 0.12`（让火光、剑气、灯笼泛出恰到好处的电影柔光！）。

---

## 六、UI 与交互 Bug 彻底根治规范（静态容器 `.tscn` 铁律）

> **致 GPT 的死命令**：**禁止再使用 `Ink.place(parent, node, x, y, w, h)` 手算绝对像素坐标拼装任何复杂交互弹窗！**

1. **固定基准分辨率与缩放模式**：
   * `project.godot` 设为 `viewport_width = 1440`, `viewport_height = 810`, `window/stretch/mode = "canvas_items"`, `aspect = "expand"`。
2. **全部核心界面迁移为静态可视化 `.tscn` 预制场景（用户打开 Godot 编辑器肉眼可见可微调！）**：
   * `res://ui/scenes/HudOverlay.tscn`：四角锚点 `MarginContainer`（左上时节地点任务卡、右上快捷功能按钮栏、左下极简队伍血气概览、底部提示条），**中间探索区永远 100% 留白无遮挡！**
   * `res://ui/scenes/DialogueBox.tscn`：底部居中 `MarginContainer` + `HBoxContainer`（左侧固定尺寸 `TextureRect` 角色立绘 + 右侧 `VBoxContainer` 姓名牌、正文 `RichTextLabel`、选项 `VBoxContainer`），自动撑高不溢字！
   * `res://ui/scenes/DiningPanel.tscn`：居中 `PanelContainer` + `VBoxContainer`，严格三枚等宽按钮（`饮用 / 食用`、`暗中验毒`、`暗中下毒`）+ 验毒/毒药选择子区。
   * `res://ui/scenes/DeductionPanel.tscn`：上方对手证言卡 + 下方 `GridContainer` 证物袋 + 底部确认出示按钮。
   * `res://battle/view/BattleView.tscn`：顶栏行动条 + 中央 `HBoxContainer`（我方 3×3 `GridContainer` | 中间战报 `ScrollContainer` 与独立调息按钮 | 敌方 3×3 `GridContainer`）+ 底栏角色检视与 4 招式卡，**彻底杜绝格子重叠与文字遮挡！**
   * `res://menus/scenes/MenusOverlay.tscn`：顶部 `TabBar`（人物/武学/经脉/装备/山河志/行脚图）+ 下方自适应双栏容器。
3. **铁打的 `mouse_filter` 交互卫生规范（彻底消灭点不到/吞点击/穿透 Bug）**：
   * 所有纯视觉层（`Weather`, `Labels`, `Director`, `SubViewportContainer`, 阴影、背景框、`Label`）一律强制 **`MOUSE_FILTER_IGNORE`**；
   * 所有弹窗根背景遮罩强制 **`MOUSE_FILTER_STOP`**（拦截点穿到背后地图）；
   * 所有可交互按钮/九宫格槽位保证最小点击热区 `>= 44×44px`，悬停仅改样式/高亮浮层，**严禁在 `mouse_entered` 回调里销毁或重建节点！**

---

## 七、分阶段稳健施工路线（防 GPT 一次性改炸工程！）

请 GPT 严格按 **4 个可独立验收的阶段** 顺序施工，每完成一阶段均用 `godot_console --check-only` 做静态校验：
1. **阶段 1（3D 世界骨架跑通）**：开启 `District` SubViewport 3D、建立 `Space3D` 坐标换算、`Camera3D` 36° 跟随与震屏、由 `district.ground/river/bridges` 生成真实带高差 3D 地形与水体、跑通 `Actors3D` 主角行走与真实阴影。
2. **阶段 2（古风 3D 建筑 + 光影气候）**：建立 6 套模块化汉风 3D 建筑（含屋顶平滑淡出、3D 旋转水车、3D 可开合宝箱、巡逻火把贴地扇形视野锥）与 4 套 `WorldEnvironment` 冷暖光影气候预设。
3. **阶段 3（全实体与导演演出对接）**：把 156 位居民、133 只动物、剧情点 NPC 接入 `ActorBillboard3D`；通过 `world_to_screen` 无缝对接 `Labels` 气泡与 `CutsceneDirector`（支持 3D 跳动/疾冲残影/3D 弹道特效与 3D 震屏）。
4. **阶段 4（静态 `.tscn` UI 容器全面重构）**：将 HUD、对话框、饮食三键盘、举证、九宫格战斗界面、养成菜单全部重构为静态 `.tscn` 自适应容器，严格执行 `mouse_filter` 规范，最后重新导出 Windows 版供制作人实机验收！
