# 项目：《蛊途》（暂定名）：2D 修仙 Roguelite 模拟游戏

## 项目简介
玩家扮演一名低阶蛊师，在一个充满算计的小山寨及周边区域求生、修炼。
- 蛊是活物，需要炼化和喂养，饿久了会死。
- 多只蛊可以组合成“合击”。
- 同一流派积累“道纹”可获得加成，冲突流派之间互相削弱。
- 角色死亡或寿尽后“轮回”回到起点，世界按相同种子重演。玩家保留“情报”（炼方、秘地、NPC 底细、关键事件），利用先知优势改变结局。

灵感来自网络小说的蛊修题材，**允许使用原著世界观设定、术语与专有名词**（项目代码标识符仍统一使用英文 `snake_case` / `PascalCase`）。

## 技术栈
- 引擎：Godot 4.x 稳定版（锁定版本：4.7.2-stable，创建项目后填写，之后不得擅自升级）
- 语言：GDScript，**必须写静态类型**（变量、参数、返回值）
- 测试：GUT（addons/gut）
- 数据：JSON 配置（data/ 目录）
- 版本管理：git

## 常用命令
```bash
# 首次导入资源
godot --headless --path . --import
# 运行全部测试
godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
# 运行游戏
godot --path .
```

## 目录结构
```
res://
├─ core/            # 纯逻辑，不依赖 Node 或场景，可无头测试
│  ├─ data/         # 配置加载与校验
│  ├─ sim/          # 时间、角色、蛊、世界模拟
│  ├─ combat/       # 战斗、合击匹配
│  ├─ modifiers/    # 修正值、Buff、道纹
│  ├─ ai/           # NPC 效用 AI
│  └─ save/         # 存档、轮回
├─ data/            # JSON 配置（全部游戏内容）
├─ autoload/        # 全局单例：EventBus、GameState、DataDB、Rng
├─ ui/              # 场景与界面脚本（只负责显示与输入）
├─ assets/          # 美术、音频（可用占位资源）
├─ tests/           # GUT 测试，目录结构与 core/ 对应
├─ tools/           # 平衡模拟等命令行工具
└─ docs/            # GDD.md、PROGRESS.md、DECISIONS.md、data_schema.md
```

## 架构铁律
1. **逻辑与表现分离**：core/ 下的类继承 RefCounted 或 Resource，禁止引用 Node、场景树或 UI。UI 通过 EventBus 信号接收状态变化，通过调用 core 的公开方法发出指令。
2. **数据驱动**：蛊、物品、合击、炼方、流派、天赋、地点、NPC、事件全部写在 data/*.json。代码里禁止硬编码具体内容（不能出现 `if gu_id == "xxx"` 这类写法）。新增内容应该只需要改 JSON。
3. **ID 规范**：配置 id 一律用小写 snake_case，全局唯一；配置之间用 id 互相引用；加载时校验引用是否完整，报错要给出文件名和字段路径。注意 Godot 解析 JSON 时整数会变成 float，加载器负责转换类型。
4. **确定性随机**：所有随机数都通过 Rng 服务获取（带种子，按用途分不同 stream，状态可序列化）。禁止直接调用 randi()、randf()、shuffle()。同样的种子加同样的操作序列，必须得到同样的结果。
5. **数值集中**：公式里的系数一律放在 data/balance.json，不写魔法数字。
6. **存档**：所有运行时状态都能序列化为 Dictionary，带 `save_version` 字段，并提供版本迁移函数。局内存档（run）和局外永久进度（meta）分开存储。
7. **时间推进**：世界以“天”为单位推进。所有随时间变化的系统都实现 `tick_day(ctx)`，调用顺序固定，并写入文档。

## 术语表（游戏内名称可改，代码标识固定）
| 概念 | 游戏内名称 | 代码标识 |
|---|---|---|
| 蛊 | 蛊 | Gu |
| 蛊师 | 蛊师 | GuMaster |
| 体内容纳蛊和能量的空间 | 空窍 | Aperture |
| 驱动蛊的能量 | 本元 / 真元 | Essence |
| 大境界 | 转（一转到九转，MVP 只做一到三转） | Rank |
| 小境界 | 初阶 / 中阶 / 高阶 / 巅峰 | SubStage |
| 资质 | 甲 / 乙 / 丙 / 丁 | Talent |
| 多蛊组合技 | 合击 / 杀招 | Combo |
| 合炼配方 | 炼方 / 蛊方 | Recipe |
| 流派 | 道 | Path |
| 流派积累 | 道纹 / 道痕 | DaoMark |
| 货币 | 灵石 / 元石 | SpiritStone |
| 死亡重来 | 轮回 | Rebirth |
| 跨世保留的知识 | 情报 | Intel |

> 2026-12-23 更新：经项目所有者确认，允许使用原著专有名词与设定（如 `春秋蝉`、`空窍`、`真元`、`杀招`、`蛊方`、`道痕`、`元石` 等）。现有代码标识（`Aperture`、`Essence`、`Recipe`、`Combo`、`DaoMark`、`SpiritStone`）与既有 JSON ID 保持不变以兼容存档与测试。

## 编码规范
- 文件名用 snake_case，`class_name` 用 PascalCase，常量用 UPPER_SNAKE。
- 标识符用英文；注释和玩家可见文本用中文。
- 玩家可见文本全部来自 data/ 或本地化表，不写死在代码里。
- 单个文件尽量不超过 400 行，超出就拆分。
- 公开方法要写简短的文档注释（##）。

## 工作流程（每个任务都必须遵守）
1. 开始前阅读 docs/GDD.md、docs/PROGRESS.md、docs/DECISIONS.md。
2. 先给出实施计划（改哪些文件、新增哪些类、怎么测试），再写代码。
3. 小步推进：每完成一个可测试的单元，就运行一次测试。
4. core/ 下的每个公开行为都要有 GUT 测试。修 bug 时，先写一个能复现问题的失败测试。
5. 任务完成后：运行全部测试并确保通过；更新 docs/PROGRESS.md（完成了什么、还没完成什么、已知问题）；给出建议的 git commit 信息。
6. 设计不明确时：小问题自己决定，并记录到 docs/DECISIONS.md（日期、问题、决定、理由）；影响玩法或架构的大问题，先问我。
7. 不修改与当前任务无关的文件；不擅自引入新插件或依赖；不允许靠删除或弱化测试让测试通过。
8. 美术一律先用占位（ColorRect、Label、简单图形），不因为美术阻塞开发。
