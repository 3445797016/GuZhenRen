# 开发进度（PROGRESS）

## 当前阶段

- **已完成**：设计文档（GDD 定稿）、**阶段 1：项目骨架**、**阶段 2：配置数据层**、**阶段 3：角色与蛊的核心模拟**、**阶段 4：修正值与道纹**、**阶段 5：合击与回合制战斗**
- **下一步**：**阶段 6：炼方合炼与推演**（`core/sim/recipe_service.gd`：输入检查、成功率、成功/失败返还、未知炼方锁定、自由组合推演领悟与测试）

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
- 实现纯逻辑战斗层（`core/combat/`，全部文件 ≤ 270 行）：
  - [combo_matcher.gd](../core/combat/combo_matcher.gd)：槽位回溯匹配（防止单只蛊多槽冲突、支持两只同 ID 实例、按流派/标签/最低转数匹配）、单蛊与合击本元消耗计算、可用/不可用状态与原因说明。
  - [combatant_state.gd](../core/combat/combatant_state.gd)：护盾吸收与到期、防御姿态、单场战斗饱食度损耗上限。
  - [effect_registry.gd](../core/combat/effect_registry.gd)：可扩展效果处理器注册表（内置 `damage`、`heal`、`shield`、`apply_buff`、`drain_essence`、`restore_essence`、`dispel`，支持 `consume_buff` 与 `burn_reflect`），共用 `calculate_damage()` 伤害公式。
  - [combat_ai.gd](../core/combat/combat_ai.gd)：优先级为 击杀 > 可施展合击 > 性价比最高单蛊 > 防御；预估不消耗随机流。
  - [combat_session.gd](../core/combat/combat_session.gd)：先手判定、回合循环、行动校验（本元不足不推进回合）、标签驱动持续效果结算、逃跑控制与结构化战斗日志。
- 在 [sim_context.gd](../core/sim/sim_context.gd) 与 [game_state.gd](../autoload/game_state.gd) 补齐 `combat_started`、`combat_log_added`、`combat_ended` 信号桥接。
- 新增 GUT 测试 [tests/core/combat/test_combat.gd](../tests/core/combat/test_combat.gd)（5/5 通过）。
- 全部 GUT 测试：**33/33 通过**（5 个测试脚本，314 断言，0 警告），主场景冒烟检查通过。

---

## 还没完成（后续阶段）

- 阶段 6：炼方合炼与推演
- 阶段 7：NPC 效用 AI、背叛与世界模拟（`core/ai/`）
- 阶段 8：存档、轮回与永久情报库（`core/save/`）
- 阶段 9：占位可玩界面与手动测试清单（`ui/`）
- 阶段 10：命令行平衡模拟工具（`tools/balance_sim.gd`）

---

## 已知问题 / 备注

- [core/sim/gu_master.gd](../core/sim/gu_master.gd)（431 行）与 [core/data/data_validation_helpers.gd](../core/data/data_validation_helpers.gd)（447 行）略超 400 行建议线，后续扩充时优先拆分。
- 当前容器为无头 Linux 环境，暂未做有窗口截图验收。
