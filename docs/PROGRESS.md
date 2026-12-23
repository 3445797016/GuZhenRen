# 开发进度（PROGRESS）

## 当前阶段

- **全部 MVP 阶段（阶段 1–10）已完成！**
- 后续可根据平衡模拟报告与手动走查反馈，通过调整 `data/balance.json` 与 `data/*.json` 迭代体验，或替换占位美术。

---

## 已完成内容

### 设计文档与规则（2026-12-23）
- 保存 [AGENTS.md](../AGENTS.md) 并锁定引擎版本为 `4.7.2-stable`。
- 定稿 [GDD.md](GDD.md)（5 项核心问题已拍板）与 [DECISIONS.md](DECISIONS.md)。

### 阶段 1–6（2026-12-23）
- **阶段 1**：Godot 4.7.2 + GUT v9.7.1 项目骨架、`RngService`、四个 `autoload/`、空主界面。
- **阶段 2**：[data_schema.md](data_schema.md)、11 个类型化定义类、`core/data/` 全量校验加载与跨表校验器、10 个 MVP JSON 文件、`DataDB` 与启动错误面板。
- **阶段 3**：`core/sim/`（`GameCalendar`、`SimContext`、`GuInstance`、`GuMaster`、`GuLifecycleService`、`CultivationService`、`DayRunner`）与信号桥接。
- **阶段 4**：`core/modifiers/`（`Modifier`、`StatBlock`、`BuffInstance`、`BuffManager`、`DaoMarkCalculator`）并迁移 `meridian_shock` 减益。
- **阶段 5**：`core/combat/`（`ComboMatcher`、`CombatantState`、`EffectRegistry`、`CombatAI`、`CombatSession`）与结构化确定性日志。
- **阶段 6**：[recipe_service.gd](../core/sim/recipe_service.gd)（已知炼方限制、成功率、部分返还/全毁与自由推演领悟）。

### 阶段 7：NPC 与世界模拟（2026-12-23）
- `core/ai/`：[npc_state.gd](../core/ai/npc_state.gd)、[npc_utility_ai.gd](../core/ai/npc_utility_ai.gd)（效用评分与背叛阈值）、[offscreen_combat.gd](../core/ai/offscreen_combat.gd)（战力平方胜率公式）、[world_ai_system.gd](../core/ai/world_ai_system.gd)。
- `core/sim/`：[world_state.gd](../core/sim/world_state.gd)、[event_service.gd](../core/sim/event_service.gd)、[world_actions.gd](../core/sim/world_actions.gd)。
- 测试：[test_world_and_ai.gd](../tests/core/ai/test_world_and_ai.gd)（3/3 通过，含 60 天同种子确定性验证）。

### 阶段 8：存档与轮回（2026-12-23）
- `core/save/`：[meta_progress.gd](../core/save/meta_progress.gd)、[save_manager.gd](../core/save/save_manager.gd)（`save_version=2`、run/meta 分离、`v1->v2` 迁移、损坏文件防护）、[rebirth_service.gd](../core/save/rebirth_service.gd)（只保留情报、同种子重开）。
- 测试：[test_save_and_rebirth.gd](../tests/core/save/test_save_and_rebirth.gd)（3/3 通过，含读档继续模拟 25 天确定性校验）。

### 阶段 9：占位可玩界面（2026-12-23）
- `ui/`：[ui_texts.gd](../ui/ui_texts.gd)、[node_map_view.gd](../ui/widgets/node_map_view.gd)、[title_overlay.gd](../ui/panels/title_overlay.gd)、[aperture_panel.gd](../ui/panels/aperture_panel.gd)、[character_panel.gd](../ui/panels/character_panel.gd)、[combat_panel.gd](../ui/panels/combat_panel.gd)、[event_dialog.gd](../ui/panels/event_dialog.gd)、[alchemy_panel.gd](../ui/panels/alchemy_panel.gd)、[intel_panel.gd](../ui/panels/intel_panel.gd)、[rebirth_panel.gd](../ui/panels/rebirth_panel.gd)、[main.gd](../ui/main.gd) 与 [main.tscn](../ui/main.tscn)。
- 端到端测试：[test_end_to_end_flow.gd](../tests/ui/test_end_to_end_flow.gd)（1/1 通过，覆盖开局→启灵→行动→死亡→轮回→第二世情报保留）。
- 交付手动验收清单：[manual_test_checklist.md](manual_test_checklist.md)。

### 阶段 10：命令行平衡模拟工具（2026-12-23）
- 新增 [tools/balance_sim.gd](../tools/balance_sim.gd)，支持 `--runs=`、`--seed=`、`--strategy=`（`balanced` / `aggressive` / `cultivator`），导出 `tools/output/balance_runs.csv` 与 `content_usage.csv`。
- 实跑摘要：
  - `balanced`（200 局，seed 1000）：平均存活 901.0 天，一/二/三转达成率 100%，死因全为 `day_limit`（自动脚本尚未主动触发终局战与炼方）。
  - `aggressive`（100 局，seed 2000）：平均存活 785.9 天，二/三转达成率 90%，`ending_village_rule` 5 次、`combat_defeat` 10 次、`day_limit` 85 次。

### 美术氛围升级与界面问题修复（2026-12-23）
- **水墨底图**：新增 [map_bg.png](../assets/art/map_bg.png)（按 `data/locations.json` `map_pos` 对齐山脉、寒溪、石芦寨灯火、赤炭洼余烬、铁竹岭竹林、无名雾冢薄雾与罗盘）与 [title_bg.png](../assets/art/title_bg.png)（月夜远山、竹影与烬/霜/苔灵光）。注：因 `generate_image` 后端无可用算力，当前版本由 Pillow 程序化生成，可随时覆盖替换同名 PNG。
- **统一主题**：新增 [ui_theme.gd](../ui/ui_theme.gd)（深墨金边 `Theme`、100% 不透明按钮样式、带数值文字的绯红命条/青玉元条与 `PanelContainer` 包裹工厂）。
- **修复 3 个截图 UI 问题**：
  1. [node_map_view.gd](../ui/widgets/node_map_view.gd)：等比铺满水墨底图、阴影连线绘在按钮下方、全部节点改用 100% 不透明 `StyleBoxFlat`（不再透线）；显示旅行天数与危险等级。
  2. 当前地点（如「石芦寨」）移除禁用发灰 `modulate`，改为深琥珀底 + 亮金描边 + 底部金晕高亮显示。
  3. [main.gd](../ui/main.gd) 与 [title_overlay.gd](../ui/panels/title_overlay.gd)：标题页接入月夜底图与金边半透菜单卡；顶栏命/元条显示绯红/青玉条及 `当前/上限` 数值；顶栏、右侧栏、底部日志统一包裹在带内边距面板中，消除日志首行裁切。
- 顺带将 [ui_texts.gd](../ui/ui_texts.gd) 副标题更新为「修仙 Roguelite · 石芦寨篇」。

---

## 全量测试结果

- **GUT 测试**：**44/44 通过**（9 个测试脚本，415 断言，0 警告，2.955s）。
- **资源导入**：`godot --headless --path . --import` 成功注册 `UiTheme` 并导入两张底图 PNG。
- **主场景冒烟检查**：`godot --headless --path . --quit-after 5` 正常退出无报错。

---

## 已知问题 / 后续平衡建议

1. **终局事件覆盖窗口**：`evt_final_crisis`（D340）当前 `window_days` 为 0 且限定在 `stone_reed_village` / `cinder_pit`，若玩家当天恰在野外采集可能错过终局；后续平衡调整可考虑为其增加 `window_days` 或全地图强制触发。
2. **中后期内容触达**：当前简易自动策略不会主动前往碎石墟/沉渊井/无名雾冢或执行炼方推演，因此在模拟报告中二三转蛊与 `炉渊青生` 呈未使用状态；可升级自动策略或通过事件奖励补充引导。
3. **文件行数**：`data_validation_helpers.gd`（447 行）、`gu_master.gd`（431 行）与 `main.gd`（471 行）可在下次重构时拆分。
4. **图形验收与正式美术**：当前容器为无头 Linux 环境，请拉取更新后在本地 Godot 运行目视走查（注意勿提交 Godot 4.8 自动升级后的 `project.godot`）；后续若需更高精度手绘/AI 水墨立绘与战斗背景，可直接替换 `assets/art/` 下同名文件。
