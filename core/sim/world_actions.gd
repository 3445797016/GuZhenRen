class_name WorldActions
extends RefCounted
## 玩家在世界节点上可执行的高层纯逻辑指令（UI 与平衡模拟工具共用）。


## 移动到相邻已发现地点：在途期间仅推进世界事件，抵达日再结算当地事件。
static func travel(world: WorldState, target_loc_id: String) -> Dictionary:
	if not world.player.alive:
		return {"ok": false, "reason": "角色已死亡"}
	if not world.is_location_discovered(target_loc_id):
		return {"ok": false, "reason": "尚未发现该地点"}
	var cur_loc: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	if cur_loc == null:
		return {"ok": false, "reason": "当前地点无效"}
	var days: int = -1
	for edge: LocationDef.EdgeDef in cur_loc.neighbors:
		if edge.location_id == target_loc_id:
			days = edge.days
			break
	if days < 0:
		return {"ok": false, "reason": "目标地点不相邻"}
	if days > 1:
		world.in_transit = true
		DayRunner.advance_days(world.player, days - 1, world.ctx, false)
		world.in_transit = false
	if not world.player.alive:
		return {"ok": true, "days": days, "reason": "在途遇险"}
	world.player.location_id = target_loc_id
	world.ctx.location_changed.emit(target_loc_id)
	DayRunner.tick_day(world.player, world.ctx)
	world.ctx.log_message.emit("抵达 %s（耗时 %d 天）" % [world.ctx.tables.get_location(target_loc_id).name, days], "info")
	return {"ok": true, "days": days, "reason": ""}


## 向杭阿丑取证（古月山寨，花 1 天获得本世口供证物，不影响前世记忆）。
static func ask_hang_testimony(world: WorldState) -> Dictionary:
	if not world.player.alive:
		return {"ok": false, "reason": "角色已死亡"}
	if world.player.location_id != "stone_reed_village":
		return {"ok": false, "reason": "需在古月山寨与杭阿丑当面核实"}
	var hang: NpcState = world.get_npc("npc_hang_achou")
	if hang == null or not hang.master.alive:
		return {"ok": false, "reason": "杭阿丑已不在寨中"}
	if world.has_evidence("ev_hang_testimony"):
		return {"ok": false, "reason": "已取得杭阿丑本世口供"}
	if int(hang.get_relation("player")["trust"]) < 25:
		return {"ok": false, "reason": "杭阿丑信任不足（需 25）"}
	DayRunner.tick_day(world.player, world.ctx)
	world.add_evidence("ev_hang_testimony", "杭阿丑口供", "古月山寨夜谈", "证实药庐深夜换签与空罐回窑编号异常。")
	world.add_causal_entry(world.ctx.calendar.total_days, "D%d 从杭阿丑处取得本世口供。" % world.ctx.calendar.total_days, "evidence")
	return {"ok": true, "reason": ""}


## 在冷溪滩复验窑号（花 1 天取得第二张独立证签与已验货路标记）。
static func verify_kiln_slip(world: WorldState) -> Dictionary:
	if not world.player.alive:
		return {"ok": false, "reason": "角色已死亡"}
	if world.player.location_id != "rime_creek":
		return {"ok": false, "reason": "需前往冷溪滩查验薄釉泥窑"}
	if world.has_evidence("ev_second_slip"):
		return {"ok": false, "reason": "已完成冷溪窑签复验"}
	DayRunner.tick_day(world.player, world.ctx)
	world.player.add_item("item_return_slip", 1)
	world.add_evidence("ev_second_slip", "冷溪复验回窑签", "冷溪滩窑工复验", "编号与药庐残票吻合，确认空罐回流赤炭坑。")
	world.add_evidence("ev_valid_return_slip", "有效回窑木签", "冷溪滩复验签发", "可在 D170–175 期间改派回罐货路。")
	world.set_flag("verified_route_kiln_return", true)
	world.add_causal_entry(world.ctx.calendar.total_days, "D%d 赴冷溪滩复验窑号，确认空罐回运线路。" % world.ctx.calendar.total_days, "route")
	return {"ok": true, "reason": ""}


## 签署护送契（押 20 灵石请纪长风护人或护车）。
static func buy_escort_contract(world: WorldState, scope_target: String = "人") -> Dictionary:
	if not world.player.alive:
		return {"ok": false, "reason": "角色已死亡"}
	if world.player.spirit_stones < 20:
		return {"ok": false, "reason": "灵石不足（需 20）"}
	world.player.add_stones(-20, world.ctx)
	world.player.add_item("item_escort_contract", 1)
	world.add_promise("npc_ji_changfeng", scope_target, world.ctx.calendar.total_days + 45, 20, "纪长风承接护送「%s」（押 20 石）" % scope_target)
	return {"ok": true, "reason": ""}


## 在双结局同时满足时由玩家主动选择结局。
static func choose_ending(world: WorldState, ending_id: String) -> Dictionary:
	if not EventService.is_ending_eligible(world, ending_id):
		return {"ok": false, "reason": "尚未满足该结局全部条件"}
	world.ending_id = ending_id
	world.victory_reached = true
	world.ctx.victory_reached.emit(ending_id)
	return {"ok": true, "ending_id": ending_id}


## 在当前地点执行采集（1 天），按权重抽取材料或野生蛊。
static func gather(world: WorldState) -> Dictionary:
	if not world.player.alive:
		return {"ok": false, "reason": "角色已死亡"}
	var loc: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	if loc == null or loc.gather_drops.is_empty():
		return {"ok": false, "reason": "此处无可采集之物"}
	var weights: Array[float] = []
	for d: LocationDef.DropDef in loc.gather_drops:
		weights.append(d.weight)
	var idx: int = world.ctx.rng.pick_weighted_index("loot", weights)
	var drop: LocationDef.DropDef = loc.gather_drops[maxi(0, idx)]
	var count: int = world.ctx.rng.randi_range("loot", drop.min_count, drop.max_count)
	var gained_name: String = drop.ref_id
	if drop.kind == "item":
		world.player.add_item(drop.ref_id, count)
		var idef: ItemDef = world.ctx.tables.get_item(drop.ref_id)
		if idef != null:
			gained_name = idef.name
	else:
		var g: GuInstance = GuLifecycleService.acquire_gu(world.player, drop.ref_id, world.ctx, false)
		var gdef: GuDef = world.ctx.tables.get_gu(drop.ref_id)
		if gdef != null:
			gained_name = gdef.name
		if g == null:
			world.player.add_stones(6, world.ctx)
			gained_name = "灵石(空窍已满折算)"
			count = 6
	DayRunner.tick_day(world.player, world.ctx)
	world.ctx.log_message.emit("采集获得：%s ×%d" % [gained_name, count], "info")
	return {"ok": true, "kind": drop.kind, "ref_id": drop.ref_id, "count": count}


## 计算商店买入价（含地点倍率与声望折扣）。
static func calc_buy_price(world: WorldState, base_price: int, loc: LocationDef) -> int:
	var b: BalanceDef = world.ctx.tables.get_balance()
	var steps: int = maxi(0, world.player.reputation / b.reputation_discount_step)
	var discount: float = minf(b.reputation_discount_cap, float(steps) * b.reputation_discount_per_step)
	return maxi(1, int(ceil(float(base_price) * loc.price_mult * (1.0 - discount))))


## 在当前坊市购买物品或蛊。
static func buy_from_market(world: WorldState, kind: String, ref_id: String) -> Dictionary:
	var loc: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	if loc == null or not loc.has_market:
		return {"ok": false, "reason": "当前地点没有坊市"}
	var entry: LocationDef.ShopEntryDef = null
	for se: LocationDef.ShopEntryDef in loc.shop_items:
		if se.kind == kind and se.ref_id == ref_id:
			entry = se
			break
	if entry == null:
		return {"ok": false, "reason": "商品不在此处售卖"}
	var stock_map: Dictionary = world.shop_stock.get(loc.id, {}) as Dictionary
	var cur_stock: int = int(stock_map.get(ref_id, 0))
	if entry.stock > 0 and cur_stock <= 0:
		return {"ok": false, "reason": "库存已售罄"}

	var base_price: int = 0
	var disp_name: String = ref_id
	if kind == "item":
		var idef: ItemDef = world.ctx.tables.get_item(ref_id)
		if idef == null:
			return {"ok": false, "reason": "物品无效"}
		base_price = idef.base_price
		disp_name = idef.name
	else:
		var gdef: GuDef = world.ctx.tables.get_gu(ref_id)
		if gdef == null:
			return {"ok": false, "reason": "蛊无效"}
		base_price = gdef.base_price
		disp_name = gdef.name
		if world.player.get_alive_gu_count() >= world.player.get_gu_slot_cap(world.ctx.tables):
			return {"ok": false, "reason": "空窍容量已满"}

	var price: int = calc_buy_price(world, base_price, loc)
	if world.player.spirit_stones < price:
		return {"ok": false, "reason": "灵石不足（需 %d）" % price}
	world.player.add_stones(-price, world.ctx)
	if entry.stock > 0:
		stock_map[ref_id] = cur_stock - 1
		world.shop_stock[loc.id] = stock_map
	if kind == "item":
		world.player.add_item(ref_id, 1)
	else:
		GuLifecycleService.acquire_gu(world.player, ref_id, world.ctx, false)
	world.update_records()
	world.ctx.log_message.emit("购买 %s（花费 %d 灵石）" % [disp_name, price], "info")
	return {"ok": true, "price": price}


## 在当前坊市出售物品换取灵石。
static func sell_item(world: WorldState, item_id: String, count: int = 1) -> Dictionary:
	var loc: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	if loc == null or not loc.has_market:
		return {"ok": false, "reason": "当前地点没有坊市"}
	var idef: ItemDef = world.ctx.tables.get_item(item_id)
	if idef == null or count <= 0:
		return {"ok": false, "reason": "物品或数量无效"}
	if not world.player.consume_item(item_id, count):
		return {"ok": false, "reason": "持有数量不足"}
	var unit: int = maxi(1, int(floor(float(idef.base_price) * world.ctx.tables.get_balance().sell_ratio)))
	var total: int = unit * count
	world.player.add_stones(total, world.ctx)
	world.update_records()
	world.ctx.log_message.emit("出售 %s ×%d（获得 %d 灵石）" % [idef.name, count, total], "info")
	return {"ok": true, "gained": total}


## 花费灵石打探情报：随机揭露一名尚未完全知晓底细的 NPC 秘密或秘地。
static func gather_intel(world: WorldState) -> Dictionary:
	var loc: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	if loc == null or not loc.actions.has("intel"):
		return {"ok": false, "reason": "此处不便打探消息"}
	var cost: int = loc.intel_cost
	if world.player.spirit_stones < cost:
		return {"ok": false, "reason": "灵石不足（需 %d）" % cost}
	var candidates: Array[String] = []
	for nid: String in world.get_sorted_npc_ids():
		if not world.knows_npc_secret(nid):
			candidates.append(nid)
	world.player.add_stones(-cost, world.ctx)
	DayRunner.tick_day(world.player, world.ctx)
	if candidates.is_empty():
		world.ctx.log_message.emit("市井消息多已知晓，暂未听闻新秘辛。", "info")
		return {"ok": true, "revealed_npc_id": ""}
	var pick_idx: int = world.ctx.rng.randi_range("event", 0, candidates.size() - 1)
	var npc_id: String = candidates[pick_idx]
	world.reveal_npc_secret(npc_id)
	var ndef: NpcDef = world.ctx.tables.get_npc(npc_id)
	world.ctx.log_message.emit("探得 %s 的隐秘底细！" % (ndef.name if ndef != null else npc_id), "info")
	return {"ok": true, "revealed_npc_id": npc_id}


## 执行连续多日闭关修炼。
static func cultivate_days(world: WorldState, days: int, use_stones: bool = false) -> int:
	var done: int = 0
	for _i: int in range(maxi(1, days)):
		if not world.player.alive or not world.pending_events.is_empty():
			break
		CultivationService.cultivate_day(world.player, use_stones, world.ctx)
		DayRunner.tick_day(world.player, world.ctx)
		done += 1
	world.update_records()
	return done


## 休整 1 天（恢复少量生命与本元）。
static func rest_day(world: WorldState) -> void:
	if not world.player.alive:
		return
	var max_hp: int = world.player.get_max_hp(world.ctx.tables)
	world.player.set_hp(world.player.hp + maxi(4, int(floor(float(max_hp) * 0.12))), world.ctx)
	DayRunner.tick_day(world.player, world.ctx)
	world.update_records()


## 探索高危地点（1 天）：小概率触发意外或额外收获。
static func explore_day(world: WorldState) -> Dictionary:
	if not world.player.alive:
		return {"ok": false, "reason": "角色已死亡"}
	var loc: LocationDef = world.ctx.tables.get_location(world.player.location_id)
	if loc == null:
		return {"ok": false, "reason": "地点无效"}
	var roll: float = world.ctx.rng.randf("event")
	var stones: int = 0
	if roll < 0.35:
		stones = world.ctx.rng.randi_range("loot", 8, 14 + loc.danger_level * 6)
		world.player.add_stones(stones, world.ctx)
		world.ctx.log_message.emit("探索收获散落灵石 %d 块" % stones, "info")
	elif roll < 0.65:
		var gather_res: Dictionary = gather(world)
		return gather_res
	elif roll < 0.85:
		var dmg: int = 4 + loc.danger_level * 4
		world.player.set_hp(world.player.hp - dmg, world.ctx, "explore_hazard")
		world.ctx.log_message.emit("误触险境，损耗 %d 生命" % dmg, "warn")
	else:
		# 偶遇同地低友好 NPC 挑衅，或获得线索
		var revealed: bool = false
		if loc.id == world.ctx.tables.get_balance().victory_tomb_location_id:
			if world.discover_location(loc.id):
				revealed = true
		if not revealed:
			world.player.add_stones(10, world.ctx)
			world.ctx.log_message.emit("发现旧修遗囊，得 10 灵石", "info")
	DayRunner.tick_day(world.player, world.ctx)
	world.update_records()
	return {"ok": true, "stones": stones}
