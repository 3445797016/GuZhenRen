# 《蛊途》古月山寨 · 2.5D 自由探索

本分支是《蛊真人》同人游戏。用 Godot 打开项目，按 **F5** 直接站在家主阁前的广场上。可以先去逛集市，也可以从阁内石梯下到灵泉。移动时无剧情翻页，靠近地点后再按键交互。

![古月山寨广场实机画面](docs/village/plaza.jpg)

## 怎样逛山寨

| 操作 | 效果 |
| --- | --- |
| WASD、方向键或触屏摇杆 | 自由行走，按住 Shift 疾跑 |
| 左键点击地面或地名 | 自动绕行至落点或门前，手动移动、右键或 Esc 可取消 |
| M 或右上角舆图 | 选择目的地，金色表示当前目标 |
| G 或右上角蛊虫图鉴 | 按转数浏览、跨卷搜蛊、点大图细看，Esc 返回 |
| E、回车或点击交互按钮 | 在近处交谈、办事或进出溶洞 |
| 滚轮 | 调整远近 |
| 空格 | 炼蛊后在演武场发出月刃，自动瞄准最近的草人 |

![山寨舆图](docs/village/map.jpg)

## 蛊虫图鉴

![酒虫条目与客栈寻路实机画面](docs/village/atlas.jpg)

按 **G** 合卷或开卷。点击转数切卷，用滚轮、左右键或下方按钮翻页。输入蛊名可搜全部卷，回车结束输入。点击右侧图片放大，再点一下返回。读图期间角色暂停行走。

试着查找“酒虫”。右下方的寻路按钮会随进度指向客栈、青矛竹林或瀑后石缝。跨区时先走到家主阁或石梯，按 E 切换区域再选目的地。寻路只带你走到附近，任务仍需亲自交互。

12 张图谱共 275 个格子，另以项目原有立绘补录六转春秋蝉。卷次和题名依参考图整理，部分题签有歧义。同名异图各留一格，例如九转、十转的至尊仙胎蛊。仅供查阅的条目不会加入背包或战斗。

## 开窍与寻蛊

1. 在广场向上走，进家主阁，下石梯。穿过灵泉，到月兰花海开窍，再回南边的石梯。
2. 去学堂旁的蛊室领月光蛊，在舅父家取元石，到客栈买青竹酒。
3. 在后山竹林洒酒，循白光沿山溪走到瀑后石缝。回客栈炼蛊，再去演武场与学员互动，试练月刃。

![地下溶洞](docs/village/spring.jpg)

![后山溪流与瀑布](docs/village/grotto.jpg)

## 地图与存档

- [村落配置](data/guyue.json) 包含 16 个地标与 32 处建筑和摊位。五层家主阁、阁前广场、地下溶洞、学堂与蛊室相邻、吊脚竹楼等取材于原著。未交代的方位、距离与道路按游戏通行需求设计。大多数房屋在门前交互，能进入地下溶洞。
- 地图采用三维坡地、正交跟随镜头和分层绘制的角色及建筑。山寨内可自由行走。开窍、炼蛊、领取奖励等环节经过简化，任务顺序不限制街道通行。
- 探索进度自动保存在 `user://guyue_walk_v1.json`，独立于旧版进度。旧版剧情场景为 `res://scenes/qingmao/qingmao.tscn`，旧版战斗入口为 `res://scenes/render3d/lobby_3d.tscn`，均可用 F6 单独运行。

## 旧版战斗

基于 **Godot 4.7.2-stable** 开发的国风蛊修题材 **真 2.5D 透视肉鸽割草 + 营地大厅交互** 游戏（同时保留 **2D 俯视轻量模式** 与 **旧版回合制归档模式**，可自由切换）。

玩家扮演**方源**，自**青茅山古月山寨**悬崖石砖庭院出发，在立体牌坊试炼之门挑战兽潮、收集玉珠升级三选一、解锁新蛊与章节，并在图鉴石碑查阅全部 **78 只蛊虫** 的三维筛选与 **1~4 转动态效果演示**。

---

### 战斗与归档模式

1. **真 2.5D 透视模式（旧版战斗入口）**：`res://scenes/render3d/lobby_3d.tscn` ↔ `res://scenes/render3d/battle_3d.tscn`
   - `Node3D` 倾斜透视摄像机 + 抬高石砖庭院（立面厚度/四角暖灯/远山雾气/漂浮雾带）+ 2D Billboard 纸片人角色（`ALPHA_CUT_DISCARD`、贴地椭圆阴影、无实时阴影适配 WebGL2/手机端）。
   - 单 pass 2D `BattleHpOverlay2D` 投影血条与 `BattleDamageTextNode` 屏幕投影飘字（带 `is_position_behind()` 保护）。
   - 地面透视梯形四边外扩刷怪（`+1.00 ~ 1.75 m`），四边零穿帮且入场节奏均衡。
2. **2D 俯视轻量模式**：`res://scenes/lobby/survivor_lobby.tscn` ↔ `res://scenes/battle/survivor_battle.tscn`
   - 可在顶部栏 `2D 俯视大厅` / `2.5D 透视大厅` 按钮，或「道心石碑 → 设置 → 渲染模式」随时一键互切（偏好写入 `MetaProgress.settings.render_mode`）。
3. **旧版回合制模式（归档）**：`res://ui/main.tscn`
   - 在大厅「道心石碑 → 设置 → 旧版回合制模式（归档）」进入，完整保留初版模拟玩法。

---

## 核心玩法与特色

- **营地大厅（5 大交互设施）**：支持 `WASD`/方向键 + 双端 `TouchJoystick` 自由移动与小地图导航；靠近按 `E` / `空格` / `Enter` 或点击右下 `交互 · xxx`：**试炼之门**、**图鉴石碑**、**道心石碑（进度/音量/触控/渲染模式/旧版入口）**、**炼蛊台**、**传功长老**。
- **四种战斗模式**：
  - **普通试炼 / 精英试炼**：3 章配置（`第1章·青茅山`、`第2章·白骨山`、`第3章·三王山` / 三叉山），对象池复用、软性分离斥力、通关解锁新蛊并落盘存档。
  - **无尽生存**：开局自选已解锁主攻蛊，波次循环递增血量与速度缩放。
  - **试蛊靶场**：固定高血量木桩 + 移动练习怪开关 + 实时切蛊/1~4 转/白豕蛊被动 + **近 5 秒滚动 DPS 统计**。
- **完整「蛊虫图鉴」（78 只蛊）**：支持 **类型 + 标签 + 21 个实际有蛊流派** 三维叠加筛选与关键词搜索；右侧 `_draw()` **1~4 转动态演示画布**，一键设默认主攻或前往靶场测试。
- **零外部依赖程序化音效（`AudioManager`）**：纯内存合成 11 种 16-bit PCM `AudioStreamWAV`，带节流防爆音与音量/静音联动。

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
