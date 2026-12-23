# 开发进度（PROGRESS）

## 当前阶段

- **已完成**：设计文档（GDD 定稿）、**阶段 1：项目骨架**
- **下一步**：**阶段 2：配置数据层**（编写 `docs/data_schema.md`、实现 `core/data/` 加载校验器、`DataDB` 类型化查询、填入全部 MVP JSON 数据与测试）

---

## 已完成内容

### 设计文档与规则（2026-12-23）
- 保存 [AGENTS.md](../AGENTS.md) 并锁定引擎版本为 `4.7.2-stable`。
- 定稿 [GDD.md](GDD.md)（MVP 范围，5 项核心设计问题已拍板）。
- 新建 [DECISIONS.md](DECISIONS.md) 记录设计与架构决策。

### 阶段 1：项目骨架（2026-12-23）
- 创建 Godot 4.7.2 项目配置 [project.godot](../project.godot)（`gl_compatibility`、`1280x720`、`canvas_items`）及标准 [.gitignore](../.gitignore)。
- 按 `AGENTS.md` 建立完整目录结构（`core/` 各子目录、`data/`、`autoload/`、`ui/`、`assets/`、`tests/`、`tools/`、`addons/gut/`）。
- 安装 GUT `v9.7.1` 至 `addons/gut/`，验证无头命令行测试可用。
- 创建核心纯逻辑与 autoload 单例：
  - [core/sim/rng_service.gd](../core/sim/rng_service.gd)（`RngService`：主种子、命名随机流、UTF-8 FNV-1a 流种子派生、Fisher-Yates 洗牌、加权抽取、64 位状态字符串化无损 JSON 序列化）
  - [autoload/event_bus.gd](../autoload/event_bus.gd)（集中定义跨层信号）
  - [autoload/rng.gd](../autoload/rng.gd)（`RngService` 的薄包装单例）
  - [autoload/data_db.gd](../autoload/data_db.gd)（阶段 1 空壳）
  - [autoload/game_state.gd](../autoload/game_state.gd)（阶段 1 空壳）
- 创建空主界面占位场景 [ui/main.tscn](../ui/main.tscn) 与 [ui/main.gd](../ui/main.gd)。
- 编写并运行 GUT 示例测试 [tests/core/sim/test_rng_service.gd](../tests/core/sim/test_rng_service.gd)（7/7 通过，23 断言）。
- 主场景无头启动冒烟检查（`--quit-after 5`）通过，无报错。

---

## 还没完成（后续阶段）

- 阶段 2：配置数据层（`docs/data_schema.md`、`core/data/`、`data/*.json`、`DataDB`）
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

- 当前容器为无头 Linux 环境，未安装图形桌面显示器；阶段 1 已通过 `--headless --quit-after 5` 验证主场景加载无报错，如需人工目视预览，请在本地有图形环境运行 `godot --path .`。
- `addons/gut/` 内包含上游插件自带 `.uid` 文件，本次直接随插件一并纳入版本管理。
