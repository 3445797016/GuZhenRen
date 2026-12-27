class_name VillageExpedition
extends RefCounted
## 南疆远行与春秋蝉轮回服务（纯逻辑）：融合 9 处南疆地点、最短天数寻路、探索采集与跨世轮回。

const HOME_ID: String = "stone_reed_village"
const SECRET_TOMB_ID: String = "fog_tomb"

## 各地点对应的 3D 兽潮章节映射（在南疆外地遭遇兽潮时可就地切入对应章节）。
const LOCATION_CHAPTER_MAP: Dictionary = {
	"stone_reed_village": "ch_qingmao",
	"ash_kiln_slope": "ch_qingmao",
	"rime_creek": "ch_qingmao",
	"moss_grotto": "ch_qingmao",
	"quarry_market": "ch_baigu",
	"iron_bamboo_ridge": "ch_baigu",
	"sunken_well": "ch_baigu",
	"cinder_pit": "ch_sanwang",
	"fog_tomb": "ch_sanwang",
}

var tables: DataTables = null
var current_location_id: String = HOME_ID
var discovered_locations: Array[String] = []
var completed_expeditions: int = 0
var expedition_log: Array[String] = []
var rng: RngService = RngService.new()


func _init(injected_tables: DataTables = null, seed_val: int = 20261223) -> void:
	rng.reseed(seed_val)
	if injected_tables != null:
		tables = injected_tables
	else:
		tables = DataLoader.new().load_from_dir("res://data").tables
	_init_default_discovered()


func _init_default_discovered() -> void:
	discovered_locations.clear()
	if tables == null:
		discovered_locations.append(HOME_ID)
		return
	for lid: String in tables.locations:
		var loc: LocationDef = tables.get_location(lid)
		if loc != null and not loc.is_secret and not discovered_locations.has(lid):
			discovered_locations.append(lid)
	if not discovered_locations.has(HOME_ID):
		discovered_locations.append(HOME_ID)


## 同步局外 MetaProgress 中已发现的秘地（如前世记忆开启的无名雾冢）。
func sync_meta_discoveries(meta: MetaProgress) -> void:
	if meta == null or tables == null:
		return
	for raw_lid: Variant in meta.discovered_locations.keys():
		var lid: String = str(raw_lid)
		if bool(meta.discovered_locations.get(raw_lid, false)) and tables.get_location(lid) != null:
			if not discovered_locations.has(lid):
				discovered_locations.append(lid)


## 返回全部已配置南疆地点 ID 列表（按安全区优先、危险度升序）。
func get_location_ids() -> Array[String]:
	var out: Array[String] = []
	if tables == null:
		return out
	for lid: String in tables.locations:
		out.append(lid)
	out.sort_custom(func(a: String, b: String) -> bool:
		if a == HOME_ID:
			return true
		if b == HOME_ID:
			return false
		var la: LocationDef = tables.get_location(a)
		var lb: LocationDef = tables.get_location(b)
		if la.danger_level != lb.danger_level:
			return la.danger_level < lb.danger_level
		return a < b
	)
	return out


## 判断某地点是否已探明。
func is_discovered(location_id: String) -> bool:
	return discovered_locations.has(location_id)


## 规划从当前位置到目标地点的最短天数路线（仅走已探明节点，与 TravelRoute 算法一致）。
func plan_route(target_id: String) -> Dictionary:
	var result: Dictionary = {"ok": false, "stops": [] as Array[String], "total_days": 0, "next_days": 0}
	if tables == null or target_id.is_empty() or not is_discovered(target_id):
		return result
	if tables.get_location(current_location_id) == null or tables.get_location(target_id) == null:
		return result
	var pending: Array[String] = [current_location_id]
	var days: Dictionary = {current_location_id: 0}
	var previous: Dictionary = {}
	while not pending.is_empty():
		var cur: String = pending[0]
		for cand: String in pending:
			if int(days[cand]) < int(days[cur]):
				cur = cand
		pending.erase(cur)
		if cur == target_id:
			var stops: Array[String] = []
			var cursor: String = cur
			stops.push_front(cursor)
			while cursor != current_location_id:
				cursor = str(previous[cursor])
				stops.push_front(cursor)
			result["ok"] = true
			result["stops"] = stops
			result["total_days"] = int(days[cur])
			result["next_days"] = int(days[stops[1]]) if stops.size() > 1 else 0
			return result
		var cur_def: LocationDef = tables.get_location(cur)
		for edge: LocationDef.EdgeDef in cur_def.neighbors:
			var dest: String = edge.location_id
			if not is_discovered(dest) or tables.get_location(dest) == null:
				continue
			var cost: int = int(days[cur]) + edge.days
			if days.has(dest) and int(days[dest]) <= cost:
				continue
			if not days.has(dest):
				pending.append(dest)
			days[dest] = cost
			previous[dest] = cur
	return result


## 沿最短路线赶往指定南疆地点：按途经天数同步推进山寨日历与蛊虫口粮消耗。
func travel_to(target_id: String, walk: VillageWalk) -> Dictionary:
	if walk == null:
		return {"ok": false, "message": "缺少存档状态"}
	if target_id == current_location_id:
		var here_def: LocationDef = tables.get_location(current_location_id)
		return {"ok": true, "days": 0, "lost": 0, "message": "当前已身处 %s" % (here_def.name if here_def != null else target_id)}
	var route: Dictionary = plan_route(target_id)
	if not bool(route["ok"]):
		return {"ok": false, "days": 0, "lost": 0, "message": "暂无通往该处的可行路线"}
	var total_days: int = int(route["total_days"])
	var lost_total: int = 0
	for _i: int in total_days:
		lost_total += _advance_one_day(walk)
	current_location_id = target_id
	var dest_def: LocationDef = tables.get_location(target_id)
	var dest_name: String = dest_def.name if dest_def != null else target_id
	var msg: String = "跋涉 %d 日，抵达 %s" % [total_days, dest_name]
	if lost_total > 0:
		msg += "（途中 %d 只蛊虫断粮饿死）" % lost_total
	_append_log(msg)
	save_to_walk(walk)
	return {"ok": true, "days": total_days, "lost": lost_total, "stops": route["stops"], "message": msg}


## 在当前南疆地点耗时一日探索/采集：共享元石与口粮补给，有几率探得秘地无名雾冢或遭遇兽潮。
func explore_here(walk: VillageWalk, meta: MetaProgress = null) -> Dictionary:
	if walk == null or tables == null:
		return {"ok": false, "message": "无法探索"}
	var loc: LocationDef = tables.get_location(current_location_id)
	if loc == null:
		return {"ok": false, "message": "未知地点"}
	if current_location_id == HOME_ID:
		return {"ok": false, "message": "身处古月山寨内，请先赶往山外地点探索采集"}
	var lost_cnt: int = _advance_one_day(walk)
	completed_expeditions += 1
	var roll: float = rng.randf("expedition")
	var base_stones: int = 4 + loc.danger_level * 4 + rng.randi_range("expedition", 0, 5)
	walk.stones += base_stones
	var bonus_parts: Array[String] = ["元石 +%d" % base_stones]

	# 为空窍中最饥饿的一组蛊补充口粮（野外采粮融合到 GuPractice 养蛊）。
	var fed_name: String = _refill_hungriest_gu(walk.practice, 2 + loc.danger_level)
	if not fed_name.is_empty():
		bonus_parts.append("采集食料补给「%s」" % fed_name)

	# 碎石墟 / 冷溪滩 / 黑竹岭探索可探明秘地无名雾冢。
	var found_secret: bool = false
	if current_location_id in ["quarry_market", "rime_creek", "iron_bamboo_ridge"] and not is_discovered(SECRET_TOMB_ID):
		if roll >= 0.45 or completed_expeditions >= 2:
			discovered_locations.append(SECRET_TOMB_ID)
			found_secret = true
			if meta != null:
				meta.discovered_locations[SECRET_TOMB_ID] = true
			bonus_parts.append("探明秘地「无名雾冢」")

	var trigger_chapter: String = ""
	if loc.danger_level >= 2 and roll < 0.35:
		trigger_chapter = str(LOCATION_CHAPTER_MAP.get(current_location_id, "ch_qingmao"))
		bonus_parts.append("林间兽群异动（可迎战兽潮）")

	var msg: String = "在 %s 探索一日：%s" % [loc.name, "，".join(bonus_parts)]
	if lost_cnt > 0:
		msg += "（另有 %d 只蛊断粮饿死）" % lost_cnt
	_append_log(msg)
	save_to_walk(walk)
	return {
		"ok": true,
		"stones_gain": base_stones,
		"fed_gu": fed_name,
		"found_secret": found_secret,
		"suggest_chapter": trigger_chapter,
		"message": msg,
	}


## 返回当前南疆地点对应的 3D 兽潮历练章节 ID。
func suggested_chapter_id() -> String:
	return str(LOCATION_CHAPTER_MAP.get(current_location_id, "ch_qingmao"))


## 催动春秋蝉逆流光阴：保留跨世情报、山寨足迹、已探南疆秘地、已解锁剧情与兽潮进度，重返开窍前夜。
func perform_rebirth(walk: VillageWalk, meta: MetaProgress = null) -> Dictionary:
	if walk == null:
		return {"ok": false, "message": "无法轮回"}
	var next_count: int = walk.rebirth_count + 1
	current_location_id = HOME_ID
	if meta != null:
		meta.rebirth_count = maxi(meta.rebirth_count + 1, next_count)
		for lid: String in discovered_locations:
			var ldef: LocationDef = tables.get_location(lid) if tables != null else null
			if ldef != null and ldef.is_secret:
				meta.discovered_locations[lid] = true
	save_to_walk(walk)
	walk.reset_run(true, next_count)
	restore_from_walk(walk, meta)
	var msg: String = "春秋蝉振翼逆流光阴！开启第 %d 世（已保留五百年记忆、山寨足迹与南疆秘地）" % (next_count + 1)
	_append_log(msg)
	save_to_walk(walk)
	return {"ok": true, "rebirth_count": next_count, "message": msg}


## 序列化南疆远行状态至字典。
func snapshot() -> Dictionary:
	return {
		"current_location_id": current_location_id,
		"discovered_locations": discovered_locations.duplicate(),
		"completed_expeditions": completed_expeditions,
		"expedition_log": expedition_log.slice(maxi(0, expedition_log.size() - 12)),
		"rng": rng.to_dict(),
	}


## 从字典恢复南疆远行状态（兼容旧存档为空字典的情况）。
func restore(data: Variant) -> bool:
	_init_default_discovered()
	current_location_id = HOME_ID
	completed_expeditions = 0
	expedition_log.clear()
	if not data is Dictionary or (data as Dictionary).is_empty():
		return true
	var d: Dictionary = data as Dictionary
	var raw_disc: Variant = d.get("discovered_locations", [])
	if raw_disc is Array:
		for item: Variant in raw_disc:
			var lid: String = str(item)
			if tables != null and tables.get_location(lid) != null and not discovered_locations.has(lid):
				discovered_locations.append(lid)
	var cid: String = str(d.get("current_location_id", HOME_ID))
	if tables != null and tables.get_location(cid) != null and is_discovered(cid):
		current_location_id = cid
	var ce: Variant = d.get("completed_expeditions", 0)
	if typeof(ce) in [TYPE_INT, TYPE_FLOAT] and is_finite(ce):
		completed_expeditions = maxi(0, int(ce))
	var raw_log: Variant = d.get("expedition_log", [])
	if raw_log is Array:
		for line: Variant in raw_log:
			expedition_log.append(str(line))
	if d.get("rng") is Dictionary:
		rng.from_dict(d["rng"] as Dictionary)
	return true


## 将当前状态写回 VillageWalk.expedition_data。
func save_to_walk(walk: VillageWalk) -> void:
	if walk != null:
		walk.expedition_data = snapshot()


## 从 VillageWalk.expedition_data 恢复并与 MetaProgress 秘地同步。
func restore_from_walk(walk: VillageWalk, meta: MetaProgress = null) -> void:
	if walk != null:
		restore(walk.expedition_data)
	sync_meta_discoveries(meta)


func _advance_one_day(walk: VillageWalk) -> int:
	walk.hours += 24.0
	if walk.step >= walk.world.abilities.blade:
		walk.practice.tick_day(false)
		return walk.practice.lost
	walk.practice.day += 1
	return 0


func _refill_hungriest_gu(practice: GuPractice, days_gain: int) -> String:
	if practice == null or practice.bag.is_empty():
		return ""
	var target_id: String = ""
	var min_food: int = 999999
	for gid: String in practice.bag:
		var item: Dictionary = practice.items.get(gid, {}) as Dictionary
		if item.get("self_feed", false) or item.get("feed_life", false):
			continue
		var food_now: int = int(practice.bag[gid].food)
		if food_now < int(practice.b.limit) and food_now < min_food:
			min_food = food_now
			target_id = gid
	if target_id.is_empty():
		return ""
	practice.bag[target_id].food = mini(int(practice.b.limit), int(practice.bag[target_id].food) + days_gain)
	return str(practice.items[target_id].name)


func _append_log(line: String) -> void:
	expedition_log.append(line)
	if expedition_log.size() > 16:
		expedition_log = expedition_log.slice(expedition_log.size() - 16)
