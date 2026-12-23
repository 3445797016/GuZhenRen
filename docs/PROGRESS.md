# 开发进度（PROGRESS）

## 当前阶段

- **已完成**：设计文档（GDD 定稿）、**阶段 1：项目骨架**、**阶段 2：配置数据层**、**阶段 3：角色与蛊的核心模拟**、**阶段 4：修正值与道纹**、**阶段 5：合击与回合制战斗**、**阶段 6：炼方合炼与推演**
- **下一步**：**阶段 7：NPC 与世界模拟**（`core/ai/`：NPC 实体与关系表、效用 AI、背叛阈值、屏幕外简化结算、世界/条件事件触发与 60 天确定性测试）

---

## 已完成内容

### 设计文档与规则（2026-12-23）
- 保存 [AGENTS.md](../AGENTS.md) 并锁定引擎版本为 `4.7.2-stable`。
- 定稿 [GDD.md](GDD.md)（MVP 范围，5 项核心设计问题已拍板）。
- 新建 [DECISIONS.md](DECISIONS.md) 记录设计与架构决策。

### 阶段 1：项目骨架（2026-12-23）
- 创建 Godot 4.7.2 项目配置 [project.godot](../project.godot)（`gl_compatibility`、`1280x720`、`canvas_items`）及标准 [.gitignore](../.gitignore)。
- 建立目录结构、安装 GUT `v9.7.1`，完成 [rng_service.gd](../core/sim/rng_service.gd)、四个 `autoload/`、占位主界面与 [test_rng_service.gd](../tests/core/sim/test_rng_service.gd)（7/7 通过）。

### 阶段 2：配置数据层（2026-12-23）
- 编写 [data_schema.md](data_schema.md)，完成 11 个类型化定义类、`core/data/` 校验加载器与跨表校验器、全部 10 个 MVP JSON 配置、`DataDB` 查询接口、主界面 `ErrorPanel` 及 [test_data_loader.gd](../tests/core/data/test_data_loader.gd)（7/7 通过）。

### 阶段 3：角色与蛊的核心模拟（2026-12-23）
- 完成纯逻辑 `core/sim/`（`GameCalendar`、`SimContext`、`GuInstance`、`GuMaster`、`GuLifecycleService`、`CultivationService`、`DayRunner`）、[game_state.gd](../autoload/game_state.gd) 信号桥接及 [test_core_sim.gd](../tests/core/sim/test_core_sim.gd)（8/8 通过）。

### 阶段 4：修正值与道纹（2026-12-23）
- 完成纯逻辑 `core/modifiers/`（`Modifier`、`StatBlock`、`BuffInstance`、`BuffManager`、`DaoMarkCalculator`），接入 `GuMaster` 并补充 [test_modifiers.gd](../tests/core/modifiers/test_modifiers.gd)（6/6 通过）。

### 阶段 5：合击与回合制战斗（2026-12-23）
- 完成纯逻辑 `core/combat/`（`ComboMatcher`、`CombatantState`、`EffectRegistry`、`CombatAI`、`CombatSession`）及 [test_combat.gd](../tests/core/combat/test_combat.gd)（5/5 通过）。

### 阶段 6：炼方合炼与推演（2026-12-23）
- 在 [sim_context.gd](../core/sim/sim_context.gd) 预留 `known_recipes` 情报集合（含序列化与 `recipe_learned` / `recipe_attempted` 信号），并在 [game_state.gd](../autoload/game_state.gd) 桥接至 `EventBus`。
- 实现 [recipe_service.gd](../core/sim/recipe_service.gd)（283 行）：
  - 已知炼方限制、成功率公式（主道纹 + 悟性加成并按 `balance.json` 钳制）、灵窍容量预检、扣除本元/材料/蛊（优先未炼化或指定 UID）及推进耗时天数。
  - 支持 `refund_partial`（主蛊损毁、普通材料按比例返还）与 `lose_all`（全部损毁）两种失败策略。
  - 支持自由组合推演（不损毁投入物，精确命中未知炼方按概率领悟且失败不泄密，未命中给出种类吻合度提示）。
- 新增 GUT 测试 [tests/core/sim/test_recipe_service.gd](../tests/core/sim/test_recipe_service.gd)（4/4 通过）。
- 全部 GUT 测试：**37/37 通过**（6 个测试脚本，363 断言，0 警告），主场景冒烟检查通过。

---

## 还没完成（后续阶段）

- 阶段 7：NPC 效用 AI、背叛与世界模拟（`core/ai/`）
- 阶段 8：存档、轮回与永久情报库（`core/save/`）
- 阶段 9：占位可玩界面与手动测试清单（`ui/`）
- 阶段 10：命令行平衡模拟工具（`tools/balance_sim.gd`）

---

## 已知问题 / 备注

- [core/sim/gu_master.gd](../core/sim/gu_master.gd)（431 行）与 [core/data/data_validation_helpers.gd](../core/data/data_validation_helpers.gd)（447 行）略超 400 行建议线，后续扩充时优先拆分。
- 当前容器为无头 Linux 环境，暂未做有窗口截图验收。
