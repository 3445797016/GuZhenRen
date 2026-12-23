# 配置数据结构规范（data_schema）

本文档定义 `res://data/` 下全部 10 个 JSON 配置文件的字段、类型、是否必填、取值范围与跨表引用约束。加载器 [data_loader.gd](../core/data/data_loader.gd) 严格按此规范校验。

## 通用约定

- **ID 规范**：所有条目 `id` 必须匹配 `^[a-z][a-z0-9_]*$`（小写 `snake_case`），且在**全局所有表之间唯一**。
- **整数转换**：Godot 解析 JSON 时数字默认转为 `float`。若字段要求 `int`，加载器仅接受整数值（`floor(v) == v` 且无小数误差）并转换为 `int`，带小数的值将报错。
- **容器结构**：除 `balance.json` 为顶层 JSON 对象外，其余 9 个文件顶层均为 JSON 数组 `[ { "id": "...", ... }, ... ]`。
- **错误格式**：`[文件名] 条目id.字段路径: 问题描述`（如 `[gu.json] ember_spark.food_item_id: 引用的物品 "bad_id" 不存在`）。无 `id` 的条目以索引 `[i]` 标识；`balance.json` 固定使用 `balance` 作为条目标识。
- **错误收集**：一次性收集所有文件、所有条目的全部错误后统一返回，不在首个错误处中断。
- **效果对象（`EffectDef`）**（被 `gu.json` 与 `combos.json` 共用）：

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `type` | `String` | 是 | `damage` / `heal` / `shield` / `apply_buff` / `drain_essence` / `restore_essence` / `dispel` |
| `power` | `float` | 是 | `>= 0.0`（伤害/治疗/护盾/吸元/回元基础值；`dispel` 可为 `0`） |
| `target` | `String` | 否 | `enemy` / `self`，默认按效果类型推断 |
| `path` | `String` | 否 | 流派 ID（空字符串表示继承所属蛊/合击主流派） |
| `buff_id` | `String` | 条件 | 当 `type == "apply_buff"` 时必填（`snake_case`） |
| `stacks` | `int` | 否 | `>= 1`，默认 `1` |
| `duration` | `int` | 否 | `>= 0`（回合数），默认 `0` |
| `params` | `Dictionary` | 否 | 扩展参数（如 `restore_ratio`、`consume_buff`、`bonus_per_stack`、`power_per_turn`、`speed_delta`、`damage_mult`、`defense_delta`、`dispel_type`、`count`） |

---

## 1. `paths.json`（流派及冲突关系）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空中文显示名 |
| `description` | `String` | 是 | 非空定位说明 |
| `color_hex` | `String` | 是 | 占位颜色，格式 `#RRGGBB` |
| `conflict_paths` | `Array[String]` | 是 | 互斥流派 ID 列表，**跨表/自引用校验**须存在于 `paths.json` 且不能包含自身 |

---

## 2. `talents.json`（资质）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空显示名（丁等/丙等/乙等/甲等） |
| `aperture_cap_ratio` | `float` | 是 | `(0.0, 1.0]` 灵窍容量比例 |
| `regen_mult` | `float` | 是 | `> 0.0` 日恢复与修炼倍率 |
| `breakthrough_bonus` | `float` | 是 | `[-0.5, 0.5]` 大境界突破加成 |
| `comprehension_bonus` | `int` | 否 | `[-5, 10]` 悟性修正，默认 `0` |
| `weight` | `float` | 是 | `>= 0.0` 开局随机抽取权重 |
| `description` | `String` | 是 | 非空说明 |

---

## 3. `items.json`（食料、辅材、杂物）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空显示名 |
| `category` | `String` | 是 | `food` / `material` / `food_material` / `consumable` / `junk` |
| `base_price` | `int` | 是 | `>= 0` 基础灵石价格 |
| `description` | `String` | 是 | 非空用途说明 |
| `effects` | `Dictionary` | 否 | 辅材功能参数（如 `breakthrough_bonus`、`max_per_breakthrough`、`lifespan_gain_days`、`max_uses_per_run`） |

---

## 4. `gu.json`（蛊定义）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空显示名 |
| `path_id` | `String` | 是 | 引用 `paths.json` |
| `rank` | `int` | 是 | `[1, 3]`（MVP 为一至三转） |
| `tags` | `Array[String]` | 是 | 非空标签列表（`attack`/`shield`/`burn`/`control`/`defense`/`drain`/`burst`/`heal`/`support`/`debuff`/`dispel`） |
| `essence_cost` | `int` | 是 | `>= 1` 单次催动基础本元消耗 |
| `daily_hunger` | `int` | 是 | `>= 1` 每日饱食度下降 |
| `food_item_id` | `String` | 是 | 引用 `items.json`（主食料） |
| `food_restore` | `int` | 是 | `[1, 100]` 单份主食料恢复饱食度 |
| `alt_food_item_ids` | `Array[String]` | 否 | 引用 `items.json`（替代食料，恢复率取 `balance.alt_food_restore_ratio`） |
| `max_starve_days_override` | `int` | 否 | `0` 表示使用 `balance.max_starve_days_by_rank`，否则 `>= 1` |
| `base_price` | `int` | 是 | `>= 0` 参考市价 |
| `description` | `String` | 是 | 非空说明 |
| `effects` | `Array[EffectDef]` | 是 | 至少 1 个效果 |
| `acquisition_hint` | `String` | 否 | 获取提示文案 |

---

## 5. `combos.json`（合击）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空显示名 |
| `description` | `String` | 是 | 非空说明 |
| `primary_path` | `String` | 是 | 引用 `paths.json` |
| `path_mode` | `String` | 否 | `primary` / `hybrid_average`，默认 `primary` |
| `hybrid_paths` | `Array[String]` | 条件 | 当 `path_mode == "hybrid_average"` 时必填，引用 `paths.json`，至少 2 项 |
| `universal_bonus` | `float` | 否 | `>= 0.0` 额外通用倍率加成（如 `0.15`），默认 `0.0` |
| `essence_cost_mult` | `float` | 是 | `> 0.0` 乘以槽位蛊消耗总和 |
| `flat_essence_cost` | `int` | 否 | `>= 0` 附加固定本元消耗，默认 `0` |
| `slots` | `Array[ComboSlot]` | 是 | 至少 2 个槽位 |
| `effects` | `Array[EffectDef]` | 是 | 至少 1 个效果 |

**`ComboSlot` 字段**：

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `gu_id` | `String` | 否 | 指定蛊 ID（引用 `gu.json`） |
| `path_id` | `String` | 否 | 指定流派 ID（引用 `paths.json`） |
| `path_ids` | `Array[String]` | 否 | 可选流派集合（任一满足，引用 `paths.json`） |
| `tags_all` | `Array[String]` | 否 | 须包含全部指定标签 |
| `tags_any` | `Array[String]` | 否 | 满足任一标签即可 |
| `min_rank` | `int` | 否 | `[1, 3]`，默认 `1` |

*(注：每个槽位至少须指定 `gu_id`、`path_id`、`path_ids`、`tags_all`、`tags_any` 中一项。)*

---

## 6. `recipes.json`（炼方）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空显示名 |
| `primary_path` | `String` | 是 | 引用 `paths.json` |
| `inputs` | `Array[RecipeInput]` | 是 | 至少 1 项 |
| `outputs` | `Array[RecipeOutput]` | 是 | 至少 1 项 |
| `base_success_rate` | `float` | 是 | `(0.0, 1.0]` |
| `essence_cost` | `int` | 是 | `>= 0` |
| `days_cost` | `int` | 是 | `>= 1` |
| `fail_policy` | `String` | 是 | `lose_all` / `refund_partial` |
| `dao_mark_reward` | `int` | 否 | `>= 0` 首次或每次成功奖励道纹，默认 `0` |
| `known_by_default` | `bool` | 是 | 是否开局默认已知 |
| `unlock_hint` | `String` | 是 | 解锁提示文本 |
| `description` | `String` | 是 | 非空说明 |

**`RecipeInput` 字段**：
- `kind`: `"gu" | "item"`（必填）
- `ref_id`: `String`（必填，对应引用 `gu.json` 或 `items.json`）
- `count`: `int`（必填，`>= 1`）
- `is_primary`: `bool`（可选，默认 `false`；用于标记主材/主蛊）

**`RecipeOutput` 字段**：
- `kind`: `"gu" | "item"`（必填）
- `ref_id`: `String`（必填，对应引用 `gu.json` 或 `items.json`）
- `count`: `int`（必填，`>= 1`）

---

## 7. `locations.json`（节点地图地点）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空显示名 |
| `description` | `String` | 是 | 非空描述 |
| `danger_level` | `int` | 是 | `[0, 4]`（0 安全，1–3 对应一至三转，4 极高） |
| `is_secret` | `bool` | 是 | 是否初始隐藏秘地 |
| `is_safe_zone` | `bool` | 否 | 默认 `false` |
| `has_market` | `bool` | 否 | 默认 `false` |
| `has_alchemy_room` | `bool` | 否 | 默认 `false` |
| `price_mult` | `float` | 否 | `> 0.0`，默认 `1.0` |
| `map_pos` | `Array[float]` | 是 | 长度为 2 的 `[x, y]` 归一化坐标（`[0.0, 1.0]`），用于节点地图占位布局 |
| `actions` | `Array[String]` | 是 | 可执行行动类型列表（`cultivate`/`gather`/`trade`/`alchemy`/`deduce`/`intel`/`rest`/`explore`） |
| `neighbors` | `Array[Edge]` | 是 | `{ "location_id": String, "days": int (>=1) }`；引用 `locations.json` 且不得自环 |
| `gather_drops` | `Array[Drop]` | 否 | `{ "kind": "item"\|"gu", "ref_id": String, "weight": float (>0), "min_count": int (>=1), "max_count": int (>=min_count) }` |
| `shop_items` | `Array[ShopEntry]` | 否 | `{ "kind": "item"\|"gu", "ref_id": String, "stock": int (>=0, 0为无限) }` |
| `intel_cost` | `int` | 否 | `>= 0` 打探消息费用，默认 `0` |

---

## 8. `npcs.json`（NPC）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空姓名 |
| `title` | `String` | 是 | 非空身份称谓 |
| `rank` | `int` | 是 | `[1, 3]` |
| `sub_stage` | `int` | 是 | `[0, 3]`（初/中/高/巅峰） |
| `talent_id` | `String` | 是 | 引用 `talents.json` |
| `primary_path` | `String` | 是 | 引用 `paths.json` |
| `home_location_id` | `String` | 是 | 引用 `locations.json` |
| `roam_location_ids` | `Array[String]` | 是 | 引用 `locations.json` |
| `personality` | `Dictionary` | 是 | 必含 `greed`、`caution`、`loyalty`、`ambition`，均为 `[0.0, 1.0]` |
| `initial_gu` | `Array[String]` | 是 | 引用 `gu.json`（至少 1 只，且不超过该转灵窍槽位） |
| `initial_items` | `Dictionary` | 否 | `{ item_id: count (>=1) }`，键引用 `items.json` |
| `initial_stones` | `int` | 是 | `>= 0` |
| `initial_dao_marks` | `Dictionary` | 否 | `{ path_id: amount (>=0) }`，键引用 `paths.json` |
| `secrets` | `Array[Dictionary]` | 是 | 每项含 `id`（`snake_case`）、`text`（非空）、可选 `unlocks_recipe_id` / `unlocks_location_id` |
| `initial_player_relation` | `Dictionary` | 是 | 含 `affinity`（`[-100,100]`）、`trust`（`[0,100]`）、`grudge`（`[0,100]`） |
| `description` | `String` | 是 | 非空人物简述 |

---

## 9. `events.json`（世界与条件事件）

顶层：数组 `Array[Object]`。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `id` | `String` | 是 | 全局唯一 `snake_case` |
| `name` | `String` | 是 | 非空事件标题 |
| `text` | `String` | 是 | 非空事件正文 |
| `trigger_type` | `String` | 是 | `fixed`（固定日期） / `conditional`（条件触发） |
| `trigger_days` | `Array[int]` | 条件 | `fixed` 时必填，各项 `>= 1` |
| `window_days` | `int` | 否 | `>= 0` 事件持续窗口天数（如雾冢 30 天），默认 `0` |
| `location_ids` | `Array[String]` | 否 | 触发地点列表，引用 `locations.json`（空表示任意地点） |
| `involved_npc_ids` | `Array[String]` | 否 | 涉及 NPC 列表，引用 `npcs.json` |
| `conditions` | `Dictionary` | 否 | 条件参数（如 `min_day`、`max_day`、`min_rank`、`requires_starving_gu`、`probability`、`repeatable`、`once_per_run`） |
| `record_intel` | `bool` | 否 | 触发后是否写入永久情报事件表，默认 `false` |
| `intel_hint` | `String` | 否 | 前世记忆面板中显示的简要提示 |
| `choices` | `Array[EventChoice]` | 是 | 至少 1 个选项（MVP 通常 2–4 个） |

**`EventChoice` 字段**：
- `id`: `String`（必填，选项内 `snake_case`）
- `label`: `String`（必填，按钮显示文本）
- `requirements`: `Dictionary`（可选，如 `spirit_stones`、`knows_npc_secret`、`knows_location`、`min_rank`、`has_item`）
- `outcomes`: `Dictionary`（可选，支持 `text`、`spirit_stones`、`hp_delta`、`reputation_delta`、`lifespan_delta`、`grant_gu_ids`、`grant_items`、`grant_dao_marks`、`unlock_recipe_ids`、`unlock_location_ids`、`reveal_npc_secrets`、`start_combat_npc_id`、`relation_deltas`、`trigger_ending_id`、`allow_flee`、`apply_buff_id`、`buff_days`）

*(跨表校验将检查 `grant_gu_ids`、`grant_items`、`grant_dao_marks`、`unlock_recipe_ids`、`unlock_location_ids`、`reveal_npc_secrets`、`start_combat_npc_id`、`relation_deltas` 及 `requirements` 中的引用有效性。)*

---

## 10. `balance.json`（全局数值系数）

顶层：单个 JSON 对象 `Object`（所有公式系数集中存放于此）。

| 字段 | 类型 | 必填 | 取值范围 / 说明 |
|---|---|---|---|
| `starting_stones` | `int` | 是 | `>= 0` |
| `starting_reputation` | `int` | 是 | `>= 0` |
| `starting_comprehension` | `int` | 是 | `>= 1` |
| `starting_lifespan_days` | `int` | 是 | `>= 1`（拍板：450） |
| `starting_age_years` | `int` | 是 | `>= 1`（16） |
| `starting_location_id` | `String` | 是 | 引用 `locations.json`（`stone_reed_village`） |
| `days_per_month` | `int` | 是 | `>= 1`（30） |
| `months_per_year` | `int` | 是 | `>= 1`（12） |
| `base_hp_by_rank` | `Array[int]` | 是 | 长度 3，均 `> 0`（`[80, 140, 220]`） |
| `sub_stage_hp_bonus` | `Array[int]` | 是 | 长度 4，均 `>= 0`（`[0, 10, 22, 36]`） |
| `base_speed` | `int` | 是 | `>= 1`（10） |
| `rank_speed_bonus` | `Array[int]` | 是 | 长度 3，均 `>= 0`（`[0, 4, 9]`） |
| `base_defense` | `int` | 是 | `>= 0`（2） |
| `rank_defense_bonus` | `Array[int]` | 是 | 长度 3，均 `>= 0`（`[0, 3, 7]`） |
| `gu_slot_cap_by_rank` | `Array[int]` | 是 | 长度 3，均 `>= 1`（`[4, 6, 8]`） |
| `base_essence_by_rank` | `Array[int]` | 是 | 长度 3，均 `>= 1`（`[100, 200, 360]`） |
| `sub_stage_essence_mult` | `Array[float]` | 是 | 长度 4，均 `> 0.0`（`[1.0, 1.15, 1.32, 1.50]`） |
| `base_daily_regen_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.25`） |
| `cultivate_regen_bonus` | `float` | 是 | `>= 0.0`（`0.20`） |
| `stone_to_essence` | `int` | 是 | `>= 1`（`15`） |
| `stage_progress_req` | `Array[Array[int]]` | 是 | 3×4 正整数矩阵 |
| `base_cultivate_gain` | `float` | 是 | `> 0.0`（`10.0`） |
| `stone_cultivate_cost` | `int` | 是 | `>= 0`（`3`） |
| `stone_cultivate_mult` | `float` | 是 | `>= 1.0`（`1.6`） |
| `sub_break_min_essence_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.50`） |
| `sub_break_essence_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.30`） |
| `rank_break_min_essence_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.80`） |
| `rank_break_essence_cost_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.70`） |
| `base_rank_break_rate` | `Array[float]` | 是 | 长度 2（一→二、二→三），`(0.0, 1.0]`（`[0.55, 0.38]`） |
| `fail_pity_bonus` | `float` | 是 | `>= 0.0`（`0.10`） |
| `rank_break_rate_min` | `float` | 是 | `[0.0, 1.0]`（`0.15`） |
| `rank_break_rate_max` | `float` | 是 | `[rank_break_rate_min, 1.0]`（`0.95`） |
| `break_fail_progress_loss` | `float` | 是 | `[0.0, 1.0]`（`0.25`） |
| `break_fail_hp_loss_ratio` | `float` | 是 | `[0.0, 1.0]`（`0.25`） |
| `break_fail_debuff_days` | `int` | 是 | `>= 0`（`5`） |
| `break_fail_regen_penalty` | `float` | 是 | `[-1.0, 0.0]`（`-0.30`） |
| `lifespan_gain_by_rank` | `Array[int]` | 是 | 长度 3，均 `>= 0`（`[0, 180, 300]`） |
| `refine_essence_req_by_rank` | `Array[int]` | 是 | 长度 3，均 `>= 1`（`[40, 100, 220]`） |
| `cross_rank_refine_efficiency` | `float` | 是 | `(0.0, 1.0]`（`0.50`） |
| `cross_rank_refine_hp_loss` | `int` | 是 | `>= 0`（`6`） |
| `gu_initial_satiety` | `int` | 是 | `[1, 100]`（`75`） |
| `alt_food_restore_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.60`） |
| `starve_threshold` | `int` | 是 | `[0, 100]`（`20`） |
| `max_starve_days_by_rank` | `Array[int]` | 是 | 长度 3，均 `>= 1`（`[6, 5, 4]`） |
| `gu_remnant_item_id` | `String` | 是 | 引用 `items.json`（`item_gu_remnant`） |
| `cross_rank_cost_mult` | `float` | 是 | `>= 1.0`（`1.8`） |
| `combat_satiety_cost` | `int` | 是 | `>= 0`（`2`） |
| `combat_satiety_cap_per_battle` | `int` | 是 | `>= 0`（`6`） |
| `dao_mark_own_scale` | `float` | 是 | `> 0.0`（`200.0`） |
| `dao_mark_conflict_scale` | `float` | 是 | `> 0.0`（`160.0`） |
| `dao_mark_min_mult` | `float` | 是 | `> 0.0`（`0.50`） |
| `dao_mark_max_mult` | `float` | 是 | `>= dao_mark_min_mult`（`2.20`） |
| `dao_mark_on_refine_per_rank` | `int` | 是 | `>= 0`（`8`） |
| `dao_mark_on_break_per_rank` | `int` | 是 | `>= 0`（`15`） |
| `recipe_refund_ratio` | `float` | 是 | `[0.0, 1.0]`（`0.50`） |
| `recipe_dao_bonus_scale` | `float` | 是 | `> 0.0`（`400.0`） |
| `recipe_dao_bonus_cap` | `float` | 是 | `>= 0.0`（`0.15`） |
| `recipe_comp_bonus_per_point` | `float` | 是 | `>= 0.0`（`0.01`） |
| `recipe_comp_bonus_cap` | `float` | 是 | `>= 0.0`（`0.10`） |
| `recipe_rate_min` | `float` | 是 | `[0.0, 1.0]`（`0.10`） |
| `recipe_rate_max` | `float` | 是 | `[recipe_rate_min, 1.0]`（`0.95`） |
| `deduce_essence_cost` | `int` | 是 | `>= 0`（`15`） |
| `deduce_days_cost` | `int` | 是 | `>= 1`（`2`） |
| `deduce_base_rate` | `float` | 是 | `[0.0, 1.0]`（`0.40`） |
| `deduce_comp_bonus_per_point` | `float` | 是 | `>= 0.0`（`0.03`） |
| `deduce_rate_min` | `float` | 是 | `[0.0, 1.0]`（`0.20`） |
| `deduce_rate_max` | `float` | 是 | `[deduce_rate_min, 1.0]`（`0.85`） |
| `init_random_jitter` | `int` | 是 | `>= 0`（`1`） |
| `defend_damage_mult` | `float` | 是 | `[0.0, 1.0]`（`0.50`） |
| `defend_essence_restore_ratio` | `float` | 是 | `[0.0, 1.0]`（`0.10`） |
| `flee_base_rate` | `float` | 是 | `[0.0, 1.0]`（`0.45`） |
| `flee_speed_factor` | `float` | 是 | `>= 0.0`（`0.05`） |
| `flee_rate_min` | `float` | 是 | `[0.0, 1.0]`（`0.15`） |
| `flee_rate_max` | `float` | 是 | `[flee_rate_min, 1.0]`（`0.85`） |
| `rank_diff_high_bonus` | `float` | 是 | `>= 0.0`（`0.15`） |
| `rank_diff_low_penalty` | `float` | 是 | `>= 0.0`（`0.12`） |
| `rank_diff_min_mult` | `float` | 是 | `> 0.0`（`0.65`） |
| `damage_jitter_min` | `float` | 是 | `> 0.0`（`0.95`） |
| `damage_jitter_max` | `float` | 是 | `>= damage_jitter_min`（`1.05`） |
| `ai_utility_jitter` | `float` | 是 | `>= 0.0`（`0.05`） |
| `betray_threshold_mult` | `float` | 是 | `> 0.0`（`1.15`） |
| `offscreen_power_weights` | `Dictionary` | 是 | 含 `rank`、`sub_stage`、`gu_count`、`dao_mark_avg` 权重浮点值 |
| `sell_ratio` | `float` | 是 | `(0.0, 1.0]`（`0.55`） |
| `reputation_discount_step` | `int` | 是 | `>= 1`（`20`） |
| `reputation_discount_per_step` | `float` | 是 | `[0.0, 1.0]`（`0.05`） |
| `reputation_discount_cap` | `float` | 是 | `[0.0, 1.0]`（`0.15`） |
| `ally_intel_trust_threshold` | `int` | 是 | `[0, 100]`（`70`） |
| `starter_gu_ids` | `Array[String]` | 是 | 引用 `gu.json`（启灵可选三蛊） |
| `victory_boss_npc_id` | `String` | 是 | 引用 `npcs.json`（`npc_shao_duyan`） |
| `victory_tomb_location_id` | `String` | 是 | 引用 `locations.json`（`fog_tomb`） |
| `victory_tomb_gu_id` | `String` | 是 | 引用 `gu.json`（`moss_ancient_seed`） |
