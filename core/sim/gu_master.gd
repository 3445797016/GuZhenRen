class_name GuMaster
extends RefCounted
## 蛊师运行时实体（纯逻辑，玩家与 NPC 共用）。

const SUB_STAGE_NAMES: Array[String] = ["初阶", "中阶", "高阶", "巅峰"]

var id: String = "player"
var name: String = ""
var is_player: bool = true
var talent_id: String = "talent_c"
var rank: int = 1
var sub_stage: int = 0
var cultivation_progress: float = 0.0
var breakthrough_fail_count: int = 0

var hp: int = 80
var essence: int = 0
var lifespan_days: int = 450
var spirit_stones: int = 0
var reputation: int = 0
var comprehension: int = 10
var location_id: String = ""
var alive: bool = true
var death_cause: String = ""

var stat_block: StatBlock = StatBlock.new()
var buffs: BuffManager = BuffManager.new()

var dao_marks: Dictionary = {}
var items: Dictionary = {}
var item_uses: Dictionary = {}
var gu_list: Array[GuInstance] = []


func _init() -> void:
	stat_block.set_bounds("max_hp", 1.0)
	stat_block.set_bounds("speed", 1.0)
	stat_block.set_bounds("defense", 0.0)
	stat_block.set_bounds("max_essence", 1.0)
	stat_block.set_bounds("essence_regen_mult", 0.0)
	stat_block.set_base("essence_regen_mult", 1.0)
	stat_block.set_base("damage_taken_mult", 1.0)
	stat_block.set_bounds("damage_taken_mult", 0.0)
	stat_block.set_base("damage_dealt_mult", 1.0)
	stat_block.set_bounds("damage_dealt_mult", 0.0)
	buffs = BuffManager.new(id, stat_block)


## 根据配置初始化一名新开局蛊师。
static func create_new(
	p_id: String,
	p_name: String,
	p_talent_id: String,
	tables: DataTables,
	p_is_player: bool = true
) -> GuMaster:
	var m: GuMaster = GuMaster.new()
	var b: BalanceDef = tables.get_balance()
	var t: TalentDef = tables.get_talent(p_talent_id)
	m.id = p_id
	m.buffs.owner_id = p_id
	m.name = p_name
	m.is_player = p_is_player
	m.talent_id = p_talent_id
	m.rank = 1
	m.sub_stage = 0
	m.cultivation_progress = 0.0
	m.breakthrough_fail_count = 0
	m.comprehension = b.starting_comprehension + (t.comprehension_bonus if t != null else 0)
	m.spirit_stones = b.starting_stones
	m.reputation = b.starting_reputation
	m.lifespan_days = b.starting_lifespan_days
	m.location_id = b.starting_location_id
	m.sync_base_stats(tables)
	m.hp = m.get_max_hp(tables)
	m.essence = m.get_max_essence(tables)
	m.alive = true
	m.death_cause = ""
	return m


## 同步当前境界与资质对应的基础属性到 StatBlock。
func sync_base_stats(tables: DataTables) -> void:
	var b: BalanceDef = tables.get_balance()
	var t: TalentDef = tables.get_talent(talent_id)
	var cap_ratio: float = t.aperture_cap_ratio if t != null else 0.5
	var r_idx: int = clampi(rank - 1, 0, b.base_hp_by_rank.size() - 1)
	var s_idx: int = clampi(sub_stage, 0, b.sub_stage_hp_bonus.size() - 1)
	stat_block.set_base("max_hp", float(b.base_hp_by_rank[r_idx] + b.sub_stage_hp_bonus[s_idx]))
	var sr_idx: int = clampi(rank - 1, 0, b.rank_speed_bonus.size() - 1)
	stat_block.set_base("speed", float(b.base_speed + b.rank_speed_bonus[sr_idx]))
	var dr_idx: int = clampi(rank - 1, 0, b.rank_defense_bonus.size() - 1)
	stat_block.set_base("defense", float(b.base_defense + b.rank_defense_bonus[dr_idx]))
	var er_idx: int = clampi(rank - 1, 0, b.base_essence_by_rank.size() - 1)
	var es_idx: int = clampi(sub_stage, 0, b.sub_stage_essence_mult.size() - 1)
	stat_block.set_base("max_essence", floor(float(b.base_essence_by_rank[er_idx]) * b.sub_stage_essence_mult[es_idx] * cap_ratio))


## 按转数权重随机抽取一项开局资质 ID（严格通过 RngService）。
static func roll_talent_id(tables: DataTables, rng: RngService) -> String:
	var talents: Array[TalentDef] = tables.get_all_talents()
	if talents.is_empty():
		return ""
	var weights: Array[float] = []
	for t: TalentDef in talents:
		weights.append(t.weight)
	var idx: int = rng.pick_weighted_index("talent", weights)
	if idx < 0:
		return talents[0].id
	return talents[idx].id


## 计算最大生命值（经 StatBlock 修正值计算）。
func get_max_hp(tables: DataTables) -> int:
	sync_base_stats(tables)
	return int(round(stat_block.get_stat("max_hp")))


## 计算速度（经 StatBlock 修正值计算）。
func get_speed(tables: DataTables) -> int:
	sync_base_stats(tables)
	return int(round(stat_block.get_stat("speed")))


## 计算防御（经 StatBlock 修正值计算）。
func get_defense(tables: DataTables) -> int:
	sync_base_stats(tables)
	return int(round(stat_block.get_stat("defense")))


## 计算当前转数可寄养的存活蛊数量上限。
func get_gu_slot_cap(tables: DataTables) -> int:
	var b: BalanceDef = tables.get_balance()
	var r_idx: int = clampi(rank - 1, 0, b.gu_slot_cap_by_rank.size() - 1)
	return b.gu_slot_cap_by_rank[r_idx]


## 返回当前存活的凡蛊数量（独立沉睡特殊蛊不占普通灵窍容量）。
func get_alive_gu_count() -> int:
	var count: int = 0
	for g: GuInstance in gu_list:
		if g.alive and not g.is_dormant_special:
			count += 1
	return count


## 返回独立特殊槽位中的沉睡奇蛊实例（若无则返回 null）。
func get_dormant_special_gu() -> GuInstance:
	for g: GuInstance in gu_list:
		if g.alive and g.is_dormant_special:
			return g
	return null


## 计算灵窍本元上限（经 StatBlock 修正值计算）。
func get_max_essence(tables: DataTables) -> int:
	sync_base_stats(tables)
	return int(floor(stat_block.get_stat("max_essence")))


## 计算每日自然恢复本元量（接入 StatBlock 的 essence_regen_mult 修正）。
func get_daily_essence_regen(tables: DataTables, is_cultivating: bool = false) -> int:
	var b: BalanceDef = tables.get_balance()
	var t: TalentDef = tables.get_talent(talent_id)
	var regen_mult: float = t.regen_mult if t != null else 1.0
	var ratio: float = b.base_daily_regen_ratio + (b.cultivate_regen_bonus if is_cultivating else 0.0)
	var raw: float = float(get_max_essence(tables)) * ratio * regen_mult * stat_block.get_stat("essence_regen_mult")
	return int(floor(raw))


## 计算催动指定流派蛊时的道纹倍率。
func get_dao_mult(path_id: String, tables: DataTables) -> float:
	return DaoMarkCalculator.get_path_multiplier(path_id, dao_marks, tables)


## 计算施展指定合击时的综合道纹倍率。
func get_combo_dao_mult(combo: ComboDef, tables: DataTables) -> float:
	return DaoMarkCalculator.get_combo_multiplier(combo, dao_marks, tables)


## 施加冲关失败「经脉震荡」按天减益 Buff。
func apply_meridian_shock(days: int, regen_penalty: float, ctx: SimContext = null) -> void:
	if days <= 0:
		return
	var mod: Modifier = Modifier.create(
		"essence_regen_mult",
		Modifier.OP_PERCENT_ADD,
		regen_penalty,
		"buff:meridian_shock",
		Modifier.DURATION_DAYS,
		days,
		Modifier.STACK_REFRESH
	)
	var buff: BuffInstance = BuffInstance.create(
		"meridian_shock",
		Modifier.DURATION_DAYS,
		days,
		["debuff"],
		Modifier.STACK_REFRESH,
		1,
		1,
		0.0,
		[mod]
	)
	buffs.apply_buff(buff, ctx, is_player)


## 返回指定流派的当前道纹值。
func get_dao_mark(path_id: String) -> int:
	return int(dao_marks.get(path_id, 0))


## 返回指定物品的持有数量。
func get_item_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


## 按实例 UID 查找蛊实例，未找到返回 null。
func get_gu_by_uid(gu_uid: String) -> GuInstance:
	for g: GuInstance in gu_list:
		if g.uid == gu_uid:
			return g
	return null


## 统计存活且已炼化的蛊中最多的流派（平局取最先炼化的流派）；无则返空串。
func get_dominant_refined_path(tables: DataTables) -> String:
	var counts: Dictionary = {}
	var earliest: Dictionary = {}
	for g: GuInstance in gu_list:
		if not g.alive or not g.is_refined() or g.is_dormant_special:
			continue
		var def: GuDef = tables.get_gu(g.gu_id)
		if def == null:
			continue
		var pid: String = def.path_id
		counts[pid] = int(counts.get(pid, 0)) + 1
		var prev_order: int = int(earliest.get(pid, 2147483647))
		if g.refined_order >= 0 and g.refined_order < prev_order:
			earliest[pid] = g.refined_order
	var best_path: String = ""
	var best_count: int = -1
	var best_order: int = 2147483647
	var keys: Array[String] = []
	for k: Variant in counts.keys():
		keys.append(str(k))
	keys.sort()
	for pid: String in keys:
		var c: int = int(counts[pid])
		var ord_val: int = int(earliest.get(pid, 2147483647))
		if c > best_count or (c == best_count and ord_val < best_order):
			best_count = c
			best_order = ord_val
			best_path = pid
	return best_path


## 设置本元（自动钳制至 [0, max_essence]）并发出信号。
func set_essence(new_val: int, ctx: SimContext) -> void:
	var tables: DataTables = ctx.tables if ctx != null else null
	set_essence_capped(new_val, tables, ctx)


## 设置本元（上限始终由角色数据决定，是否发出玩家信号单独控制）。
func set_essence_capped(new_val: int, tables: DataTables, emit_ctx: SimContext = null) -> void:
	var max_e: int = 0
	if tables != null:
		max_e = get_max_essence(tables)
	else:
		var cached_e: int = int(floor(stat_block.get_stat("max_essence")))
		max_e = cached_e if cached_e > 0 else maxi(0, new_val)
	essence = clampi(new_val, 0, max_e)
	if emit_ctx != null and is_player:
		emit_ctx.essence_changed.emit(essence, max_e)


## 设置生命值（钳制至 [0, max_hp]），归零时标记死亡。
func set_hp(new_val: int, ctx: SimContext, cause: String = "") -> void:
	var tables: DataTables = ctx.tables if ctx != null else null
	set_hp_capped(new_val, tables, ctx, cause)


## 设置生命值（上限始终由角色数据决定，是否发出玩家信号单独控制）。
func set_hp_capped(new_val: int, tables: DataTables, emit_ctx: SimContext = null, cause: String = "") -> void:
	var max_h: int = 1
	if tables != null:
		max_h = get_max_hp(tables)
	else:
		var cached_h: int = int(round(stat_block.get_stat("max_hp")))
		max_h = cached_h if cached_h > 0 else maxi(1, new_val)
	hp = clampi(new_val, 0, max_h)
	if emit_ctx != null and is_player:
		emit_ctx.hp_changed.emit(hp, max_h)
	if hp <= 0 and alive:
		alive = false
		death_cause = cause if not cause.is_empty() else "hp_depleted"


## 增减灵石并发出信号（最低钳制为 0）。
func add_stones(delta: int, ctx: SimContext) -> void:
	spirit_stones = maxi(0, spirit_stones + delta)
	if ctx != null and is_player:
		ctx.spirit_stones_changed.emit(spirit_stones)


## 增减声望并发出信号。
func add_reputation(delta: int, ctx: SimContext) -> void:
	reputation += delta
	if ctx != null and is_player:
		ctx.reputation_changed.emit(reputation)


## 增减寿元（天）并发出信号；归零由生死检查判定寿尽。
func add_lifespan(delta_days: int, ctx: SimContext) -> void:
	lifespan_days = maxi(0, lifespan_days + delta_days)
	if ctx != null and is_player:
		ctx.lifespan_changed.emit(lifespan_days)


## 增加指定流派道纹并发出信号。
func add_dao_mark(path_id: String, delta: int, ctx: SimContext) -> void:
	if path_id.is_empty():
		return
	var next_val: int = maxi(0, get_dao_mark(path_id) + delta)
	dao_marks[path_id] = next_val
	if ctx != null and is_player:
		ctx.dao_mark_changed.emit(path_id, next_val)


## 增加物品库存数量。
func add_item(item_id: String, count: int) -> void:
	if item_id.is_empty() or count <= 0:
		return
	items[item_id] = get_item_count(item_id) + count


## 消耗指定数量物品；库存不足返回 false 且不扣除。
func consume_item(item_id: String, count: int) -> bool:
	if count <= 0:
		return true
	var cur: int = get_item_count(item_id)
	if cur < count:
		return false
	var left: int = cur - count
	if left == 0:
		items.erase(item_id)
	else:
		items[item_id] = left
	return true


## 消耗灵石应急恢复本元（非战斗时使用）。
func convert_stone_to_essence(stone_count: int, ctx: SimContext) -> bool:
	if not alive or stone_count <= 0 or spirit_stones < stone_count:
		return false
	var gain: int = stone_count * ctx.tables.get_balance().stone_to_essence
	add_stones(-stone_count, ctx)
	set_essence(essence + gain, ctx)
	return true


## 使用具有延寿效果的物品（纯数据驱动读取 ItemDef.effects）。
func use_lifespan_item(item_id: String, ctx: SimContext) -> Dictionary:
	var item_def: ItemDef = ctx.tables.get_item(item_id)
	if item_def == null or not item_def.effects.has("lifespan_gain_days"):
		return {"ok": false, "reason": "物品不可延寿"}
	var max_uses: int = int(item_def.effects.get("max_uses_per_run", 0))
	var used: int = int(item_uses.get(item_id, 0))
	if max_uses > 0 and used >= max_uses:
		return {"ok": false, "reason": "本世使用次数已达上限"}
	if not consume_item(item_id, 1):
		return {"ok": false, "reason": "物品数量不足"}
	item_uses[item_id] = used + 1
	var gain_days: int = int(item_def.effects["lifespan_gain_days"])
	add_lifespan(gain_days, ctx)
	return {"ok": true, "reason": "", "days_gained": gain_days}


## 推进按天计时的 Buff 与修正值到期。
func tick_debuffs_day(ctx: SimContext = null) -> void:
	buffs.tick_days(ctx, is_player)
	var expired_mods: Array[Modifier] = stat_block.tick_duration(Modifier.DURATION_DAYS)
	if not expired_mods.is_empty() and ctx != null and is_player:
		ctx.stats_dirty.emit(id)


## 序列化蛊师运行时全部状态。
func to_dict() -> Dictionary:
	var serialized_gu: Array[Dictionary] = []
	for g: GuInstance in gu_list:
		serialized_gu.append(g.to_dict())
	return {
		"id": id,
		"name": name,
		"is_player": is_player,
		"talent_id": talent_id,
		"rank": rank,
		"sub_stage": sub_stage,
		"cultivation_progress": cultivation_progress,
		"breakthrough_fail_count": breakthrough_fail_count,
		"hp": hp,
		"essence": essence,
		"lifespan_days": lifespan_days,
		"spirit_stones": spirit_stones,
		"reputation": reputation,
		"comprehension": comprehension,
		"location_id": location_id,
		"alive": alive,
		"death_cause": death_cause,
		"stat_block": stat_block.to_dict(),
		"buffs": buffs.to_dict(),
		"dao_marks": dao_marks.duplicate(true),
		"items": items.duplicate(true),
		"item_uses": item_uses.duplicate(true),
		"gu_list": serialized_gu,
	}


## 从 Dictionary 反序列化恢复蛊师实例。
static func from_dict(data: Dictionary) -> GuMaster:
	var m: GuMaster = GuMaster.new()
	m.id = str(data.get("id", "player"))
	m.name = str(data.get("name", ""))
	m.is_player = bool(data.get("is_player", true))
	m.talent_id = str(data.get("talent_id", "talent_c"))
	m.rank = clampi(int(data.get("rank", 1)), 1, 3)
	m.sub_stage = clampi(int(data.get("sub_stage", 0)), 0, 3)
	m.cultivation_progress = float(data.get("cultivation_progress", 0.0))
	m.breakthrough_fail_count = maxi(0, int(data.get("breakthrough_fail_count", 0)))
	m.hp = int(data.get("hp", 80))
	m.essence = int(data.get("essence", 0))
	m.lifespan_days = maxi(0, int(data.get("lifespan_days", 450)))
	m.spirit_stones = maxi(0, int(data.get("spirit_stones", 0)))
	m.reputation = int(data.get("reputation", 0))
	m.comprehension = int(data.get("comprehension", 10))
	m.location_id = str(data.get("location_id", ""))
	m.alive = bool(data.get("alive", true))
	m.death_cause = str(data.get("death_cause", ""))
	if data.has("stat_block") and data["stat_block"] is Dictionary:
		m.stat_block.from_dict(data["stat_block"] as Dictionary)
	m.buffs.owner_id = m.id
	m.buffs.bind_stat_block(m.stat_block)
	if data.has("buffs") and data["buffs"] is Dictionary:
		m.buffs.from_dict(data["buffs"] as Dictionary)
	m.dao_marks = _load_int_dict(data.get("dao_marks", {}))
	m.items = _load_int_dict(data.get("items", {}))
	m.item_uses = _load_int_dict(data.get("item_uses", {}))
	var raw_gu: Variant = data.get("gu_list", [])
	if raw_gu is Array:
		for entry: Variant in (raw_gu as Array):
			if entry is Dictionary:
				m.gu_list.append(GuInstance.from_dict(entry as Dictionary))
	return m


static func _load_int_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k: Variant in (raw as Dictionary).keys():
			out[str(k)] = int((raw as Dictionary)[k])
	return out
