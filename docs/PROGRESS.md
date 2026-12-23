# 开发进度（PROGRESS）

## 当前阶段

- **已完成**：设计文档（GDD 定稿）、**阶段 1：项目骨架**、**阶段 2：配置数据层**、**阶段 3：角色与蛊的核心模拟**、**阶段 4：修正值与道纹**
- **下一步**：**阶段 5：合击与回合制战斗**（`core/combat/`：合击槽位回溯匹配、先手与回合循环、可扩展效果处理器注册表、敌方 AI、结构化战斗日志与确定性复现测试）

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
- 编写 [data_schema.md](data_schema.md)，定义全部 10 个 JSON 表字段、类型、范围与跨表引用约束。
- 完成 `core/data/defs/` 11 个定义类、`core/data/` 校验加载器与跨表校验器、全部 10 个 MVP JSON 文件（`data/`）、[data_db.gd](../autoload/data_db.gd) 类型化查询、主界面 `ErrorPanel` 以及 [test_data_loader.gd](../tests/core/data/test_data_loader.gd)（7/7 通过）。

### 阶段 3：角色与蛊的核心模拟（2026-12-23）
- 完成纯逻辑 `core/sim/`（`GameCalendar`、`SimContext`、`GuInstance`、`GuMaster`、`GuLifecycleService`、`CultivationService`、`DayRunner`）、[game_state.gd](../autoload/game_state.gd) 信号桥接及 [test_core_sim.gd](../tests/core/sim/test_core_sim.gd)（8/8 通过）。

### 阶段 4：修正值与道纹（2026-12-23）
- 实现纯逻辑修正值与道纹系统（`core/modifiers/`）：
  - [modifier.gd](../core/modifiers/modifier.gd)：`flat` / `percent_add` / `multiply` / `override` 四种运算、`permanent` / `turns` / `days` 持续时间、`stack` / `highest` / `refresh` 叠加规则与标签/优先级。
  - [stat_block.gd](../core/modifiers/stat_block.gd)：固定顺序计算（`override` 优先，否则 `(Base+ΣFlat)×(1+ΣPercentAdd)×ΠMultiply` 后按边界 clamp）、缓存与失效机制（`recompute_count` 可验证），`INF`/`-INF` 边界 JSON 无损序列化。
  - [buff_instance.gd](../core/modifiers/buff_instance.gd) 与 [buff_manager.gd](../core/modifiers/buff_manager.gd)：Buff 施加、叠加/取最高/刷新、按回合与按天到期、按标签/`all` 驱散、`consume_buff` 及与 `StatBlock` 的安全同步。
  - [dao_mark_calculator.gd](../core/modifiers/dao_mark_calculator.gd)：依据 `balance.json` 与 `paths.json` 计算本道纹增益、冲突道纹减益、上下界钳制、`hybrid_average` 混合合击与 `universal_bonus`。
- 接入 `GuMaster`（`stat_block`、`buffs`、`sync_base_stats`、`get_dao_mult`、`get_combo_dao_mult`、`apply_meridian_shock`），彻底移除阶段 3 临时的 `break_debuff_days` / `break_debuff_penalty` 字段。
- 在 [sim_context.gd](../core/sim/sim_context.gd) 与 [game_state.gd](../autoload/game_state.gd) 补齐 `buff_applied`、`buff_expired`、`stats_dirty` 信号桥接。
- 新增 GUT 测试 [tests/core/modifiers/test_modifiers.gd](../tests/core/modifiers/test_modifiers.gd)（6/6 通过）。
- 全部 GUT 测试：**28/28 通过**（4 个测试脚本，276 断言，0 警告），主场景冒烟检查通过。

---

## 还没完成（后续阶段）

- 阶段 5：合击与回合制战斗（`core/combat/`）
- 阶段 6：炼方合炼与推演
- 阶段 7：NPC 效用 AI、背叛与世界模拟（`core/ai/`）
- 阶段 8：存档、轮回与永久情报库（`core/save/`）
- 阶段 9：占位可玩界面与手动测试清单（`ui/`）
- 阶段 10：命令行平衡模拟工具（`tools/balance_sim.gd`）

---

## 已知问题 / 备注

- [core/sim/gu_master.gd](../core/sim/gu_master.gd) 接入 `StatBlock` / `BuffManager` 后约 430 行，与 [core/data/data_validation_helpers.gd](../core/data/data_validation_helpers.gd)（447 行）略超 400 行建议线，后续扩充时优先拆分。
- 当前容器为无头 Linux 环境，暂未做有窗口截图验收。
