# 《蛊途》

基于 **Godot 4.7.2** 开发的 2D 蛊修题材 Roguelite 模拟游戏（MVP）。

玩家扮演一名刚开灵窍、身染寒毒的低阶蛊师，在偏僻山寨「石芦寨」及周边险地中求生修炼：养蛊喂食以防饿毙，钻研道纹与流派冲突，搭配合击与推演炼方，周旋于各怀鬼胎的同寨之人之间。每次战死或寿尽后，世界按**相同种子**重演，玩家仅保留**前世情报**（炼方、秘地、NPC 底细、关键事件日程），凭先知优势步步破局。

> **原创声明**：本项目灵感来自蛊修题材，所有世界观、人名、地名、蛊名、炼方与事件名均为原创。

---

## 核心特色

- **活物养蛊与博弈**：蛊与配置定义分离，有独立饱食度、炼化进度与存活状态；需要消耗本元炼化、定期投喂主/替代食料，饥饿超限会死亡并化作残壳。
- **道纹与流派冲突**：围绕「烬 / 霜 / 苔」三道建立构筑张力——烬道与霜道互斥削弱，苔道中立互补；专修获高倍率道纹增益，双修也可借前期低道纹跨道合击搏取爆发。
- **回溯合击与回合制战斗**：多槽位合击支持按具体蛊 ID 或流派/标签/转数匹配（杜绝单只蛊重复占槽）；战斗采用可扩展的效果处理器注册表，完整支持伤害、治疗、护盾、Buff/持续效果、吸元/回元与驱散。
- **炼方合炼与自由推演**：未知炼方不可直接合炼；在推演界面自由放入材料与蛊组合，不损毁投入物，精确命中未知炼方时可按悟性概率领悟并永久记入情报。
- **NPC 效用 AI 与背叛**：每位 NPC 均为完整的 `GuMaster`，拥有贪婪/谨慎/忠诚/野心性格与关系表，每日按效用得分自主行动；背叛收益超过忠诚阈值时会告密或伏击，玩家不在场的节点冲突走战力平方胜率简化结算。
- **绝地短命与同种子轮回**：开局剩余寿元 450 天，资质按权重随机抽取（丁–甲），突破二/三转可续命；死亡或寿尽后仅保留情报重开，同种子世界日程与 NPC 走势完全可复现。
- **纯数据驱动与确定性架构**：全部内容配置于 `data/*.json`，内置跨表校验与全量错误收集；全部随机经过分流 `RngService`，存读档与战斗日志严格可复现。

---

## MVP 内容概览

| 类别 | 数量 | 说明 |
|---|---:|---|
| 流派（道） | 3 | `ember` 烬道、`frost` 霜道（互斥）、`moss` 苔道（中立） |
| 资质 | 4 | 丁（30%）/ 丙（40%）/ 乙（24%）/ 甲（6%）随机抽取 |
| 蛊 | 12 | 一至三转，每道 4 只，各有独立食料、饥饿速率与战斗效果 |
| 物品 | 15 | 12 种食料/炼材、2 种辅材（醒元散、续命线香）、死蛊残壳 |
| 合击 | 5 | 含单道主力、跨道「烬霜裂隙」与三蛊终局「炉渊青生」 |
| 炼方 | 4 | 1 个默认已知新手炼方 + 3 个可解锁/推演炼方 |
| 地点 | 9 | 石芦寨 + 8 个周边对称连通节点（含隐藏秘地「无名雾冢」） |
| NPC | 8 | 含寨主、嫡传、药庐管事、游商、巡山、散修、同届弟子与盗首 |
| 事件 | 17 | 11 个固定日期主线/周期事件 + 6 个条件随机事件 |
| 通关路线 | 2 | **破局执寨**（三转击败邵独眼）/ **远遁秘境**（探索无名雾冢取遗诏） |

---

## 技术栈

- **引擎**：Godot `4.7.2-stable`（已锁定，渲染器 `gl_compatibility`，基准分辨率 `1280x720`）
- **语言**：GDScript（强制静态类型：变量、参数、返回值）
- **测试框架**：[GUT](https://github.com/bitwes/Gut) `v9.7.1`（已内置于 `addons/gut/`）
- **配置格式**：JSON（`data/` 目录）
- **美术现状**：MVP 阶段使用纯占位 UI（`ColorRect` / `Label` / `ProgressBar` / 标准控件）

---

## 快速开始

### 环境要求
- 安装 **Godot 4.7.2-stable**（建议将可执行文件加入 `PATH` 为 `godot`）。

### 常用命令

```bash
# 1. 首次打开或命令行导入资源（生成 .uid 与全局类缓存）
godot --headless --path . --import

# 2. 运行游戏（本地图形环境）
godot --path .

# 3. 运行全部 GUT 无头单元测试
godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit

# 4. 运行命令行平衡模拟工具（结果导出至 tools/output/）
godot --headless --path . -s res://tools/balance_sim.gd -- --runs=200 --seed=1000 --strategy=balanced
```

`tools/balance_sim.gd` 支持的参数：
- `--runs=<N>`：模拟局数（默认 `200`）
- `--seed=<S>`：起始种子（默认 `1000`，第 `i` 局使用 `seed + i`）
- `--strategy=<name>`：自动策略，可选 `balanced` / `aggressive` / `cultivator`（默认 `balanced`）

输出文件（已加入 `.gitignore`）：
- `tools/output/balance_runs.csv`：每局存活天数、最高境界、死因/结局、灵石变化曲线、战斗胜负与使用次数。
- `tools/output/content_usage.csv`：各蛊与合击使用次数及胜率统计。

---

## 项目结构

```text
res://
├─ core/                  # 纯逻辑层（继承 RefCounted，零 Node / SceneTree / autoload 依赖）
│  ├─ data/               # JSON 加载器、全量跨表校验器与类型化定义（defs/）
│  ├─ sim/                # 日历、SimContext、GuMaster、GuInstance、修炼、炼方、事件、世界状态、RngService
│  ├─ modifiers/          # Modifier、StatBlock（固定顺序与缓存失效）、BuffManager、DaoMarkCalculator
│  ├─ combat/             # ComboMatcher、CombatantState、EffectRegistry、CombatAI、CombatSession
│  ├─ ai/                 # NpcState、NpcUtilityAI、OffscreenCombat、WorldAiSystem
│  └─ save/               # MetaProgress、SaveManager（v1->v2 迁移）、RebirthService
├─ data/                  # 10 个 JSON 配置文件（全部游戏内容与数值系数）
├─ autoload/              # 全局单例：EventBus、Rng、DataDB、GameState
├─ ui/                    # 占位界面（只负责展示、输入与监听 EventBus）
│  ├─ widgets/            # NodeMapView 节点地图组件
│  └─ panels/             # 标题、灵窍、角色、战斗、事件、炼方、情报、轮回结算面板
├─ tests/                 # GUT 单元测试与端到端冒烟测试（9 个测试脚本）
├─ tools/                 # 命令行平衡模拟工具 balance_sim.gd
├─ addons/gut/            # GUT v9.7.1 测试框架
├─ assets/                # 资源占位目录
└─ docs/                  # 设计、规范、决策与进度文档
```

---

## 架构设计要点

1. **逻辑与表现分离**：`core/` 不引用 `Node`、场景树、`EventBus`、`DataDB` 或 `GameState`；由 [core/sim/sim_context.gd](core/sim/sim_context.gd) 发射解耦信号，[autoload/game_state.gd](autoload/game_state.gd) 统一桥接到 `EventBus`。
2. **数据驱动与校验**：所有系数集中于 `data/balance.json`，启动时 `DataDB` 一次性收集全部配置错误（格式：`[文件名] 条目id.字段路径: 问题描述`），校验失败时在顶层红色 `ErrorPanel` 清晰展示而不崩溃。
3. **确定性随机**：禁止直接调用 `randi()` / `randf()` / `shuffle()`，所有随机均经由按用途分流的 [core/sim/rng_service.gd](core/sim/rng_service.gd)（UTF-8 FNV-1a 派生流种子，64 位状态转字符串避免 JSON 精度丢失）。
4. **固定每日推进顺序（`tick_day`）**：
   1. 日历递增与寿元扣减
   2. 按天 Buff 与修正值到期
   3. 本元自然恢复
   4. 蛊虫饥饿与饿死结算
   5. NPC 效用 AI、背叛判定与屏幕外冲突
   6. 世界与地点事件检查
   7. 生死与终局检查
5. **双存档与迁移**：局内（`user://save_run.json`）与局外永久情报（`user://save_meta.json`）分离存储，当前 `SAVE_VERSION = 2`，提供 `v1 -> v2` 迁移与损坏文件安全提示。
6. **属性修正公式**：若存在 `override` 则取最高优先级覆盖值；否则为
   `(Base + ΣFlat) × (1 + ΣPercentAdd) × ΠMultiply`，最后按属性上下限 clamp。

---

## 新增内容（仅改数据）

项目已支持在不修改代码的情况下新增内容。参照 [docs/data_schema.md](docs/data_schema.md) 编辑 `data/*.json`（注意 ID 全局唯一且为小写 `snake_case`），随后运行测试即可完成全量引用校验：

```bash
godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

---

## 文档索引

- [AGENTS.md](AGENTS.md) — 项目规则、术语表、编码规范与工作流
- [docs/GDD.md](docs/GDD.md) — MVP 游戏设计文档（已定稿）
- [docs/data_schema.md](docs/data_schema.md) — 10 个 JSON 配置文件字段与引用规范
- [docs/DECISIONS.md](docs/DECISIONS.md) — 关键设计与架构决策记录
- [docs/PROGRESS.md](docs/PROGRESS.md) — 分阶段开发进度、测试结果与已知问题
- [docs/manual_test_checklist.md](docs/manual_test_checklist.md) — 本地实机手动验收清单

---

## 当前状态与已知事项

- **完成度**：MVP 全部 10 个阶段均已完成并推送至 `main`。
- **自动化测试**：GUT **44/44 通过**（9 个测试脚本，415 断言，0 警告）。
- **待优化项**：
  1. `evt_final_crisis`（D340）当前未设宽限窗口且限定地点，部分对局可能绕开终局战，后续可通过调整 `data/events.json` 放宽触发。
  2. `tools/balance_sim.gd` 的自动玩家尚未主动前往高危地点/秘地或推演炼方，后续可增强策略以评估二、三转蛊及终局合击平衡性。
  3. 界面当前为占位控件且仅在无头 Linux 容器内完成冒烟验证，请按 [docs/manual_test_checklist.md](docs/manual_test_checklist.md) 在本地图形环境走查。
