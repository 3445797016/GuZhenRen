# 《蛊途》青茅山古月山寨（全分支合集主线）

本项目是基于 **Godot 4.7.2-stable** 开发的《蛊真人》同人 2D/2.5D 修仙游戏。当前 `main` 主分支已汇集全部功能分支，内置 **四大可玩模式** 且在游戏内 **一键双向互通**：

| 模式 | 入口场景 | 核心体验 | 独立存档 |
| --- | --- | --- | --- |
| **1. 古月山寨 · 2.5D 自由探索（默认 F5）** | `res://scenes/village/guyue.tscn` | 三维坡地山寨自由行走、16 处地面/溶洞地标、点击寻路、开窍与月刃演练 | `user://guyue_walk_v1.json` |
| **2. 青茅山重生篇 · 剧情与考核** | `res://scenes/qingmao/qingmao.tscn` | 第一卷开篇剧情抉择、6 处可回溯岔路、三刃考核与四夜养蛊凝元挑战 | `user://qingmao_v1.json` |
| **3. 2.5D / 2D 试炼营地 · 78 蛊图鉴 · 靶场** | `res://scenes/render3d/lobby_3d.tscn` ↔ `survivor_lobby.tscn` | 抬高石砖庭院、普通/精英/无尽兽潮、试蛊靶场（5 秒滚动 DPS）、78 蛊三维筛选与 1~4 转动态演示、2.5D↔2D 实时互切 | `user://save_meta.json` |
| **4. 南疆大地图模拟 · 任务寻路 · 炼蛊轮回** | `res://ui/main.tscn` | 9 处手绘详图、Dijkstra 最短赶路天数导航与地标预选、29 条任务、48 流派、活蛊喂养、合炼推演与春秋蝉先知轮回 | `user://save_run.json` / `save_meta.json` |

> **如何跨模式切换**：在默认主场景（古月山寨）右上角舆图框下方或展开舆图（`M`）底栏即可一键进入其余 3 个模式；各模式内均提供返回山寨与互切菜单（重生篇按 `Esc` 菜单、试炼营地经右上「返回」与「道心·设置」、南疆大地图在标题页直达）。

![古月山寨广场实机画面](docs/village/plaza.jpg)

## 模式一：古月山寨 · 2.5D 自由探索

| 操作 | 效果 |
| --- | --- |
| WASD、方向键或触屏摇杆 | 自由行走，按住 Shift 疾跑 |
| 左键点击地面或地名 | 自动绕行至落点或门前，手动移动、右键或 Esc 可取消 |
| G 或右上角蛊虫图鉴 | 按转数浏览、跨卷搜蛊、点大图细看，Esc 返回 |
| M 或右上角舆图 | 选择目的地（金色表示当前目标），底栏可直达其余三大模式 |
| E、回车或点击交互按钮 | 在近处交谈、办事或进出地下溶洞 |
| 滚轮 | 调整远近 |
| 空格 | 考核时看金带出刃，切磋时沿脚下金线出刃 |
| F | 夺魁后在演武场邀同窗切磋，再按一次退出 |
| 右键、J | 切磋时右键瞄准出刃，近身按 J 出拳打断蓄势 |
| T、R | 场外静修至满或消耗一块元石补充真元 |
| Q | 夺魁后用酒虫凝练，一次耗 20 初阶真元，得到 5 中阶真元 |

![山寨舆图](docs/village/map.jpg)

### 蛊虫图鉴

![酒虫条目与客栈寻路实机画面](docs/village/atlas.jpg)

按 **G** 合卷或开卷。点击转数切卷，用滚轮、左右键或下方按钮翻页。输入蛊名可搜全部卷，回车结束输入。点击右侧图片放大，再点一下返回。读图期间角色暂停行走。

试着查找“酒虫”。右下方的寻路按钮会随进度指向客栈、青矛竹林或瀑后石缝。跨区时先走到家主阁或石梯，按 E 切换区域再选目的地。寻路只带你走到附近，任务仍需亲自交互。

### 开窍与寻蛊流程

1. 在广场向上走，进家主阁，下石梯。穿过灵泉，到月兰花海开窍，再回南边的石梯。
2. 去学堂旁的蛊室领月光蛊，在舅父家取元石，到客栈买青竹酒。
3. 在后山竹林洒酒，循白光沿山溪走到瀑后石缝。回客栈炼蛊，再去演武场与学员互动，按 E 开始三刃考核。

![地下溶洞](docs/village/spring.jpg)

![后山溪流与瀑布](docs/village/grotto.jpg)

### 演武场 · 三刃考核

![演武场十米线与草人颈伤倒计时](docs/village/exam.jpg)

在十米线按 E 开考，金环标记当前草人。上方青色指针进入金带时按空格，趁倒计时未完，再次击中同一草人的颈部。三次出手算一轮，打空也耗一成真元。首刃打空、后两刃断颈可以复现方源的成绩。失败可再试，成功只奖一次十块元石，回学堂按 E 可再领当次三块补贴。

### 同窗切磋

![同窗锁定方向后的月刃预警](docs/village/spar.jpg)

夺魁后先按 T 恢复，再按两次 Q 凝出一成中阶真元。按 F 入场，同窗蓄势时会锁定蓝线，横移避开后可用鼠标右键点向对手。月刃沿直线飞出，有效距离十米。中阶真元足够时优先使用，初阶和中阶不可拼成一刃。

双方真元有限。近身按 J 出拳，不耗真元，也可以打断对手的蓄势。先耗尽架势的一方落败，越出金框结束对练。按 M 或 G 暂停交手。重进场景会保留已用的真元、元石与已取得的奖励，未完成的考核和切磋重新开始。

---

## 模式二：青茅山重生篇（剧情 / 三刃考核 / 四夜修行）

- 覆盖重生开窍、争产、寻酒虫、花酒遗藏、春秋蝉苏醒、炼蛊头名、月刃考核与四夜养蛊凝元挑战，支持随时回溯重选；按 `Esc` 呼出菜单可无缝切换至古月山寨、试炼营地或南疆大地图。

---

## 模式三：2.5D / 2D 试炼营地 · 78 蛊图鉴 · 试蛊靶场

1. **真 2.5D 透视模式（默认试炼入口）**：`res://scenes/render3d/lobby_3d.tscn` ↔ `res://scenes/render3d/battle_3d.tscn`
   - `Node3D` 倾斜透视摄像机 + 抬高石砖庭院（立面厚度/四角暖灯/远山雾气/漂浮雾带）+ 2D Billboard 纸片人角色（`SurvivorHeroMotion` 位移步态、`ALPHA_CUT_DISCARD`、贴地椭圆阴影、无实时阴影适配 WebGL2/手机端）。
   - 单 pass 2D `BattleHpOverlay2D` 投影血条与 `BattleDamageTextNode` 屏幕投影飘字（带 `is_position_behind()` 保护）。
   - 地面透视梯形四边外扩刷怪（`+1.00 ~ 1.75 m`），四边零穿帮且入场节奏均衡。
2. **2D 俯视轻量模式**：`res://scenes/lobby/survivor_lobby.tscn` ↔ `res://scenes/battle/survivor_battle.tscn`
   - 可在顶部栏 `2D 俯视` / `2.5D 透视大厅` 按钮，或「道心石碑 → 设置 → 渲染模式」随时一键互切（偏好写入 `MetaProgress.settings.render_mode`）。
3. **核心试炼特色**：
   - **营地大厅（5 大交互设施）**：支持 `WASD`/方向键 + 双端 `TouchJoystick` 自由移动与小地图导航；靠近按 `E` / `空格` / `Enter` 或点击右下 `交互 · xxx`：**试炼之门**、**图鉴石碑**、**道心石碑（进度/音量/触控/渲染模式/全模式切换）**、**炼蛊台**、**传功长老**。
   - **四种战斗模式**：**普通试炼 / 精英试炼**（3 章）、**无尽生存**（开局自选主攻蛊）、**试蛊靶场**（固定木桩 + 可开关移动怪 + 实时切蛊/1~4 转/近 5 秒滚动 DPS 统计）。
   - **完整「蛊虫图鉴」（78 只蛊）**：支持 **类型 + 标签 + 21 个实际有蛊流派** 三维叠加筛选与关键词搜索；右侧 `_draw()` **1~4 转动态演示画布**，一键设默认主攻或前往靶场测试。
   - **零外部依赖程序化音效（`AudioManager`）**：纯内存合成 11 种 16-bit PCM `AudioStreamWAV`，带节流防爆音与音量/静音联动。

---

## 模式四：南疆大地图模拟（任务寻路 / 炼蛊 / NPC / 轮回）

- 入口 `res://ui/main.tscn`，保留全部 MVP 模拟玩法与后续扩展：
  - **任务最短路线指引（`TravelRoute`）**：按道路赶路天数做 Dijkstra 最短路径规划，在大地图展示下一站箭头与总耗时，自动预选局部详图地标，支持逐段赶路不跳过沿途事件。
  - **完整蛊修生态**：9 处手绘局部详图、48 道流派与道痕冲突、78 只蛊虫（含内测沉睡本命六转「春秋蝉」）、20 张炼方与推演、NPC 效用 AI 与供给账本、29 条主线/角色任务、D135 试玩线与同种子先知轮回。

---

## 技术栈与常用命令

- **引擎**：Godot `4.7.2-stable`（锁定版本，`gl_compatibility`，基准 `1280×720`，`canvas_items` + `expand`）
- **语言**：GDScript（强制静态类型）
- **测试**：GUT `v9.7.1`（`addons/gut/`）

```bash
# 1. 首次导入资源
godot --headless --path . --import

# 2. 启动游戏（默认进入古月山寨）
godot --path .

# 3. 直达特定场景
godot --path . res://scenes/render3d/battle_3d.tscn
godot --path . res://scenes/lobby/survivor_lobby.tscn   # 2D 俯视轻量版
godot --path . res://scenes/battle/survivor_battle.tscn
godot --path . res://ui/main.tscn                       # 旧版回合制归档模式

# 4. 运行全部 GUT 单元测试
godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

---

## 目录结构（精简）

```text
res://
├─ core/
│  ├─ survivors/        # 纯逻辑：敌人/波次/章节加载、状态机、刷怪器、数学、升级、规则、DPS、图鉴筛选
│  ├─ data/             # 主数据加载器与 78 蛊/48 流派/炼方/任务定义
│  ├─ sim/              # 确定性 RngService 与旧回合制世界模拟
│  ├─ combat/ / ai/ / modifiers/  # 旧版回合制纯逻辑（保留归档）
│  └─ save/             # MetaProgress（SAVE_VERSION = 4）与 SaveManager（v1->v4 迁移）
├─ data/                # JSON 配置（gu/paths/enemies/waves/chapters/recipes/quests 等）
├─ autoload/            # EventBus、Rng、DataDB、GameState、AudioManager
├─ scenes/
│  ├─ render3d/         # 真 2.5D 透视层（坐标/视锥梯形工具、程序化纹理缓存、大厅3D、战场3D、Billboard 实体、2D 投影血条）
│  ├─ lobby/            # 2D 俯视大厅、共用的小地图/试炼之门/道心设置弹窗/图鉴面板与 1~4 转演示
│  ├─ battle/           # 2D 俯视战斗、通用对象池 ObjectPool、共用 HUD/弹窗/飘字与 VFX
│  └─ widgets/          # 双端虚拟摇杆 TouchJoystick
├─ ui/                  # 旧版回合制界面（归档保留）
├─ assets/art/          # 18 张无水印手绘水墨底图与蛊虫徽章
├─ tests/               # GUT 全量测试（含 2D / 3D 压测）
└─ docs/                # GDD / PROGRESS / DECISIONS / EXPORT_GUIDE / gu_catalog
```

---

## 文档索引

- [docs/EXPORT_GUIDE.md](docs/EXPORT_GUIDE.md) — Windows `.exe` / Android `.apk` / Web HTML5 导出指引
- [docs/PROGRESS.md](docs/PROGRESS.md) — 分阶段进度、测试结果与压测数据
- [docs/DECISIONS.md](docs/DECISIONS.md) — 关键架构与设计决策记录
- [docs/gu_catalog.md](docs/gu_catalog.md) — 流派与蛊虫总表
- [AGENTS.md](AGENTS.md) — 项目工程规范
