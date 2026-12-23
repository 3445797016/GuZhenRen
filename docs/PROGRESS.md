# 开发进度（PROGRESS）

## 当前阶段

- **已完成**：设计文档（GDD 定稿）、**阶段 1：项目骨架**、**阶段 2：配置数据层**
- **下一步**：**阶段 3：角色与蛊的核心模拟**（`core/sim/`：时间系统与固定 `tick_day(ctx)` 顺序、`GuMaster`、`GuInstance`、炼化/喂养/饿死、境界突破、序列化与 GUT 测试）

---

## 已完成内容

### 设计文档与规则（2026-12-23）
- 保存 [AGENTS.md](../AGENTS.md) 并锁定引擎版本为 `4.7.2-stable`。
- 定稿 [GDD.md](GDD.md)（MVP 范围，5 项核心设计问题已拍板）。
- 新建 [DECISIONS.md](DECISIONS.md) 记录设计与架构决策。

### 阶段 1：项目骨架（2026-12-23）
- 创建 Godot 4.7.2 项目配置 [project.godot](../project.godot)（`gl_compatibility`、`1280x720`、`canvas_items`）及标准 [.gitignore](../.gitignore)。
- 按 `AGENTS.md` 建立完整目录结构并安装 GUT `v9.7.1` 至 `addons/gut/`。
- 完成 [core/sim/rng_service.gd](../core/sim/rng_service.gd)、四个 `autoload/`、占位主界面及 [test_rng_service.gd](../tests/core/sim/test_rng_service.gd)（7/7 通过）。

### 阶段 2：配置数据层（2026-12-23）
- 编写 [data_schema.md](data_schema.md)，定义全部 10 个 JSON 配置文件字段、类型、范围与跨表引用约束。
- 新增 11 个类型化只读定义类（`core/data/defs/`）：`EffectDef`、`PathDef`、`TalentDef`、`ItemDef`、`GuDef`、`ComboDef`、`RecipeDef`、`LocationDef`、`NpcDef`、`EventDef`、`BalanceDef`。
- 实现纯逻辑校验加载体系（`core/data/`）：
  - [data_tables.gd](../core/data/data_tables.gd)（类型化容器与排序遍历）
  - [data_validation_helpers.gd](../core/data/data_validation_helpers.gd)（必填/类型/精确整数转换/范围/全局唯一 `snake_case` ID/统一错误格式 `[文件名] 条目id.字段路径: 问题描述`）
  - [data_table_parsers.gd](../core/data/data_table_parsers.gd) 与 [data_world_parsers.gd](../core/data/data_world_parsers.gd) 与 [data_balance_parser.gd](../core/data/data_balance_parser.gd)
  - [data_cross_ref_validator.gd](../core/data/data_cross_ref_validator.gd)（一次性收集全部跨表引用错误）
  - [data_loader.gd](../core/data/data_loader.gd)
- 填入全部 MVP 内容数据（`data/` 共 10 个 JSON 文件）：
  - 3 流派（`paths.json`）、4 资质（`talents.json`）、15 物品（`items.json`）、12 蛊（`gu.json`）、5 合击（`combos.json`）、4 炼方（`recipes.json`）、9 地点对称连通图（`locations.json`）、8 名 NPC（`npcs.json`）、17 事件（11 主线/周期 + 6 条件，`events.json`）、全局系数（`balance.json`）。
- 接入 [autoload/data_db.gd](../autoload/data_db.gd) 自动加载与类型化查询（`get_path_def` 避开 `Node.get_path()` 冲突）；在 [ui/main.tscn](../ui/main.tscn) / [ui/main.gd](../ui/main.gd) 增加默认隐藏的 `ErrorPanel` 显示校验失败信息。
- 编写 [tests/core/data/test_data_loader.gd](../tests/core/data/test_data_loader.gd)（7/7 通过），覆盖正常加载与计数、地点图对称与全可达、DataDB 类型化查询、缺字段与小数拒收、同表/跨表重复 ID 与非法命名、单次收集全部跨表错误、非法 JSON 语法。
- 全部 GUT 测试：**14/14 通过**（144 断言）。
- 故意改坏 `data/gu.json` 引用启动检查：终端输出精确 `ERROR: [gu.json] ember_spark.food_item_id: 引用的物品 "broken_food_ref" 不存在`（随后已恢复 `data/gu.json`）。

---

## 还没完成（后续阶段）

- 阶段 3：角色与蛊的核心模拟（`core/sim/`）
- 阶段 4：修正值与道纹（`core/modifiers/`）
- 阶段 5：合击与回合制战斗（`core/combat/`）
- 阶段 6：炼方合炼与推演
- 阶段 7：NPC 效用 AI、背叛与世界模拟（`core/ai/`）
- 阶段 8：存档、轮回与永久情报库（`core/save/`）
- 阶段 9：占位可玩界面与手动测试清单（`ui/`）
- 阶段 10：命令行平衡模拟工具（`tools/balance_sim.gd`）

---

## 已知问题 / 备注

- [core/data/data_validation_helpers.gd](../core/data/data_validation_helpers.gd) 当前 447 行（略超 400 行建议线），后续如需扩充校验逻辑再拆分出 `effect_parser` 或 `array_helpers`。
- 当前容器为无头 Linux 环境，暂未做有窗口截图验收；`ErrorPanel` 渲染可在本地 `godot --path .` 查看。
