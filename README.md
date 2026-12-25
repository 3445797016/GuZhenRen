# 《蛊途》

基于 **Godot 4.7.2-stable** 开发的国风蛊修题材 **2D 斜俯视伪 2.5D 肉鸽割草 + 营地大厅交互** 游戏（同时归档保留初版回合制模拟模式）。

玩家扮演**方源**，自**青茅山古月山寨**石砖庭院出发，在试炼之门挑战兽潮、收集玉珠升级三选一、解锁新蛊与章节，并在图鉴石碑查阅全部 **78 只蛊虫** 的三维筛选与 **1~4 转动态效果演示**。

---

## 核心玩法与特色

- **营地大厅（默认主场景 `res://scenes/lobby/survivor_lobby.tscn`）**：
  - 2D 斜俯视伪 2.5D（`y_sort_enabled` 纵深遮挡 + 石台立面 + 投影）暗绿石板庭院，支持 `WASD`/方向键 + 双端 `TouchJoystick` 自由移动与小地图导航。
  - 5 大可交互设施（靠近按 `E` / `空格` / `Enter` 或点击右下 `交互 · xxx`）：**试炼之门**、**图鉴石碑**、**道心石碑（进度/音量/触控开关/旧版回合制归档入口）**、**炼蛊台**、**传功长老**。
- **四种战斗模式（`res://scenes/battle/survivor_battle.tscn`）**：
  - **普通试炼 / 精英试炼**：3 章配置（`第1章·青茅山`、`第2章·白骨山`、`第3章·三王山` / 三叉山），外环 `750~860 px` 防穿帮刷怪、对象池复用、软性分离斥力、通关解锁新蛊并写入永久存档。
  - **无尽生存**：开局自选已解锁主攻蛊，波次循环递增血量与速度缩放。
  - **试蛊靶场**：固定高血量木桩 + 移动练习怪开关 + 实时切蛊/1~4 转/白豕蛊被动 + **近 5 秒滚动 DPS 统计**。
- **完整「蛊虫图鉴」（78 只蛊）**：
  - 支持 **类型 + 标签 + 21 个实际有蛊流派** 三维叠加筛选与关键词搜索，区分精配实装与图鉴预览。
  - 右侧 `_draw()` **1~4 转动态演示画布**（弹道穿透/霜环/血雾/召唤灵犬/光环/春秋蝉光阴涟漪），一键设默认主攻或前往靶场测试。
- **零外部依赖程序化音效（`AudioManager`）**：纯内存合成 PCM `AudioStreamWAV`（点击、出招、命中/暴击、拾珠、升级、受伤、胜负），带节流防爆音与音量/静音联动。
- **视觉与打击感精修**：飘动水墨山雾微尘、椭圆脚底投影、行走起伏、受击闪白、暴击弹性飘字、受击/首领击杀屏幕微震、升级金色涟漪、经验珠磁吸拖尾、低血量（`< 30%`）边缘红脉警示。
- **旧版回合制模式归档**：完整保留原回合制模拟玩法（`res://ui/main.tscn`），可在大厅「道心 / 设置 → 旧版回合制模式（归档）」进入。

---

## 技术栈与常用命令

- **引擎**：Godot `4.7.2-stable`（锁定版本，`gl_compatibility`，基准 `1280×720`，`canvas_items` + `expand`）
- **语言**：GDScript（强制静态类型）
- **测试**：GUT `v9.7.1`（`addons/gut/`）

```bash
# 1. 首次导入资源
godot --headless --path . --import

# 2. 启动游戏（默认进入营地大厅）
godot --path .

# 3. 直达特定场景
godot --path . res://scenes/battle/survivor_battle.tscn
godot --path . res://ui/main.tscn   # 旧版回合制归档模式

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
│  ├─ lobby/            # 营地大厅、设施节点、小地图、试炼之门、图鉴面板与 1~4 转演示
│  ├─ battle/           # 割草战斗场景、对象池、靶场控制器、HUD、弹窗、低血警示与 VFX
│  └─ widgets/          # 双端虚拟摇杆 TouchJoystick
├─ ui/                  # 旧版回合制界面（归档保留）
├─ assets/art/          # 18 张无水印手绘水墨底图与蛊虫徽章
├─ tests/               # GUT 全量测试与性能压测
└─ docs/                # GDD / PROGRESS / DECISIONS / EXPORT_GUIDE / gu_catalog
```

---

## 文档索引

- [docs/EXPORT_GUIDE.md](docs/EXPORT_GUIDE.md) — Windows `.exe` / Android `.apk` / Web HTML5 导出指引
- [docs/PROGRESS.md](docs/PROGRESS.md) — 分阶段进度、测试结果与压测数据
- [docs/DECISIONS.md](docs/DECISIONS.md) — 关键架构与设计决策记录
- [docs/gu_catalog.md](docs/gu_catalog.md) — 流派与蛊虫总表
- [AGENTS.md](AGENTS.md) — 项目工程规范
