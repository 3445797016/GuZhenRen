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

## 阶段 3 临时承接冲关失败「经脉震荡」减益；阶段 4 将接入统一 Buff/Modifier。
var break_debuff_days: int = 0
var break_debuff_penalty: float = 0.0

var dao_marks: Dictionary = {}
var items: Dictionary = {}
var item_uses: Dictionary = {}
var gu_list: Array[GuInstance] = []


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
	m.hp = m.get_max_hp(tables)
	m.essence = m.get_max_essence(tables)
	m.alive = true
	m.death_cause = ""
	return m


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


## 计算最大生命值。
func get_max_hp(tables: DataTables) -> int:
	var b: BalanceDef = tables.get_balance()
	var r_idx: int = clampi(rank - 1, 0, b.base_hp_by_rank.size() - 1)
	var s_idx: int = clampi(sub_stage, 0, b.sub_stage_hp_bonus.size() - 1)
	return b.base_hp_by_rank[r_idx] + b.sub_stage_hp_bonus[s_idx]


## 计算基础速度。
func get_speed(tables: DataTables) -> int:
	var b: BalanceDef = tables.get_balance()
	var r_idx: int = clampi(rank - 1, 0, b.rank_speed_bonus.size() - 1)
	return b.base_speed + b.rank_speed_bonus[r_idx]


## 计算基础防御。
func get_defense(tables: DataTables) -> int:
	var b: BalanceDef = tables.get_balance()
	var r_idx: int = clampi(rank - 1, 0, b.rank_defense_bonus.size() - 1)
	return b.base_defense + b.rank_defense_bonus[r_idx]


## 计算当前转数可寄养的存活蛊数量上限。
func get_gu_slot_cap(tables: DataTables) -> int:
	var b: BalanceDef = tables.get_balance()
	var r_idx: int = clampi(rank - 1, 0, b.gu_slot_cap_by_rank.size() - 1)
	return b.gu_slot_cap_by_rank[r_idx]


## 返回当前存活蛊数量。
func get_alive_gu_count() -> int:
	var count: int = 0
	for g: GuInstance in gu_list:
		if g.alive:
			count += 1
	return count


## 计算灵窍本元上限。
func get_max_essence(tables: DataTables) -> int:
	var b: BalanceDef = tables.get_balance()
	var t: TalentDef = tables.get_talent(talent_id)
	var cap_ratio: float = t.aperture_cap_ratio if t != null else 0.5
	var r_idx: int = clampi(rank - 1, 0, b.base_essence_by_rank.size() - 1)
	var s_idx: int = clampi(sub_stage, 0, b.sub_stage_essence_mult.size() - 1)
	return int(floor(float(b.base_essence_by_rank[r_idx]) * b.sub_stage_essence_mult[s_idx] * cap_ratio))


## 计算每日自然恢复本元量。
func get_daily_essence_regen(tables: DataTables, is_cultivating: bool = false) -> int:
	var b: BalanceDef = tables.get_balance()
	var t: TalentDef = tables.get_talent(talent_id)
	var regen_mult: float = t.regen_mult if t != null else 1.0
	var ratio: float = b.base_daily_regen_ratio + (b.cultivate_regen_bonus if is_cultivating else 0.0)
	var raw: float = float(get_max_essence(tables)) * ratio * regen_mult
	if break_debuff_days > 0:
		raw *= maxf(0.0, 1.0 + break_debuff_penalty)
	return int(floor(raw))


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
		if not g.alive or not g.is_refined():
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
	var max_e: int = get_max_essence(ctx.tables) if (ctx != null and ctx.tables != null) else maxi(0, new_val)
	essence = clampi(new_val, 0, max_e)
	if ctx != null and is_player:
		ctx.essence_changed.emit(essence, max_e)


## 设置生命值（钳制至 [0, max_hp]），归零时标记死亡。
func set_hp(new_val: int, ctx: SimContext, cause: String = "") -> void:
	var max_h: int = get_max_hp(ctx.tables) if (ctx != null and ctx.tables != null) else maxi(1, new_val)
	hp = clampi(new_val, 0, max_h)
	if ctx != null and is_player:
		ctx.hp_changed.emit(hp, max_h)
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


## 推进本元自然恢复与临时冲关减益倒计时。
func tick_debuffs_day() -> void:
	if break_debuff_days > 0:
		break_debuff_days -= 1
		if break_debuff_days == 0:
			break_debuff_penalty = 0.0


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
		"break_debuff_days": break_debuff_days,
		"break_debuff_penalty": break_debuff_penalty,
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
	m.break_debuff_days = maxi(0, int(data.get("break_debuff_days", 0)))
	m.break_debuff_penalty = float(data.get("break_debuff_penalty", 0.0))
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
