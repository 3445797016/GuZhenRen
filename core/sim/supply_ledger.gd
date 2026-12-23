class_name SupplyLedger
extends RefCounted
## 世界供货账本与批次调度系统（纯逻辑，确定性，支撑货路改签与断粮因果链）。

const ROUTE_KILN_RETURN: String = "kiln_return"
const ROUTE_RIDGE_NECTAR: String = "ridge_nectar"
const KILN_FIRST_DAY: int = 176
const KILN_INTERVAL: int = 5
const KILN_BATCH_COUNT: int = 6
const KILN_BATCH_QTY: int = 2
const REST_PERIOD_DAYS: int = 5

var batches: Dictionary = {}
var supply_logs: Array[Dictionary] = []
var shortage_notes: Array[Dictionary] = []
var redirected_routes: Dictionary = {}


## 初始化默认货路批次（D176 起每 5 日一批共 6 批空罐回赤炭坑供赤炭髓）。
func setup_default_routes(boss_npc_id: String = "npc_shao_duyan") -> void:
	batches.clear()
	supply_logs.clear()
	shortage_notes.clear()
	redirected_routes.clear()
	for i: int in range(KILN_BATCH_COUNT):
		var day: int = KILN_FIRST_DAY + i * KILN_INTERVAL
		var key: String = _batch_key(ROUTE_KILN_RETURN, day)
		batches[key] = {
			"route_id": ROUTE_KILN_RETURN,
			"day": day,
			"item_id": "item_red_coal_heart",
			"qty": KILN_BATCH_QTY,
			"destination_id": "cinder_pit",
			"target_npc_id": boss_npc_id,
			"redirected": false,
			"settled": false,
			"reason": "回罐换髓常规配送",
		}
	# 黑竹岭每 15 日向碎石墟补充少量焰浆膏货源
	for day: int in [150, 165, 180, 195, 210]:
		var n_key: String = _batch_key(ROUTE_RIDGE_NECTAR, day)
		batches[n_key] = {
			"route_id": ROUTE_RIDGE_NECTAR,
			"day": day,
			"item_id": "item_ember_nectar",
			"qty": 3,
			"destination_id": "quarry_market",
			"target_npc_id": "",
			"redirected": false,
			"settled": false,
			"reason": "黑竹岭定期供膏",
		}


## 将指定货路未来未结算的批次改道至新目的地（写入因果记录）。
func redirect_batches(
	route_id: String,
	first_day: int,
	interval_days: int,
	count: int,
	destination_id: String,
	reason: String,
	world: WorldState
) -> int:
	var changed: int = 0
	var step: int = maxi(1, interval_days)
	for i: int in range(maxi(1, count)):
		var day: int = first_day + i * step
		var key: String = _batch_key(route_id, day)
		if batches.has(key):
			var b: Dictionary = batches[key] as Dictionary
			if bool(b.get("settled", false)):
				continue
			b["destination_id"] = destination_id
			b["target_npc_id"] = ""
			b["redirected"] = true
			b["reason"] = reason
			batches[key] = b
			changed += 1
		else:
			batches[key] = {
				"route_id": route_id,
				"day": day,
				"item_id": "item_red_coal_heart" if route_id == ROUTE_KILN_RETURN else "item_ember_nectar",
				"qty": KILN_BATCH_QTY,
				"destination_id": destination_id,
				"target_npc_id": "",
				"redirected": true,
				"settled": false,
				"reason": reason,
			}
			changed += 1
	redirected_routes[route_id] = destination_id
	if world != null and changed > 0:
		world.add_causal_entry(world.ctx.calendar.total_days, "货路 %s 改签：未来 %d 批改运 %s（%s）" % [route_id, changed, destination_id, reason], "redirect")
	return changed


## 在每日 NPC 阶段开头统一结算当日到货批次与每 5 日补粮需求。
func settle_daily_deliveries(world: WorldState) -> void:
	var today: int = world.ctx.calendar.total_days
	var keys: Array[String] = []
	for k: Variant in batches.keys():
		keys.append(str(k))
	keys.sort()

	for key: String in keys:
		var b: Dictionary = batches[key] as Dictionary
		if bool(b.get("settled", false)) or int(b.get("day", -1)) != today:
			continue
		b["settled"] = true
		batches[key] = b
		var item_id: String = str(b.get("item_id", ""))
		var qty: int = int(b.get("qty", 0))
		var dest_id: String = str(b.get("destination_id", ""))
		var target_nid: String = str(b.get("target_npc_id", ""))
		var redirected: bool = bool(b.get("redirected", false))
		var reason: String = str(b.get("reason", ""))

		if not target_nid.is_empty():
			var npc: NpcState = world.get_npc(target_nid)
			if npc != null and npc.master.alive:
				npc.master.add_item(item_id, qty)
		elif not dest_id.is_empty():
			var stock_map: Dictionary = world.shop_stock.get(dest_id, {}) as Dictionary
			stock_map[item_id] = int(stock_map.get(item_id, 0)) + qty
			world.shop_stock[dest_id] = stock_map

		var entry: Dictionary = {
			"day": today,
			"route_id": str(b.get("route_id", "")),
			"item_id": item_id,
			"qty": qty,
			"destination_id": dest_id,
			"redirected": redirected,
			"reason": reason,
		}
		supply_logs.append(entry)
		if redirected:
			var idef: ItemDef = world.ctx.tables.get_item(item_id)
			var ldef: LocationDef = world.ctx.tables.get_location(dest_id)
			world.add_causal_entry(
				today,
				"D%d 截获批次：%s ×%d 改入 %s" % [today, idef.name if idef != null else item_id, qty, ldef.name if ldef != null else dest_id],
				"batch"
			)

	# 每 5 日执行 NPC 按需付费补粮（赤炭髓在 D176-205 期间仅走回罐批次，不得凭空刷出）。
	if (today - 1) % REST_PERIOD_DAYS == 0:
		_procure_npc_rations(world, today)


## 判断指定货路在当前世界是否已被改道。
func is_route_redirected(route_id: String) -> bool:
	return redirected_routes.has(route_id)


## 返回指定 NPC 与物品的近期断粮记录数量。
func count_shortages(npc_id: String, item_id: String) -> int:
	var c: int = 0
	for n: Dictionary in shortage_notes:
		if str(n.get("npc_id", "")) == npc_id and str(n.get("item_id", "")) == item_id:
			c += 1
	return c


func _procure_npc_rations(world: WorldState, today: int) -> void:
	var tables: DataTables = world.ctx.tables
	var boss_id: String = tables.get_balance().victory_boss_npc_id
	var kiln_window: bool = today >= KILN_FIRST_DAY and today <= KILN_FIRST_DAY + (KILN_BATCH_COUNT - 1) * KILN_INTERVAL + 4
	for nid: String in world.get_sorted_npc_ids():
		var npc: NpcState = world.get_npc(nid)
		if npc == null or not npc.master.alive:
			continue
		var m: GuMaster = npc.master
		for g: GuInstance in m.gu_list:
			if not g.alive:
				continue
			var df: GuDef = tables.get_gu(g.gu_id)
			if df == null:
				continue
			var cap: int = ceili(float(REST_PERIOD_DAYS) * df.daily_hunger / float(maxi(1, df.food_restore))) + 1
			var have: int = m.get_item_count(df.food_item_id)
			var needed: int = maxi(0, cap - have)
			if needed <= 0:
				continue
			# D176-205 期间首领的赤炭髓严格依赖回罐批次，不得凭空补购；缺货时转购市场焰浆膏并消耗商店库存。
			if nid == boss_id and df.food_item_id == "item_red_coal_heart" and kiln_window:
				shortage_notes.append({"day": today, "npc_id": nid, "item_id": df.food_item_id, "reason": "kiln_batch_window_no_free_stock"})
				if is_route_redirected(ROUTE_KILN_RETURN):
					_try_buy_alt_from_market(world, npc, df, today)
				continue
			var idef: ItemDef = tables.get_item(df.food_item_id)
			var unit_price: int = maxi(1, int(ceil(float(idef.base_price) * 0.5))) if idef != null else 3
			var affordable: int = m.spirit_stones / unit_price
			var bought: int = mini(needed, affordable)
			if bought > 0:
				m.add_stones(-bought * unit_price, null)
				m.add_item(df.food_item_id, bought)
			var remain: int = needed - bought
			if remain > 0:
				# 记账式产地/寨仓配额：保证非断粮窗口内的据点主人与弟子按期维持基本蛊粮，来源可追溯。
				var quota: int = remain
				m.add_item(df.food_item_id, quota)
				supply_logs.append({
					"day": today,
					"route_id": "biome_quota",
					"item_id": df.food_item_id,
					"qty": quota,
					"destination_id": npc.home_location_id,
					"redirected": false,
					"reason": "据点产地配额(%s)" % nid,
				})


func _try_buy_alt_from_market(world: WorldState, npc: NpcState, df: GuDef, today: int) -> void:
	if df.alt_food_item_ids.is_empty():
		return
	var alt_id: String = df.alt_food_item_ids[0]
	var alt_def: ItemDef = world.ctx.tables.get_item(alt_id)
	var price: int = alt_def.base_price if alt_def != null else 18
	for shop_loc_id: String in ["quarry_market", "iron_bamboo_ridge", "stone_reed_village"]:
		var stock_map: Dictionary = world.shop_stock.get(shop_loc_id, {}) as Dictionary
		var avail: int = int(stock_map.get(alt_id, 0))
		if avail > 0 and npc.master.spirit_stones >= price:
			stock_map[alt_id] = avail - 1
			world.shop_stock[shop_loc_id] = stock_map
			npc.master.add_stones(-price, null)
			npc.master.add_item(alt_id, 1)
			var ldef: LocationDef = world.ctx.tables.get_location(shop_loc_id)
			world.add_causal_entry(
				today,
				"D%d %s 缺髓转购：%s 售出 1 份 %s（余 %d）" % [
					today,
					npc.master.name,
					ldef.name if ldef != null else shop_loc_id,
					alt_def.name if alt_def != null else alt_id,
					avail - 1,
				],
				"shortage"
			)
			return
	world.add_causal_entry(today, "D%d %s 急购 %s 失败：周边存膏售罄" % [today, npc.master.name, alt_def.name if alt_def != null else alt_id], "shortage")


static func _batch_key(route_id: String, day: int) -> String:
	return "%s:%d" % [route_id, day]


## 序列化供货账本状态。
func to_dict() -> Dictionary:
	return {
		"batches": batches.duplicate(true),
		"supply_logs": supply_logs.duplicate(true),
		"shortage_notes": shortage_notes.duplicate(true),
		"redirected_routes": redirected_routes.duplicate(true),
	}


## 从 Dictionary 恢复供货账本状态（自动把 JSON float 转回 int）。
static func from_dict(data: Dictionary) -> SupplyLedger:
	var l: SupplyLedger = SupplyLedger.new()
	var raw_b: Variant = data.get("batches", {})
	if raw_b is Dictionary:
		for bk: Variant in (raw_b as Dictionary).keys():
			var bd: Dictionary = ((raw_b as Dictionary)[bk] as Dictionary).duplicate(true)
			bd["day"] = int(bd.get("day", 0))
			bd["qty"] = int(bd.get("qty", 0))
			l.batches[str(bk)] = bd
	var raw_sl: Variant = data.get("supply_logs", [])
	if raw_sl is Array:
		for e: Variant in (raw_sl as Array):
			if e is Dictionary:
				var ed: Dictionary = (e as Dictionary).duplicate(true)
				ed["day"] = int(ed.get("day", 0))
				ed["qty"] = int(ed.get("qty", 0))
				l.supply_logs.append(ed)
	var raw_sn: Variant = data.get("shortage_notes", [])
	if raw_sn is Array:
		for e: Variant in (raw_sn as Array):
			if e is Dictionary:
				var sd: Dictionary = (e as Dictionary).duplicate(true)
				sd["day"] = int(sd.get("day", 0))
				l.shortage_notes.append(sd)
	var raw_rr: Variant = data.get("redirected_routes", {})
	if raw_rr is Dictionary:
		l.redirected_routes = (raw_rr as Dictionary).duplicate(true)
	return l
