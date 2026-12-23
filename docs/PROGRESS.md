# 开发进度（PROGRESS）

## 当前阶段

- **已完成**：设计文档（GDD 定稿）、**阶段 1：项目骨架**、**阶段 2：配置数据层**、**阶段 3：角色与蛊的核心模拟**
- **下一步**：**阶段 4：修正值与道纹**（`core/modifiers/`：`Modifier`、`StatBlock` 固定计算顺序与缓存失效、道纹与流派冲突倍率、Buff 施加/到期/驱散，并接入 `GuMaster`）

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
- 实现纯逻辑模拟模块（`core/sim/`，零 `Node`/`EventBus`/`DataDB` 依赖，全部文件 ≤ 368 行）：
  - [game_calendar.gd](../core/sim/game_calendar.gd)：年/月/日历法与推进。
  - [sim_context.gd](../core/sim/sim_context.gd)：集中配置表、随机流、日历、确定性 UID/炼化序号计数、解耦信号与 `tick_day` 钩子。
  - [gu_instance.gd](../core/sim/gu_instance.gd)：与 `GuDef` 分离的运行时实例，含饥饿下降、`satiety <= threshold` 与 `satiety == 0` 双倍加速致死边界、喂食清零与序列化。
  - [gu_master.gd](../core/sim/gu_master.gd)：资质随机抽取、转数/小境界、灵窍容量、本元上限与恢复、道纹表、主修流派平局判定、延寿道具使用、灵石回元与 JSON 无损序列化。
  - [gu_lifecycle_service.gd](../core/sim/gu_lifecycle_service.gd)：获取（槽位上限）、炼化（转数限制、跨一转效率减半与反噬掉血、实际剩余消耗钳制、道纹奖励）、主/替代食料喂养与饿死掉落残壳。
  - [cultivation_service.gd](../core/sim/cultivation_service.gd)：日常修炼、小境界晋升、大境界冲关（保底、数据驱动辅材上限、成功续命与道纹奖励、失败扣进度/扣血/5 天经脉震荡减益）。
  - [day_runner.gd](../core/sim/day_runner.gd)：严格按 GDD 7 步顺序执行 `tick_day(ctx)` 与可中断多日推进 `advance_days()`。
- 更新 [autoload/game_state.gd](../autoload/game_state.gd) 持有运行时并把 `SimContext` 信号桥接至 `EventBus`。
- 新增 GUT 测试 [tests/core/sim/test_core_sim.gd](../tests/core/sim/test_core_sim.gd)（8/8 通过）。
- 全部 GUT 测试：**22/22 通过**（3 个测试脚本，231 断言，0 警告），主场景冒烟检查通过。

---

## 还没完成（后续阶段）

- 阶段 4：修正值与道纹（`core/modifiers/`）
- 阶段 5：合击与回合制战斗（`core/combat/`）
- 阶段 6：炼方合炼与推演
- 阶段 7：NPC 效用 AI、背叛与世界模拟（`core/ai/`）
- 阶段 8：存档、轮回与永久情报库（`core/save/`）
- 阶段 9：占位可玩界面与手动测试清单（`ui/`）
- 阶段 10：命令行平衡模拟工具（`tools/balance_sim.gd`）

---

## 已知问题 / 备注

- [core/sim/gu_master.gd](../core/sim/gu_master.gd) 当前以 `break_debuff_days` / `break_debuff_penalty` 临时承接冲关失败的「经脉震荡」减益，阶段 4 将迁移至统一 Buff / `Modifier` 系统。
- [core/data/data_validation_helpers.gd](../core/data/data_validation_helpers.gd) 当前 447 行（略超 400 行建议线），后续如需扩充可再拆分。
- 当前容器为无头 Linux 环境，暂未做有窗口截图验收。
