# 设计与架构决策记录（DECISIONS）

记录开发过程中的关键设计与技术取舍（日期、问题、决定、理由）。

---

## 2026-12-23：MVP 五项核心设计拍板

- **问题**：GDD 初稿中 5 项影响玩法节奏与体验的关键问题（寿元压力、开局资质、流派冲突结构、轮回留存粒度、原创命名与终局路线）待确认。
- **决定**：
  1. **寿元压力模型**：采用**绝地短命**（初始剩余 450 天，突破二转/三转分别续命 +180/+300 天）。
  2. **开局资质**：每世按种子权重**随机抽取**丁–甲资质（丁 30% / 丙 40% / 乙 24% / 甲 6%）。
  3. **流派冲突结构**：保留默认**烬 ↔ 霜互斥、苔道中立**，并保留「烬霜裂隙」前期低道纹跨道强用设计。
  4. **轮回留存粒度**：**只保留情报**（已知炼方、秘地、NPC 底细、关键事件日程），不保留灵石、修为与蛊虫。
  5. **命名与终局**：采用《蛊途》、石芦寨、烬/霜/苔三道及「守寨正战 / 雾冢远遁」双路线结局。
- **理由**：与 30–60 分钟（约 360–450 天）的紧凑单局节奏契合，强化活物养蛊与先知轮回的核心张力，避免跨世数值膨胀破坏早期博弈。

---

## 2026-12-23：引擎与测试框架版本锁定

- **问题**：需选择 Godot 4 稳定版与匹配的 GUT 版本并锁定。
- **决定**：锁定 **Godot 4.7.2-stable** + **GUT v9.7.1**（官方声明对应 4.7.x）。
- **理由**：4.8-stable 发布仅两周，GUT 尚未发布明确适配 4.8 的版本；4.7.2-stable 与 GUT v9.7.1 具备官方匹配表支持，无头 CLI 测试最稳妥。

---

## 2026-12-23：Rng 服务设计为纯逻辑类 + autoload 封装

- **问题**：`core/` 下的类必须不依赖 Node 或场景树以便无头单元测试，同时全局需要 `Rng` 单例供各系统按流取随机数。
- **决定**：核心实现放在 `core/sim/rng_service.gd`（继承 `RefCounted`，静态类型，支持命名 stream 与 `to_dict`/`from_dict`），`autoload/rng.gd` 作为薄包装单例持有并转发到一个 `RngService` 实例。
- **理由**：兼顾架构铁律 1（逻辑与表现分离、无头可测）与阶段 1 的 autoload 要求，避免在纯逻辑代码中直接依赖全局节点。

---

## 2026-12-23：空主界面与基础项目配置

- **问题**：阶段 1 验收要求运行游戏显示一个空的主界面且不报错，同时确定分辨率与渲染器。
- **决定**：使用 `gl_compatibility`（兼容无 GPU/虚拟显示环境与桌面端），基准分辨率 `1280x720`，`canvas_items` 拉伸模式；主界面 `ui/main.tscn` 为仅含纯色背景与标题占位 `Label` 的极简节点树。
- **理由**：最小可行、不引入多余依赖，便于后续阶段 9 扩展为完整占位 UI；在 headless 与 Linux 软渲染环境下兼容性最佳。

---

## 2026-12-23：配置表容器格式与 `get_path_def` 命名

- **问题**：9 个列表型 JSON 表需统一顶层结构；且 `DataDB` 继承 `Node`，`Node` 已自带 `get_path() -> NodePath`。
- **决定**：
  1. 除 `balance.json` 为顶层 JSON 对象外，其余 9 个表顶层统一为 JSON 数组。
  2. `DataDB` 查询流派的方法命名为 `get_path_def(id: String) -> PathDef`，避免与 `Node.get_path()` 冲突；同时 `core/data/data_validation_helpers.gd` 对要求 `int` 的 JSON 数字采用精确 `f == floor(f)` 判断。
- **理由**：避免冗余包装键；规避 GDScript 签名覆盖冲突；确保如 `8.0001` 等微小数也能被准确拦截。

---

## 2026-12-23：`SimContext` 信号桥接与炼化扣元顺序

- **问题**：阶段 3 要求状态变化经 `EventBus` 发信号，同时架构铁律 1 禁止 `core/` 引用 `Node` 或 autoload 单例。另外炼化收尾时若传入大于剩余需求的本元数值，应如何判定本元是否充足。
- **决定**：
  1. 在纯逻辑 `core/sim/sim_context.gd` 集中声明与 `EventBus` 对应的信号及确定性 UID/炼化序号计数器，由 `autoload/game_state.gd` 统一桥接到 `EventBus`。
  2. `GuLifecycleService.refine_gu()` 先将请求消耗钳制为完成炼化所需的 `max_useful_spend`，再校验当前本元是否足够支付该实际消耗量。
- **理由**：严格保证 `core/` 无场景树与 autoload 依赖，可独立无头测试；同时避免收尾炼化时因传入上限值大于当前本元而误报「本元不足」。

---

## 2026-12-23：`StatBlock` 计算细节与 `BuffManager` 同步策略

- **问题**：需明确 `HIGHEST` 叠加规则在负向减益下的比较方式、`override` 冲突裁决、以及 `INF`/`-INF` 属性边界在 JSON 序列化时的安全性。
- **决定**：
  1. `STACK_HIGHEST` 按绝对值 `absf(value)` 比较强弱，同时适用正向增益（如 `+10` > `+6`）与负向减益（如 `-5` > `-2`）。
  2. `OP_OVERRIDE` 先比较 `priority`，同优先级取后加入者。
  3. `BuffManager` 统一托管其关联修正值的寿命（同步到 `StatBlock` 时设为 `DURATION_PERMANENT` 并打标 `source="buff:<id>"`），在叠加/替换/到期/驱散时先清后建，杜绝泄漏。
  4. `StatBlock.to_dict()` 将 `INF`/`-INF` 转为 `null`，`from_dict()` 再还原，保证 JSON 往返无误。
- **理由**：避免减益比较反直觉、Buff 与 `StatBlock` 双重计时导致提前过期，以及 JSON 不支持无限浮点引发序列化异常。

---

## 2026-12-23：效果注册表与标签驱动持续效果

- **问题**：战斗系统需支持按数据扩展新效果类型及持续伤害/再生结算，同时禁止在主循环写死具体蛊或具体 Buff ID。
- **决定**：
  1. `EffectRegistry` 通过 `register(effect_type, Callable)` 分发全部效果，与 `CombatAI` 共用 `calculate_damage()`（AI 预估传入 `jitter_override = 1.0` 避免消耗随机流）。
  2. 回合初持续效果结算改为读取 `buff.has_tag("dot")` 与 `buff.has_tag("debuff")`（带 `debuff` 扣血，否则回血），不写死 `"burn"` / `"regen"`。
- **理由**：保证 AI 决策不会污染确定性战斗随机流，且新增 JSON 效果/状态无需改动战斗主循环。

---

## 2026-12-23：炼方情报预留与推演消耗策略

- **问题**：阶段 6 需限制未知炼方不可直接合炼并支持跨世保留接口，同时确定推演是否损毁投入物。
- **决定**：
  1. 在 `SimContext` 维护 `known_recipes` 集合并随 `to_dict()` / `from_dict()` 序列化，默认从 `RecipeDef.known_by_default` 初始化，供阶段 8 轮回时注入永久情报库。
  2. 推演（`RecipeService.deduce`）仅消耗本元与天数、不损毁投入物；仅精确匹配未知炼方时按概率领悟，失败不泄漏炼方 ID；未命中时返回种类吻合数供逻辑试错。
- **理由**：鼓励玩家主动实验推演；保持接口纯粹，无缝衔接阶段 8 轮回系统。

---

## 2026-12-23：阶段 7–10 关键架构决策

- **问题**：需保持 `core/` 与 `ui/` 严格分离、确保存读档与跨世轮回可复现、并防止 `ui/` 出现难以维护的 `.tscn` 节点路径耦合。
- **决定**：
  1. `WorldState` 统一封装玩家、NPC、商店库存、已发现秘地、已触发事件与 `SimContext` 钩子（`bind_hooks()`），使 UI 与 `tools/balance_sim.gd` 共享同一套 `WorldActions` / `EventService` / `RecipeService` / `CombatSession` 纯逻辑 API。
  2. 存档采用 `SAVE_VERSION = 2`，局内（`user://save_run.json`）与局外（`user://save_meta.json`）分离存储，提供 `v1 -> v2` 迁移函数，损坏文件安全返回 `{ok: false, error}`。
  3. 轮回重开（`RebirthService`）严格执行「只保留情报（炼方/秘地/NPC 底细/事件日程），不保留灵石/修为/物品/蛊」，并保持 `world_seed` 不变。
  4. 阶段 9 占位界面各面板在 GDScript 中程序化搭建标准控件，静态框架文案集中于 `ui/ui_texts.gd`，业务内容文案全部读自 `data/*.json`。
- **理由**：确保全流程无头可测、避免 `.tscn` 合并冲突，且保证平衡模拟与真实玩家交互逻辑一致。

---

## 2026-12-23：水墨古风底图、深墨金边主题与界面显示修复

- **问题**：用户实测占位界面时反馈缺少美术场景，且截图暴露出 3 个具体显示问题：节点地图连线穿透半透明默认/禁用按钮文字、当前地点禁用态发灰洗白、顶部命/元条显示原始灰色 `100%` 且底部消息日志首行轻微裁切。
- **决定**：
  1. 在 `assets/art/` 添加 `map_bg.png` 与 `title_bg.png`（1280×720 无文字水墨底图，`map_bg.png` 地貌与 `data/locations.json` 的 `map_pos` 对齐）。因本次生成时 `generate_image` 后端临时过载，先使用 Pillow 程序化绘制水墨风格过渡底图，后续可直接替换同名 PNG 文件无需改代码。
  2. 新增 `ui/ui_theme.gd`（`UiTheme`），统一构建深墨金边全局 `Theme`（深墨 `#15181C`、面板 `#1C2127`、古铜 `#8F7648`、亮金 `#E2BD6B`、象牙白 `#EAE1CE`），为所有 `PanelContainer` 子面板统一提供边框与内边距。
  3. 地图节点按钮改为 100% 不透明自定义 `StyleBoxFlat`（移除 `modulate` 透明度影响），当前地点以深琥珀底 + 亮金描边 + 底部金晕突出显示；连线先描暗影再绘主线并绘制在按钮下方。
  4. 顶部命/元条改为绯红/青玉配色并叠加居中 `当前/上限` 数值文字；底部消息日志与顶部栏、右侧栏统一包裹进带内边距的 `PanelContainer` 并开启自动换行与跟随滚动。
- **理由**：按最小侵入范围显著提升氛围与可读性，保持纯 GDScript 数据驱动与零新插件依赖，且后续美术替换零成本。

---

## 2026-12-23：石芦寨改造方案阶段 ①+②+③ 拍板与架构落地

- **问题**：评审报告与 `gutu_supply_probe.gd` 实测暴露出原版 NPC 到 D60 全灭活蛊（邵独眼 D340 本元 `27379/259`）、敌方先手卡死、切磋误标死、战前先发奖、终局条件互相绕过、`炉渊青生` 槽位偏宽以及情报/证据混存问题。
- **决定**：
  1. **阶段 ①（战斗与终局收口）**：`GuMaster` 始终以 `stat_block` / `DataTables` 为上限，`set_essence_capped` / `set_hp_capped` 与玩家信号分离；`CombatSession` 增加 `spar` 非致死切磋、`struggle`（撞肩）0 耗保底与 `advance_to_player_or_end()`；`EventService.resolve_combat` 统一接管战斗奖惩与结局校验（移除 `main.gd` 与 `balance_sim.gd` 重复判定）；双结局严格校验证据/标记与槽位，雾散窗口严格为 `[270, 300)`，总攻全图结算；`combo_three_veins` 第二槽收紧为 `frost`（≥2转），并新增 `combo_moss_ember_bridge`（`苔封余焰`）保留双苔玩法。
  2. **阶段 ②（供给账本与紧急度喂食）**：新增 `core/sim/supply_ledger.gd`，按日先结算货路批次再执行 NPC 行动；NPC 喂食改为按 `(satiety - threshold) / daily_hunger` 排序并支持替代食；`ambush` 落地为带地点与期限的 `active_ambushes`；非断粮窗口使用记账式产地配额维持基础活蛊，但 D176–205 首领的 `item_red_coal_heart` 严格依赖 6 批 `kiln_return` 货路，断粮时转向购买碎石墟 `item_ember_nectar` 并消耗市场库存。
  3. **阶段 ③（三层情报与 D135–D205 试玩线）**：存档升至 `save_version = 3`（提供 `v2 -> v3` 迁移），分离「前世记忆（跨世保留，含 `memory_cards` 与 `last_talent_id`）」、「本世证物（轮回清空，记忆不能替代）」、「本世承诺/货路因果（轮回清空）」；战斗中禁止存档以保留战前检查点；新增 `item_kiln_rubbing`、`item_return_slip`、`item_escort_contract` 与 `evt_cinder_ridge_check`（山脊听蝉），并在标题页提供 `试玩：D135 药庐线`。
- **理由**：在不引入新插件与保持 `core/` 纯逻辑可测的前提下，让前一个选择真实改变后续商店库存、NPC 证词与首领战前态势，并彻底消除 P0/P1 结构缺陷。






