# 设计与架构决策记录（DECISIONS）

## 2026-12-27 独立扩展 `data/southern_border.json` 承载 16 处南疆全境舆图

- **问题**：需要将南疆地图从青茅山周边 9 处扩展至原著完整南疆路线（青茅三寨 → 黄龙河 → 白骨山 → 商家城 → 三叉山 → 义天山），同时既有归档测试 `test_local_map_switch.gd` 严格校验旧 `data/locations.json` 为 9 处地点。
- **决定**：新增纯数据驱动的 [data/southern_border.json](../data/southern_border.json) 供统一山寨的 [village_expedition.gd](../core/sim/village_expedition.gd) 与 [expedition_map_overlay.gd](../scenes/village/expedition_map_overlay.gd) 读取，完整兼容旧 9 处 ID 与 3 日碎石墟最短路线，并新增 7 处原著核心地标、`min_rank` 1~4 转境界门槛与 `landmark_event` 奇遇/传承配置。
- **理由**：零破坏历史回归基线，所有南疆新增地标、连线、境界门槛与传承奖励完全数据驱动，后续继续扩展五域（中洲/北原/东海/西漠）亦可直接沿用同一结构。

## 2026-12-27 融合 `df43e9c`（十息存续 / 小吃仙蛊 / 淬体 / 气囊 / 万我 / 力道大手印）与 360 格全卷库存去重

- 将 `origin/feat/guyue-mainline-gu`（`00060b5` → `5e858a8` → `df43e9c`）完整并入统一版 `main`，保留全部 60 条炼方与 31 项杀招/联用及全部 360 格图鉴。
- 原补遗占位 ID `armor_25`（冰肌蛊）、`flight_15`（浪迹天涯蛊）、`frost_04`（冰晶蛊）由 Codex 带完整原著页码、食性与配方联动的规范 ID `ice_skin`、`world_wave`、`ice_crystal` 取代，合并后 [data/gu_practice.json](../data/gu_practice.json) 累计 **439 项库存**、零重名、零重复 `actions`。

## 2026-12-27 全面融通为单一玩法（以 2.5D 古月山寨为核心宿主）

- **问题**：此前四大分支合并后，古月山寨主界面同时出现「重生剧情 / 试炼·图鉴 / 南疆地图」三个独立模式切换按钮，玩家需要跨多套存档、两套图鉴与割裂场景手动切换，破坏整体沉浸感。
- **决定**：
  1. 以 `res://scenes/village/guyue.tscn` 与 `user://guyue_walk_v1.json` 作为唯一主世界与统一存档，移除全部界面上的模式切换栏，启动标题页（[village_title_overlay.gd](../scenes/village/village_title_overlay.gd)）仅保留 `继续修行 / 开始新世 / 设置`。
  2. 3D 实时战斗（`battle_3d.tscn`）作为局内「演武场 · 试蛊靶场」与「南寨门 · 出寨兽潮」的战斗承载层，通过纯逻辑 [village_bridge.gd](../core/sim/village_bridge.gd) 与 `SurvivorFlow.return_scene_path` 实现出战蛊同步、元石与胜绩回流以及自动返寨。
  3. 原画重生剧情（[village_story.gd](../core/sim/village_story.gd)）、前世五百年记忆库（[village_memory_journal.gd](../scenes/village/village_memory_journal.gd)）、南疆九地最短天数远行与春秋蝉轮回（[village_expedition.gd](../core/sim/village_expedition.gd)）均以纯 `RefCounted` 逻辑 + 统一弹窗编排器（[village_panels.gd](../scenes/village/village_panels.gd)）直接融入山寨，可选扩展字段 `rebirth_count` / `seen_stories` / `expedition` 写入 `VillageWalk` v2 存档并完全向后兼容旧版 v1/v2 存档。
  4. 历史独立场景文件（`qingmao.tscn`、`lobby_3d.tscn`、`survivor_lobby.tscn`、`ui/main.tscn`）保留在仓库中供既有回归测试继续校验，但不再暴露给玩家的常规主流程。
- **理由**：彻底消除割裂感，同时恪守逻辑与表现分离、数据驱动、确定性 RNG、单文件精简与零破坏回归基线等架构铁律。

## 2026-12-27 催炼与凡道万我

- 合炼允许保留催发力气的仙蛊。先核实库存、费用与仙元，再一次结算。市场胆识蛊沿用已分装状态。
- 追加路线与杀招，保留旧索引。飞骨盾按三转实现，旧低转库存保留并卸下。遮息封存和催叶均借用已有主线状态。
- 食性索引的候选分段只供复查，未将品种、同名仙蛊和通用间隔覆盖到个体食谱。

## 2026-12-27 替代食材与持久强化

- 小吃仙蛊生成的浆水按下一次符合条件的实际喂养结算，保留折算余数。仅模拟其他六转仙蛊的普通食料，三日冷却为玩法参数。
- 区分力气蛊与力气仙蛊。一次性消耗不推导出免喂。淬体写入存档，战斗临时增益单独结算。万我、四臂风王只模拟关键组件。

## 2026-12-27 存续、储物与联用

- 保留旧题名与库存 ID。釜底抽薪按符底抽薪近名实现。跳僵单列，不合并铁僵。冰刃风暴保留原索引，初式按 1456 页纠正主材，原装配可能需要补冰刀。
- 言而无信蛊以一秒一息计，跨日失效，同组计时且禁止重复补入。以解除战斗束缚简化解誓。胆识蛊随附保存容器，不模拟气囊制造。大肚蛙只存元石，最后一只消失时退回。
- 春星雨改为探索杀招，重复施放不扣费，三次跨日独立检查母草。冰系时长、星雨增产、推算转数和未明辅料属游戏值，水上移动仍遵守地图碰撞。

## 2026-12-27 别名、库存迁移与修复

- 战骨车轮、白骨车轮共用库存。阴阳转生蛊按原文四转阴阳转身蛊整对映射，仅模拟自养，未实现单阳状态和转身。保留图名和旧 ID。
- 旧档的骨竹、阴阳整对与未达四转的狼烟自动卸下，实物保留。允许低转玩家喂养旧狼烟，四转后可重新装配。
- 战轮落空开裂、战斗结束清除、每次修复只扣一只骨竹均属游戏简化。2185 页实际消耗多根骨竹。星甲、星枪采用相对数量缩放，白骨战车模拟双轮，不作为完整原方。

## 2026-12-27 分别记录饲料证据与游戏扣费

- 用 food_pages、period 保存食料出处及周期说明。days 仅为一次备粮天数。强取蛊库存撑五个月不能推定五个月一餐。连运仙蛊与原图格连运分库存，避免跨转套用。
- 保留原库存 ID 和杀招索引。逆炼用 quantity 表示产量，缺省一只。配方缺辅料时标注简化。智慧蛊按钮与实际扣除共用寿蛊选择逻辑。洞地蛊按年度累计差额计价，避免每笔单独取整。

## 2026-12-27 按蛊配置行为

- 库存 ID、原有杀招索引和存档版本保留。effect 保留给特效显示，actions 驱动各蛊的实际状态变化，酒虫、舍利、基础月刃另有专用逻辑。白虫茧只用于合炼。
- 同类库存共享口粮和封存时间。保留旧档默认值，永久力量、石窍、封存、血滴子喂养日、元老蛊余额写入山寨档。
- 第 727 页的分阶数据取代之前月影蛊全部清空的简化。对手转数按本场境界推算。其他推演边界见 GU_SOURCE_INDEX.md。

## 2026-12-27 山寨共用空窍

- 山寨元石直接读写养炼余额，旧版模拟货币不转入。炼化按元海余量结算，差额购买，静修和走路都推进饥饿。未完成考核前限制合炼，避免提前耗掉任务蛊。
- 用户提供的全本 PDF 第 67 页描述月影蛊对真元的限制，战斗简化为封住剩余真元。第 454 页说明生机叶的一次性和一小时限制。第 434 页支持月芒蛊的配方。数值、南门巡守、饭袋草补心神为玩法推演。
- 同类蛊仍有共用效果，食物未逐只核实。增寿只记录年数，升仙和灾劫仍由进度与胜场模拟。

记录开发过程中的关键设计与技术取舍（日期、问题、决定、理由）。

## 2026-12-26 养炼演武及设定边界

- 图谱 276 格按题名映射为 274 个库存品种。同名的敛息蛊、至尊仙胎蛊各共享一份库存。另补痕石、旋风、血气、冰刃、旋踵、狂风、巨灵心、巨灵身八种配方蛊。图谱没有明确转数的条目采用演武转数，部分名称及卷次未校定。“小”保留原题。十转图不新增人物境界。
- 养炼进度存入山寨存档的可选 practice 字段。老存档没有该字段时按初始配置建立。演武经济与剧情背包隔离，避免高转试验提前改写一转剧情。分开保存三格单蛊与一格杀招的引用，出招前再次验证饱食与数量。原来剧情的空格月刃、Q 凝练及旧模式仍保留。
- 原著核对依据为用户提供的第一卷材料。第 3096 至 3098 行对应花瓣与青竹酒的用量和售价，第 8787、13758、14995 至 15009、23066 至 23068、23233、51199 至 51200 行对应十一条蛊方及部分分支效果。水罩蛊路线在原著有失败记录，演武中允许成功。第 24873 行和第 50170 至 50180 行对应冰刃风暴、巨灵变的核心组合，其余九招界面标注推演。
- 高转仙元和灾劫名参考《浩劫下各展其能》《成尊的四个条件》。实际渡劫、道痕、无上大宗师和天道封锁等没有完整模拟。演武只用修行进度和胜场做门槛。
- 282 个品种使用 33 类效果规则，含修行消耗品和组合专用效果。仅部分名称有原著食物数据，其他采用通用蛊粮或显式推演食物。所有定价、掉血、心神、炼化抵抗、时间、组合强度均为游戏参数。合炼采用足额即成功，特殊辅材随单折算，未做概率失败。物品定义与配方在 data/gu_practice.json，主要参数在 data/balance.json 的 gu_practice 中。

## 2026-12-26 古月山寨 · 一转战斗

依据项目所有者提供的第一卷材料核对。页码按所提供 PDF 的顺序。数值使用占整座空窍的百分数，四成四记 44，一成记 10。

| 内容 | 原著依据 | 本分支的实现选择 |
| --- | --- | --- |
| 元海 | 第 43 页附近，丙等每小时自然恢复约四分，汲取元石补足元海 | 60 秒折算一小时，T 跳过静修时间，R 按一次消耗一整块并推进半小时。未模拟元石余量 |
| 月光蛊 | 第 98 至 100、107 页，直线月刃，一次耗一成，十米有效，草人能自愈 | 使用时间指针表达挥掌精度，颈伤窗口 1.48 秒，判定与出刃同步，飞行是表现效果 |
| 月刃考核 | 第 25、26 章，每人三刃，方源首刃打偏，连中颈部，头名奖十块，另有三块补贴 | 断颈为夺魁条件，允许重试。奖励当场发，单次补贴在学堂领。不模拟五人同时上场及每周发放 |
| 酒虫 | 第 3853 至 3857 行、第 4430 至 4448 行，两成初阶凝为半成中阶，中阶月刃更强 | 夺魁后开放，分池扣除，满一成中阶优先，不提升人物修为。中阶伤害系数为游戏设定 |
| 拳脚 | 第 106、107 页，低阶蛊师受真元限制，走位、近身作战很重要 | 自由对练是练习场。匿名同窗、架势、伤害、蓄势、打断和侧移参数均为可调设计，未将其当作原著剧情 |

计算参数在 `data/balance.json` 的 `village` 节点。地点、演武边界和文案在 `data/guyue.json`。版本 2 沿用原存档路径，保留版本 1 的已获奖励，清除旧版未结算的累计命中数。切磋和未完考核不在场外继续。其余三套独立模式和战斗图鉴数据保持原样。

## 2026-12-26 图鉴的分格、卷次与任务关联

- 图谱存在混排列宽和缩进行。按提供者授权保留 12 张原始 WebP，在 `data/gu_atlas.json` 的 `plates[].rows` 逐行列出格子。每格依次记录题名、左上角横纵坐标、宽和高，单位为原图像素。用 AtlasTexture 按需显示，避免存储多份图片。
- 图版编号与行列构成唯一标识。题名用于检索，允许同名。卷次 0 对应其他卷。七转题签“小”原样保留。原图无独立六转卷，春秋蝉用项目已有图标单列补录。卷次只用于浏览。
- `links` 中各项依次为已完成任务数下限、地点 ID、状态。达到多个门槛时取最后一项。寻路复用山寨路径，不自动购入、完成任务或传送。界面阅读位置只保留到离开场景。旧版战斗数据与存档格式不变。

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

---

## 2026-12-23：扩展 6 只原创战术蛊、宙序道与内测专属沉睡六转奇蛊「岁灰茧」

- **问题**：用户希望参考简书文章批量扩充蛊虫，并在内测玩家灵窍内自带一只沉睡六转时间系奇蛊，同时要求「符合原著味道但可创新」。但目标网页 `jianshu.com` 因反爬/登录限制无法由工具读取，且 [AGENTS.md](../AGENTS.md) 明确规定严守原创命名、禁止使用原著专有名词，同时原加载器将凡蛊转数限制在 `1..3`。
- **决定**：
  1. **保留原著神韵、严守原创命名**：延续活物养蛊与饥饿压力、战术/功能型蛊虫分化、以及灵窍深处沉睡高转光阴锚点奇蛊的机制内核；新增中性隐世流派 `chronicle`（**宙序道**，对应光阴回溯，不与三道冲突），全部名称与文案写入 `data/*.json` 且 0 违禁原著词。
  2. **先落地 6 只石芦寨改造方案原创蛊 + 4 张升炼炼方**：新增 `item_glaze_shard`（薄釉裂片），新增 `ember_kiln_moth`（听窑蛾）、`moss_track_ant`（沿辙蚁）、`frost_glaze_snail`（拓釉螺）、`ember_smolder_borer`（闷炉蠹）、`moss_pulse_leech`（寄脉蛭）、`frost_vault_clam`（沉匣蚌）与 4 张分支升炼炼方。
  3. **独立「本命/沉睡」特殊槽**：为 `GuDef` 增加 `is_special_dormant`（仅此旗标允许 `rank` 达 `1..9`，凡蛊维持 `1..3`），为 `GuInstance` 增加 `is_dormant_special`；新增内测专属 `chronicle_dormant_cicada`（**岁灰茧**，6 转）。注入使用固定 `uid = "special_dormant_gu"` 且不消耗 RNG/`uid_counter`；不占普通 4 槽、不参与主修流派判定/合击/炼化/喂食/推演/屏幕外战力评分、战斗中禁止主动催动、永不饿死，仅在轮回结算时输出苏醒演出文案。
  4. **内测开关序列化**：`WorldState` 增加 `beta_mode`（默认 `true`，标题页设置提供勾选开关，迁移/旧存档缺失该字段时默认 `false`）。
- **理由**：在无法访问外链且严格遵循原创规则与架构铁律的前提下，既落实了「灵窍自带沉睡六转光阴锚点」的体验诉求与 6 只石芦寨核心蛊，又彻底隔离了凡蛊数值与确定性模拟。

---

## 2026-12-23：扩展至 14 大流派、62 只可玩凡蛊与 10 只高转图鉴奇蛊

- **问题**：用户提供 1–10 转参考清单后确认三项关键决策：① 保留石芦寨现有 4 道并扩至约 12–14 道、采用语义对立互斥；② 精选 1–3 转最具代表性的可玩凡蛊（配齐新机制、升炼链与获取来源），4–10 转以图鉴/彩蛋预留；③ 严守原创命名规范（0 原著违禁词）并附总表对照。
- **决定**：
  1. **14 大流派与对称互斥**：保留 `ember` / `frost` / `moss` / `chronicle`，新增 `tide`（澜水道）、`might`（磐力道）、`bone`（骨锋道）、`metal`（金锐道）、`lunar`（月华道）、`gloom`（暗影道）、`venom`（毒瘴道）、`crimson`（血煞道）、`mind`（魂识道）、`edict`（律御道）；采用对称语义互斥（烬↔霜/澜水，苔↔毒瘴/血煞，月华↔暗影，磐力↔律御）。
  2. **新战斗与战外养成机制（100% 数据驱动）**：
     - 战斗：新增 `life_steal`（嗜血攻击）效果类型、`thorn_reflect`（按实伤比例反震）、以及 `ignores_shield` 持续伤害（用于毒瘴剧毒穿透护盾，仍兼容切磋非致死截断）；`CombatAI` 同步评估 `life_steal`。
     - 战外催用：`GuDef` 增加 `use_effect` 字典，新增 `GuLifecycleService.use_consumable_gu()`，统一驱动「酿虫反复提纯/聚石宝莲（耗饱食）」、「灵珠小境界突破」、「寿元延寿」、「透支窍壁直抵巅峰（折寿）」、「永久锻体修正值（随 JSON 存档往返）」；灵窍面板增加「催用/炼服」按钮。
  3. **图鉴隔离与总表**：`GuDef` 增加 `is_legend_archive`（仅此旗标或 `is_special_dormant` 允许 `rank` 达 `1..10`，凡蛊维持 `1..3`），10 只 4–10 转原型在 `IntelPanel` 的「高转奇蛊图鉴」集中展示且不进入凡局掉落/战斗池。完整清单见 [gu_catalog.md](gu_catalog.md)。
- **理由**：在不引入新插件、不破坏石芦寨既有剧情与平衡测试的前提下，忠实还原酿元、月刃、护皮、兽力、毒血、舍利、延寿等核心玩法循环，并保持 `core/` 纯逻辑与原创命名零违规。

---

## 2026-12-23：修订 AGENTS.md 允许使用原著名词，并更新「空窍」与「春秋蝉」

- **问题**：项目所有者明确指示修订 [AGENTS.md](../AGENTS.md) 允许使用原著专有名词，并将 `灵窍` 改为 `空窍`、沉睡六转奇蛊改为 `春秋蝉`（吸食光阴长河河水，不消耗真元与元石）。
- **决定**：
  1. 更新 [AGENTS.md](../AGENTS.md) 去除原著专有名词禁用清单，术语表改为 `空窍`（同时允许 `真元/杀招/蛊方/道痕/元石`），代码标识与既有 JSON ID 保持不变以确保兼容性。
  2. 将玩家可见文本中的 `灵窍` 统一改为 `空窍`、`岁灰茧` 改为 `春秋蝉`。
  3. 在 `GuDef` 与 `DataTableParsers.parse_gu` 增加可选字段 `special_food_text`，并在 [aperture_panel.gd](../ui/panels/aperture_panel.gd) 的特殊槽横幅展示：`食料：光阴长河河水（沉睡自汲，不消耗真元与元石）`。
- **理由**：完全尊重项目所有者的创作与命名决策，同时保持纯逻辑、数据驱动与旧存档兼容。

---

## 2026-12-23：流派全面对齐原著「道」体系（17 道）

- **问题**：项目所有者要求将流派也改成和原著一致。此前 14 个流派使用自创名（烬/霜/苔/宙序/澜水/磐力/骨锋/金锐/月华/暗影/毒瘴/血煞/魂识/律御），且 `定界仙游`、`鸿运星囊`、`宿命经纬` 与 `天幕水壁` 暂归在 `edict` 名下。
- **决定**：
  1. 保留全部既有 `path_id` 英文键不变以兼容存档、配方、合击与测试，将显示名与描述改为原著标准称谓：**炎道、冰雪道、木道、宙道、水道、力道、骨道、金道、月道、暗道、毒道、血道、智道、律道**。
  2. 新增 3 条有对应高转图鉴奇蛊支撑的原著流派：**`space`（宇道）**、**`luck`（运道）**、**`heaven`（天道）**（合计 17 道），并将 `天幕水壁` 归回 `水道`、`定界仙游` 归入 `宇道`、`鸿运星囊` 归入 `运道`、`宿命经纬` 归入 `天道`。
  3. 同步更新 `data/items.json`、`data/combos.json`、`data/events.json`、`data/recipes.json`、`data/gu.json`、`ui/panels/aperture_panel.gd`、[gu_catalog.md](gu_catalog.md) 与测试断言。
- **理由**：不引入空壳流派保持角色面板清晰，同时让全部 73 只蛊与 17 道一一对应原著体系，且 0 破坏旧存档。

---

## 2026-12-23：补齐原著全部 48 大流派与分支关系（`parent_path`）

- **问题**：项目所有者补充了原著 48 种主要流派清单及分支说明（魅情道为智道分支，禁道和虚道为律道分支）。
- **决定**：
  1. 在 [path_def.gd](../core/data/defs/path_def.gd)、[data_table_parsers.gd](../core/data/data_table_parsers.gd) 与 [data_cross_ref_validator.gd](../core/data/data_cross_ref_validator.gd) 新增可选 `parent_path` 字段并做跨表校验。
  2. 将 [paths.json](../data/paths.json) 完整扩充至 **48 道**（保留既有 17 个 `id`，补充其余 31 道并标注 `charm -> mind`、`void -> edict`、`restriction -> edict`），对称补充 `光道 ↔ 暗道` 互斥；将 `寒锋剑影` 归入 `剑道`、`玄胎大道茧` 归入 `人道`。
  3. [character_panel.gd](../ui/panels/character_panel.gd) 默认折叠未入道（道痕与冲突均为 0）的流派并汇总一行数量，避免 48 行空数据刷屏；全表可在 [gu_catalog.md](gu_catalog.md) 查阅。
- **理由**：完整对齐用户提供的 48 流派参考图，同时兼顾界面清爽、架构数据驱动与旧存档 100% 兼容。

---

## 2026-12-23：主角「前世六转血道」重生先知背景预设

- **问题**：项目所有者明确主角设定为「前世六转血道，知道前世世界主线剧情和大量知识、蛊方等」，需要让玩家新开局时直接拥有该前世记忆与蛊方库，同时不破坏确定性测试、不虚增初始战力、不混淆「前世记忆」与「本世物证」。
- **决定**：
  1. 新增数据驱动预设 [reborn_origin.json](../data/reborn_origin.json) 与纯逻辑服务 [origin_service.gd](../core/save/origin_service.gd)：注入 **19 张非默认蛊方**（含 `血月残刃`、`四味/七香酿虫`、`离愁剧毒`、`耀月芒`、`白玉甲` 等）、秘地 `无名雾冢`、7 名关键 NPC 底细、11 个主线时间节点日程、9 条精选前世记忆卡、`prev_life_boss_gu_ids` 与悟性 `+10`（反映多年修行底蕴）。
  2. [meta_progress.gd](../core/save/meta_progress.gd) 新增 `origin_title`、`origin_summary`、`prev_life_rank`、`prev_life_path`（向后兼容旧存档，不升 `save_version`）。
  3. 仅在 `GameState` 的 `beta_mode = true`（标题页默认勾选「重生先知内测」）开新局或 D135 试玩时调用 `OriginService.apply_to_run()`，保持 `WorldState.create_new()` 无副作用、`run_evidence` 为空、初始境界 `1 转`、元石不变、RNG 零扰动。
  4. [intel_panel.gd](../ui/panels/intel_panel.gd) 顶部展示 `【前世跟脚】前世六转血道大修（6 转 · 血道）` 与简介。
- **理由**：既还原「六转血道巨擘借春秋蝉重生、脑藏海量先知与蛊方」的爽感与代入感，又严守三层情报（记忆不能代替物证）与架构纯净原则。

---

## 2026-12-23：春秋蝉威压瞬炼（六转以下）、五大前世典藏与旧档回填

- **问题**：用户实机截图暴露 3 点：① 空窍顶部已有 `春秋蝉` 文字但缺少独立金框卡片不够醒目；② 点击「继续」读取旧存档导致前世记忆仅显示 `醒元散炼方` 且无秘地；③ `春秋蝉` 应具备「沉睡威压直接帮宿主炼化六转以下任何蛊虫」能力，且缺少材料提示出现英文 ID `item_wet_moss`。
- **决定**：
  1. **威压瞬炼（数据驱动）**：`GuDef` / `DataTableParsers` 新增 `dormant_refine_max_rank`（`春秋蝉` 设为 `5`）。`GuLifecycleService.refine_gu()` 在目标 `rank <= 5` 时无视转差、0 真元消耗、0 反噬伤害瞬时完成炼化并正常发放道痕；[aperture_panel.gd](../ui/panels/aperture_panel.gd) 将按钮动态显示为 `威压瞬炼（春秋蝉）` 且在 0 真元时仍可点击。
  2. **金框特殊槽卡片**：将 `春秋蝉` 展示包裹在独立金边深琥珀底 `PanelContainer` 内，一眼可辨与下方凡蛊的区别。
  3. **五百年五大典藏 + 旧档回填**：[reborn_origin.json](../data/reborn_origin.json) 扩充为 `情报库（凡人期）/ 情报库（五域九天）/ 技术库 / 理论库 / 心性库与盲区` 五章并写入 `MetaProgress.knowledge_archive`；[intel_panel.gd](../ui/panels/intel_panel.gd) 完整展示；[game_state.gd](../autoload/game_state.gd) 在 `continue_game()` 读取 `beta_mode == true` 的旧存档时自动幂等回填（`OriginService` 防止重复叠加悟性）。
  4. [recipe_service.gd](../core/sim/recipe_service.gd) 缺失材料/蛊报错统一解析为中文显示名（如 `缺少材料: 阴石苔`）。
- **理由**：直接解决截图中的全部体验痛点，同时严格保留普通模式（`beta_mode = false`）的炼化消耗与跨转反噬平衡。

---

## 2026-12-23：落地任务中心（世界任务 1–7 / 角色任务 14 条 / 活动任务模板 2 条）

- **问题**：项目所有者给出第 1–48 章开篇完整叙事拆解（主线 1–7 + 古月方正/舅父沈翠/漠家/赤家/学堂/贾家/短篇世界观分支），要求提供可玩任务中心并与自由探索并行，同时预留后期活动任务入口。
- **决定**：
  1. **纯逻辑与数据驱动**：新增 [quests.json](../data/quests.json)（23 条任务：`world` 7 条、`character` 14 条、`activity` 2 条活动模板）与 [quest_service.gd](../core/sim/quest_service.gd)（独立加载缓存，支持前置任务/标记/天数校验、接取追踪、分支抉择、奖励结算与下一主线自动追踪）。
  2. **存档兼容**：在 [world_state.gd](../core/sim/world_state.gd) 新增 `quest_state` 字段并随 `to_dict()` / `from_dict()` 持久化（旧存档缺失字段默认空字典，不升 `save_version`）。
  3. **不锁死自由探索**：新增 [quest_panel.gd](../ui/panels/quest_panel.gd)（世界/角色/活动三页签），顶栏加「任务」按钮，右侧栏常驻 `★ 当前追踪` 摘要；玩家随时可切出跑图、采粮、炼蛊。
- **理由**：完全按用户剧本结构落地，零硬编码剧情 ID，且后续扩充活动或后续章节只需新增 `data/quests.json` 条目。

---

## 2026-12-24：原著校准细节整合（27 步丙等 44% / 55% 破转 / 三叉山 / 新增 5 蛊 3 炼方 6 任务）

- **问题**：项目所有者确认将最新参考资料中的原著校准细节（27 步丙等四成四、五成五冲二转门槛、花酒推石五十步与地藏花、王家兽皮图、学堂考核与侍卫案、王大爱别离、舅父二转黄金蜂蜜酒家产任务与鳄力蛊、天元宝莲九叶、三叉山犬王传承）融入当前 Godot 项目《蛊途》。
- **决定**：
  1. **数值校准**：`data/talents.json` 中 `talent_c`（丙等）`aperture_cap_ratio` 由 `0.50` 校准为 `0.44`；`data/balance.json` 中 `rank_break_min_essence_ratio` 由 `0.80` 校准为 `0.55`；同步更新受影响的测试断言（`test_core_sim.gd` 与 `test_modifiers.gd`）。
  2. **地名与先知记忆**：`data/reborn_origin.json` 将 `三王山传承` 修正为 `三叉山（三王传承）`，补入开窍 27 步/55% 门槛、推石五十步与地藏花、王家兽皮图与王大、天元宝莲九叶、白骨山螺旋骨刺与肉囊秘阁齿关等细节。
  3. **内容扩充**：新增物品 `item_golden_honey_wine`（黄金蜂蜜酒）；新增 5 只可玩凡蛊（`might_croc_strength` 鳄力蛊、`earth_hoard_flower` 地藏花、`moss_clear_heat` 清热蛊、`enslave_hound_tame` 驭犬蛊、`enslave_dog_gall` 狗胆蛊）与 3 张合炼蛊方（`rec_clear_heat`、`rec_hound_tame`、`rec_dog_gall`），同步更新 `moss_lotus_treasury` 描述。
  4. **任务中心扩充**：在保持全部既有任务 ID 不变（兼容旧存档）的前提下，校准主线 2/3/5 与 `q_char_academy_rule`（补侍卫破门案），新增 6 条原著校准任务（总计 **29 条**：7 主线 + 20 角色分支 + 2 活动模板）。
- **理由**：在不破坏存档兼容与纯逻辑架构的前提下，全面提升原著还原度与任务中心可玩深度。

---

## 2026-12-24：总览舆图 ↔ 局部详图双层切换修复

- **问题**：用户反馈点击地图节点无法切换详细地图（当前节点与远端节点被 `disabled = true`，相邻节点直接赶路）。
- **决定**：
  1. 在 `ui/` 层独立加载 `data/location_details.json`（不改动 `core/` 纯逻辑与 `DataLoader` 既定表计数），为全部 9 个地点配齐手绘局部底图（`assets/art/local_maps/*.png`）与 4–5 个可点击地标。
  2. `NodeMapView` 全部已发现印记一律可点击并切换到 `LocalMapView`；将赶路动作拆分为详图内的 `启程前往（X天）`（`travel_requested` 信号），同时支持地标快捷操作（`quick_action_requested`）。
  3. 保持 `location_selected` 信号向后兼容，返回总览支持左上按钮与 `Esc`。
- **理由**：彻底解决「点击无法切换详图」问题，既保留原有赶路与任务逻辑，又让玩家能自由预览任意已发现地点的局部风貌与地标情报。

---

## 2026-12-25：2D 俯视角肉鸽割草转型（Phase 1：数据层、存档 v4 与地名口径）

- **问题**：项目决定在独立分支 `feat/survivors-pivot` 上转型为 2D 俯视角「类《吸血鬼幸存者》肉鸽割草 + 营地大厅交互」游戏，同时保留 `main`、现有旧回合制逻辑与 18 张无水印美术资源。
- **决定**：
  1. **分支与渐进迁移**：新建 `feat/survivors-pivot`；旧 `core/combat/`、`core/ai/` 等保持原路径不删，`project.godot` 入口暂不切换（留待 Phase 2 MVP 可玩后再切换）。
  2. **独立配置表与状态机**：新增 `core/survivors/`（`EnemyDef`、`WaveDef`、`ChapterDef`、`SurvivorDataLoader`、`SurvivorFlow`）与 `data/enemies.json`（8 敌）、`data/waves.json`（15 波）、`data/chapters.json`（3 章），不改动旧 `DataLoader` 10 表测试契约。
  3. **向后兼容的 `GuDef` 扩展**：新增可选字段 `gu_role`、`gallery_tags`、`tier_stats`（1~4 转参数）及安全回退方法（`get_effective_role()`、`get_effective_gallery_tags()`、`get_tier_stat()`）；首批精配 **11 只**代表蛊，其余 67 只可正常加载进图鉴并给出默认值。
  4. **地名与蛊名统一**：`stone_reed_village` 保留英文 ID 不变，显示名统一改为 **`古月山寨`**（描述/副标题/日志完整使用 **`青茅山古月山寨`**）；第 3 章标题为 **`第3章·三王山`**（说明中标注 `原著山名：三叉山`）；`lunar_blade_gu` 显示名由 `孤月刃` 校准为 **`月光蛊`**（保留原 ID）；`crimson_blood_moon`（`血月残刃`）、`might_white_boar`（`白豕力`）、`edict_brew_grub`（`青竹酿虫`）暂保留原表命名。
  5. **主角与默认解锁**：`GameState.HERO_NAME = "方源"`；存档升级至 **`SAVE_VERSION = 4`**（保留 `v1 -> v2 -> v3 -> v4` 链式迁移），`MetaProgress` 新增 `unlocked_gu_ids`（默认 `lunar_blade_gu`、`frost_needle`、`crimson_blood_moon`、`might_white_boar`）、`default_main_gu_id`（`lunar_blade_gu`）、`meta_stones`、`chapter_progress`、`settings`。`chronicle_dormant_cicada` 标为 `gu_role: "special"`（展示与重生彩蛋，不作常规初始主攻蛊）。
  6. **主题微调**：[ui_theme.gd](../ui/ui_theme.gd) 调整为国风暗绿/石板金边色调；不使用带水印参考图，音频与 `export_presets.cfg` 留到 Phase 5。
- **理由**：在不破坏现有基线与 69 条存量测试的前提下，先筑牢数据驱动、存档迁移与场景流转底座，便于 Phase 2 专注搭建对象池与最小可玩战斗闭环。

---

## 2026-12-25：2D 俯视角肉鸽割草转型（Phase 2：可玩最小战斗闭环 MVP）

- **问题**：需要在不切换 `project.godot` 默认入口的前提下，在 `feat/survivors-pivot` 上交付可直接运行试玩的 `survivor_battle.tscn`，并完成命名微调（`血月蛊`、`白豕蛊`）与核心战斗闭环。
- **决定**：
  1. **显示名微调**：保留英文 ID 不变，将 `crimson_blood_moon` 显示名统一改为 **`血月蛊`**、`might_white_boar` 显示名统一改为 **`白豕蛊`**（同步更新配方/任务/先知记录/图鉴文档与旧测试注释）。
  2. **摇杆类名避让**：Godot `4.7.2` 原生已存在 `VirtualJoystick` 类，因此 [virtual_joystick.gd](../scenes/widgets/virtual_joystick.gd) 保留原文件路径，脚本 `class_name` 命名为 `TouchJoystick`（同时支持移动端多点触控与 PC 鼠标拖拽）。
  3. **纯逻辑下沉与对象池**：新增 `WaveSpawner`、`SurvivorCombatMath`、`SurvivorProgression`、`SurvivorSession` 四个纯逻辑类（全部 `RefCounted`、确定性 `RngService`）；场景层用 `ObjectPool` 复用敌人/投射物/经验珠/伤害飘字四类节点，重开时 `release_all()`、退出时 `dispose_all()`。
  4. **入口策略**：`TitleOverlay` 新增金边「试玩割草模式（青茅山 MVP）」快捷按钮切换至 `res://scenes/battle/survivor_battle.tscn`，既支持直接运行独立场景，也不破坏原回合制玩法；正式默认主场景待 Phase 3 营地大厅完成后切换。
- **理由**：兼顾了最小可玩体验、双端输入复用与零回归风险，所有关键战斗数值均具备单测覆盖。

---

## 2026-12-25：2D/2.5D 肉鸽割草转型（Phase 3：营地大厅、试炼之门、无尽选蛊与试蛊靶场）

- **问题**：需要在 Phase 2 基础上修复 1280×720 刷怪穿帮、拆分战斗弹窗，并交付营地大厅、试炼之门（普通/精英/无尽/靶场）、实时 5s 滚动 DPS 靶场与完整导航闭环；同时用户提出「为什么还是 2D，不是要 2.5D 吗」的视角反馈。
- **决定**：
  1. **视野外环刷怪**：[survivor_rules.gd](../core/survivors/survivor_rules.gd) 将刷怪半径固定为 **`750 ~ 860 px`**（大于 1280×720 半对角线 `734.3 px`），确保怪物严格从屏幕外自然走入。
  2. **代码拆分**：将暂停/升级 3 选 1/结算弹窗拆出至 [survivor_modals.gd](../scenes/battle/survivor_modals.gd)，靶场面板拆出至 [survivor_range_panel.gd](../scenes/battle/survivor_range_panel.gd)，`survivor_hud.gd` 降至 269 行。
  3. **2.5D 斜俯视过渡**：营地大厅采用 **`y_sort_enabled = true` + 立体台基/立面/投影/飞檐** 做出伪 2.5D 纵深遮挡；同时向用户明确对比「2D 斜俯视伪 2.5D」与「Godot `Node3D` 真正 2.5D 俯角摄像机」，待用户拍板是否在后续阶段迁移至 `Node3D`。
  4. **导航闭环与通关解锁**：标题页按钮升级为 `进入营地大厅（割草模式）`（`project.godot` 仍保持暂不改默认主场景）；通关普通/精英试炼后按 `chapters.json` 的 `unlock_gu_on_clear` 解锁对应蛊虫并写入 `MetaProgress` 落盘。
- **理由**：完整打通 `标题页 ↔ 营地大厅 ↔ 试炼之门（普通/精英/无尽/靶场） ↔ 暂停/结算 ↔ 营地大厅` 闭环，且全部新增规则均具备独立纯逻辑单测。

---

## 2026-12-25：2D/2.5D 肉鸽割草转型（Phase 4：完整「蛊虫图鉴」面板与 1~4 转动态演示）

- **问题**：用户确认先维持现有 2D 斜俯视伪 2.5D（是否迁 `Node3D` 留待 Phase 5 结合实机观感决定），要求立即完成图鉴石碑对应的完整「蛊虫图鉴」面板，覆盖全部 78 只蛊、三维组合筛选及 1~4 转动态效果演示，并顺手瘦身 `survivor_battle.gd`。
- **决定**：
  1. **纯逻辑筛选与原型推断**：新增 [gu_codex_filter.gd](../core/survivors/gu_codex_filter.gd)，支持 `类型 + 标签 + 流派` 三维叠加筛选与关键词搜索；流派芯片由 `collect_path_counts()` 动态汇总（仅显示有蛊虫的 **21 个流派**并带数量角标），避免满屏空流派。
  2. **1~4 转动态演示**：新增 [gu_tier_preview.gd](../scenes/lobby/gu_tier_preview.gd) 使用纯 `_draw()` 循环演示 `projectile`（扇形弹道/穿透/爆环）、`summon`（灵犬扑咬）、`shield` / `heal` / `passive`（光环脉动）及 `special`（春秋蝉光阴涟漪），并在界面显式区分 `精配实装` 与 `图鉴预览`。
  3. **面板拆分与靶场联动**：图鉴拆分为 [gu_codex_panel.gd](../scenes/lobby/gu_codex_panel.gd)（316 行）与 [gu_codex_detail.gd](../scenes/lobby/gu_codex_detail.gd)（232 行），列表清理时先 `remove_child` 再 `queue_free` 消除同帧闪烁；支持已解锁主攻蛊设为默认开局主攻（持久化 `MetaProgress`）及一键 `前往试蛊靶场测试`。
  4. **战斗脚本瘦身**：抽离 [range_target_controller.gd](../scenes/battle/range_target_controller.gd)（81 行），`survivor_battle.gd` 由 530 行降至 484 行。
- **理由**：完整覆盖全部 78 只蛊的浏览与 1~4 转可视化，且无新依赖、无破坏现有玩法或 `project.godot`。

---

## 2026-12-25：2D/2.5D 肉鸽割草转型（Phase 5：视觉精修、程序化音效、默认入口切换与导出文档）

- **问题**：需完成最终视觉与打击感精修、零外部依赖音效、默认入口切换至营地大厅（同时保留旧版回合制归档入口）、双端触控适配、性能压测与导出指引。
- **决定**：
  1. **渲染视角**：维持 2D 斜俯视伪 2.5D（不迁 `Node3D`），通过飘动水墨山雾微尘、椭圆脚底投影、行走起伏、朝向微点、暴击弹性飘字、屏幕微震、升级金色涟漪、经验珠磁吸拖尾与低血量（`< 30%`）边缘红脉警示全面提升层次与打击感。
  2. **零依赖程序化音效**：新增 [audio_manager.gd](../autoload/audio_manager.gd)（内存合成 11 种 16-bit PCM `AudioStreamWAV`），带最小间隔节流与微弱随机音高，联动 `MetaProgress.settings.master_volume`（支持静音 `0.0` 与实时试听）。
  3. **主入口切换与旧版归档**：将 `project.godot` 的 `run/main_scene` 切换为 `res://scenes/lobby/survivor_lobby.tscn`、`window/stretch/aspect` 设为 `expand`（自适应手机宽屏），注册 `AudioManager` autoload；在大厅「道心石碑」设置中保留 `旧版回合制模式（归档）` 跳转回 `res://ui/main.tscn`。
  4. **触控默认值与导出指引**：`DEFAULT_SETTINGS.touch_controls` 默认 `true` 并支持暂停菜单/道心石碑随时开关；编写 [EXPORT_GUIDE.md](EXPORT_GUIDE.md)，不预提交未经本地模板验证的 `export_presets.cfg`。
- **理由**：形成完整可发布、可回归、双端友好且零外部音频版权风险的成品基线，随时可供实机验收与后续合并 `main`。

---

## 2026-12-25：真 2.5D 透视渲染升级（`feat/render-3d-25d`：R1 / R2 / R3）

- **问题**：用户希望在独立渲染分支上将营地大厅与战斗场景的视觉层升级为 Godot `Node3D` 倾斜透视摄像机 + 3D 地面/立体石台/石碑 + 2D Billboard 纸片人角色，同时 100% 复用 `core/survivors/` 与现有 2D UI 面板，并避开 `gl_compatibility` / WebGL2 性能坑与透视远端刷怪穿帮问题。
- **决定**：
  1. **轴向与分层防闪烁**：[render_3d_coord.gd](../scenes/render3d/render_3d_coord.gd) 采用 `PX_TO_M = 0.01`（`XY → XZ` 零翻转），贴地元素严格错开高度并配递进 `render_priority`（`GROUND 0.0` / `SHADOW 0.012` / `PATH 0.016` / `LAMP_GLOW 0.018` / `RUNE 0.020` / `INTERACT 0.028` / `PORTAL_PAD 0.036` / `ORB 0.24` / `PROJECTILE 0.42`）。
  2. **低成本 2.5D 美术与投影方案**：关闭全部实时阴影，使用贴地椭圆接触阴影、`ALPHA_CUT_DISCARD` 纸片人 Billboard 与共享程序化纹理缓存（`BillboardTextureFactory` / `BattleTextureFactory`）；敌方血条用单 pass 2D `BattleHpOverlay2D` 绘制，伤害飘字复用 `BattleDamageTextNode` 对象池并通过 `project_to_screen()`（含 `is_position_behind()` 保护）投射至屏幕，规避 `Label3D` 在 WebGL2/手机端的字库重建开销。
  3. **视锥梯形四边外扩刷怪**：`1280×720` 下 `FOV 40° / pitch -56°` 远端角点半径达 `10.99 m`（近镜 `+Z` 仅 `3.74 m`），R3 在 `Render3DCoord` 新增 `compute_frustum_ground_quad()` 与 `sample_trapezoid_outer_pos_logic()`，在 3D 战场沿梯形四边外扩 `1.00 ~ 1.75 m` 均匀刷怪，既保证四边零穿帮又消除近镜端长距离空走；原 2D `WaveSpawner` 与 `750 / 860 px` 常量保持不变。
  4. **默认入口与双渲染模式互切**：R3 将 `project.godot` 的 `run/main_scene` 切为 `res://scenes/render3d/lobby_3d.tscn`；在 `MetaProgress.DEFAULT_SETTINGS` 新增向后兼容键 `render_mode`（默认 `"3d"`），在两个大厅顶部栏与「道心石碑 → 设置」均提供 `2.5D 透视 ↔ 2D 俯视` 一键切换，并完整保留 `旧版回合制模式（归档）`。
- **理由**：完整实现「真 2.5D 透视（默认）+ 2D 俯视轻量 + 旧版回合制归档」三形态共存，全部纯逻辑零改动复用，自动化测试与 3D `128 敌 + 64 投射物` 压测均健康通过。

---

## 2026-12-26：按赶路天数规划任务路线

- **问题**：任务的地点提示包含地标、多个地名和地图外地点，不能直接用中文匹配道路。跳过中间地点还会绕开途中的事件与每日结算。
- **决定**：在 `quests.json` 中用 `target_location_id` 指定推荐目的地，可用 `target_landmark_id` 预选对应详图内的地标。跨地点剧情指向一个相关地点，缺少对应地标时仅定位到地点。任意地点和图外剧情用 `route_note` 解释。加载时检查地点与地标引用。
- **行程**：`TravelRoute.plan()` 只遍历已发现地点，使用 Dijkstra 按道路天数最小化总耗时，同耗时沿用配置遍历顺序。路线由当前位置与追踪目标即时计算，不入存档。预览不推进时间，启程只调用一次 `WorldActions.travel()`，有待处理事件、战斗或结局时禁用启程。
- **取舍**：保留任务与自由探索并行的规则，地点仅作引导。预计用时只计赶路，不计途中额外选择和任务消耗。

---

## 2026-12-26：守蛊人动作与瞄准分离

- **问题**　2D 战斗刷新瞄准时会清掉移动状态。仅靠输入切换步态还会让人物在营地边界原地踏步。
- **决定**　2D 与 2.5D 共用 [SurvivorHeroMotion](../scenes/widgets/survivor_hero_motion.gd)，按每帧实际位移累计步长。向左时镜像，纯纵向保留朝向，停步使用静态立绘。按每格脚底校准偏移，内置立绘根据镜头俯角修正显示比例。自定义主角单图优先，头像可独立替换。
- **理由**　两种渲染模式都可复用同一组原画，步速能跟随移速变化。动作只读位移，技能目标、碰撞和存档保持原有逻辑。

---

## 2026-12-26：青茅山卷独立入口

- **问题**　营地兽潮以击杀和升级为主，无法表现丙等资质、前世情报和家族资源分配如何左右方源的判断。
- **决定**　新入口用 [场景与选项](../data/qingmao.json) 驱动 [独立进度](../core/sim/qingmao_run.gd)，平衡参数在 [balance.json](../data/balance.json) 的 `qingmao` 小节。界面只呈现状态和转交输入。原有存档、营地和战斗保留，两个入口测试跟随启动配置调整，旧场景的实例化和切换测试保留。
- **改编界限**　主线取材于第一卷开篇至第二十六章，压缩了赶路、时间和收支。原文在初炼酒虫与随后盘账处的耗石记述有出入，游戏采用六块的回顾值，保留买酒后两块、获遗藏后十七块、考核前二十块三个节点。画面、对白为改编，岔路和四夜挑战是推演。月刃的瞄准速度、自愈窗口和试修借石成本是游戏参数。
- **存档**　独立文件记录版本和选择序列，不存原著文本。读档重演合法选项，考核只在三次出手完毕后落盘，重试先退还整轮消耗与奖励。每晚选择一次，先校验粮食与真元，再一并结算喂食、修行和夜数。没有改变旧模式的时间流。后续修改既有选项顺序须同时迁移存档。

---

## 2026-12-26：古月山寨的空间与交互

- **入口**　启动即进入可步行的三维坡地。地点事件需要靠近后手动触发，日常探索无需先完成剧情。两项默认入口测试随之更新，保留原有玩法测试。
- **依据**　原著第四章交代家主阁居中、五层、阁前广场与向下的石梯，第八章交代蛊室与学堂相邻。后山按竹林、白花、溪流与水帘后的石缝组织。宅院方位与地标间距属关卡设计，比例经压缩。
- **表现**　使用正交镜头、三维地形、手绘风格图集和水流着色器。建筑从脚底排序，主角在背后时淡出。人物前后方向单独取帧，左右复用侧向镜像。
- **路径与存档**　手动行走和半米网格寻路共享阻挡区域。场景入口切换时重建网格。存档保存区域、坐标、足迹、进度、真元及命中数，按进度重算元石。探索不推进旧模拟的天数。

---

## 2026-12-26：远端全分支并入 `main` 与四大玩法统一互通

- **问题**：远端 `origin` 并行存在 `feat/guyue-village-25d`、`feat/qingmao-rebirth`、`feat/render3d-character-walk`、`feat/survivors-pivot`、`feat/render-3d-25d`、`feat/quest-route-guide` 等多条功能分支，主干 `main` 落后于各条功能线，且部分新场景仅能通过 F6 单独启动，缺乏统一导航闭环。
- **决定**：
  1. **完整保留全部历史与功能**：按 `git fetch origin` 拉齐全部远端分支，顺序合并进 `main`，保留全部 4 套玩法与独立存档（`guyue_walk_v1.json`、`qingmao_v1.json`、`save_meta.json`、`save_run.json`），零删除旧机制。
  2. **合并冲突统一取舍**：
     - `data/quests.json` 同时保留 `feat/survivors-pivot` 的地名/蛊名统一（`古月山寨`、`白豕蛊`）与 `feat/quest-route-guide` 的全部 `target_location_id` / `target_landmark_id` / `route_note` 路线指引字段。
     - 试炼大厅与战场同时保留 `feat/render-3d-25d` 的 7 项 3D 视觉精修与 `feat/render3d-character-walk` 的 `SurvivorHeroMotion` 位移驱动步态（`1122×1402` 高清守蛊人待机/行走条纹），并在 `SurvivorHeroMotion.prepare_3d()` 叠加 `alpha_scissor_threshold = 0.48`；保留 `portrait_fangyuan.png` 与 `hero_fangyuan_walk_0..3.png` 槽位，移除会遮蔽高清守蛊人的冗余低清 `hero_fangyuan.png`（自定义单图覆盖逻辑维持不变）。
  3. **主入口与四向互通**：保留最新默认主入口 `res://scenes/village/guyue.tscn`，在古月山寨 HUD/舆图、青茅山重生篇 Esc 菜单、2.5D/2D 试炼大厅道心石碑与顶栏、以及南疆大地图标题页全面打通四模式双向跳转，全部文案配置在 `data/guyue.json`、`data/qingmao.json` 与 `ui/ui_texts.gd`。
- **理由**：玩家只需在 `main` 按一次 F5 即可畅玩全部四个分支成果，各模式存档彼此隔离、零相互破坏，且全部 29 个测试脚本 / 137 项 GUT 测试在锁定引擎 `4.7.2-stable` 下一次通过。
