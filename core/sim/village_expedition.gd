class_name VillageExpedition
extends RefCounted
## 南疆全境远行与春秋蝉轮回服务（纯逻辑）：驱动 16 处原著南疆地点、境界解锁、最短天数寻路、奇遇传承与跨世轮回。

const CONFIG_FILE: String = "res://data/southern_border.json"
const HOME_ID: String = "stone_reed_village"
const SECRET_TOMB_ID: String = "fog_tomb"

var tables: DataTables = null
var map_bg_path: String = "res://assets/art/southern_border_map_bg.png"
var locations: Dictionary = {}
var _ordered_ids: Array[String] = []

var current_location_id: String = HOME_ID
var discovered_locations: Array[String] = []
var claimed_events: Array[String] = []
var completed_expeditions: int = 0
var expedition_log: Array[String] = []
var rng: RngService = RngService.new()


func _init(injected_tables: DataTables = null, seed_val: int = 20261223) -> void:
	rng.reseed(seed_val)
	if injected_tables != null:
		tables = injected_tables
	else:
		tables = DataLoader.new().load_from_dir("res://data").tables
	_load_southern_border()
	_init_default_discovered()


func _load_southern_border() -> void:
	locations.clear()
	_ordered_ids.clear()
	if FileAccess.file_exists(CONFIG_FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_FILE))
		if parsed is Dictionary:
			var cfg: Dictionary = parsed as Dictionary
			map_bg_path = str(cfg.get("map_bg", map_bg_path))
			var raw_locs: Variant = cfg.get("locations", [])
			if raw_locs is Array:
				for item: Variant in raw_locs:
					if item is Dictionary and not str((item as Dictionary).get("id", "")).is_empty():
						var d: Dictionary = (item as Dictionary).duplicate(true)
						var lid: String = str(d["id"])
						locations[lid] = d
						_ordered_ids.append(lid)
	if not locations.is_empty():
		return
	# 安全兜底：回退到旧 DataTables 9 处地点。
	if tables != null:
		for lid: String in tables.locations:
			var ldef: LocationDef = tables.get_location(lid)
			var nbs: Array = []
			for edge: LocationDef.EdgeDef in ldef.neighbors:
				nbs.append({"location_id": edge.location_id, "days": edge.days})
			locations[lid] = {
				"id": lid,
				"name": ldef.name,
				"region": "青茅山脉",
				"volume": "卷一",
				"description": ldef.description,
				"lore_hint": "",
				"min_rank": 1,
				"danger_level": ldef.danger_level,
				"is_secret": ldef.is_secret,
				"is_safe_zone": ldef.is_safe_zone,
				"map_pos": [ldef.map_pos.x, ldef.map_pos.y],
				"preview_art": "res://assets/art/local_maps/%s.png" % lid,
				"chapter_id": "ch_qingmao",
				"neighbors": nbs,
			}
			_ordered_ids.append(lid)


func _init_default_discovered() -> void:
	discovered_locations.clear()
	for lid: String in _ordered_ids:
		var loc: Dictionary = locations[lid] as Dictionary
		if not bool(loc.get("is_secret", false)) and not discovered_locations.has(lid):
			discovered_locations.append(lid)
	if not discovered_locations.has(HOME_ID):
		discovered_locations.append(HOME_ID)


## 同步局外 MetaProgress 中已发现的秘地（如前世记忆或往世探明的无名雾冢）。
func sync_meta_discoveries(meta: MetaProgress) -> void:
	if meta == null:
		return
	for raw_lid: Variant in meta.discovered_locations.keys():
		var lid: String = str(raw_lid)
		if bool(meta.discovered_locations.get(raw_lid, false)) and locations.has(lid):
			if not discovered_locations.has(lid):
				discovered_locations.append(lid)


## 返回全部已配置的南疆地点 ID 列表（按剧情路线顺序）。
func get_location_ids() -> Array[String]:
	return _ordered_ids.duplicate()


## 获取指定地点的完整字典配置（不存在返回空字典）。
func get_location(location_id: String) -> Dictionary:
	return locations.get(location_id, {}) as Dictionary


## 判断某地点是否已探明。
func is_discovered(location_id: String) -> bool:
	return discovered_locations.has(location_id)


## 返回南疆远行地点对应的五域舆图节点 ID（青茅细部地点返回空串）。
func get_five_site_id(location_id: String) -> String:
	var loc: Dictionary = get_location(location_id)
	return str(loc.get("five_site_id", ""))


## 按五域舆图节点 ID 反查对应的南疆 16 站远行地点 ID（不存在返回空串）。
func find_by_five_site(five_site_id: String) -> String:
	if five_site_id.is_empty():
		return ""
	for lid: String in _ordered_ids:
		if get_five_site_id(lid) == five_site_id:
			return lid
	return ""


## 返回统一口径提示文案，帮助玩家理解南疆 16 站与五域舆图南疆节点的对应关系。
func get_linked_region_label(location_id: String) -> String:
	var loc: Dictionary = get_location(location_id)
	if loc.is_empty():
		return ""
	var fid: String = str(loc.get("five_site_id", ""))
	if not fid.is_empty():
		return "互通五域节点：%s（可切至五域外景）" % str(loc.get("name", fid))
	return "属五域「青茅山」周边细部秘地"


## 若五域舆图已抵达南疆某互通节点，则同步记入远行已探明清单（不越权跳过境界锁）。
func sync_from_five_roads(roads: RefCounted) -> String:
	if roads == null:
		return ""
	var cur_at: String = str(roads.get("at"))
	var exp_id: String = find_by_five_site(cur_at)
	if not exp_id.is_empty() and not discovered_locations.has(exp_id):
		discovered_locations.append(exp_id)
	return exp_id


## 校验当前修为是否满足进入某地点的境界门槛（如二转出山北上、三转闯三叉山、四转登义天山）。
func can_enter(location_id: String, walk: VillageWalk) -> Dictionary:
	var loc: Dictionary = get_location(location_id)
	if loc.is_empty():
		return {"ok": false, "reason": "未知地点"}
	if not is_discovered(location_id):
		return {"ok": false, "reason": "秘地尚未探明"}
	var min_rank: int = int(loc.get("min_rank", 1))
	var cur_rank: int = walk.practice.rank if walk != null else 1
	if cur_rank < min_rank:
		return {"ok": false, "reason": "需突破至 %d 转方可启程前往 %s（当前 %d 转）" % [min_rank, str(loc.get("name", location_id)), cur_rank]}
	return {"ok": true, "reason": ""}


## 规划从当前位置到目标地点的最短天数路线（支持按当前境界过滤可通行区域）。
func plan_route(target_id: String, max_rank: int = 99) -> Dictionary:
	var result: Dictionary = {"ok": false, "stops": [] as Array[String], "total_days": 0, "next_days": 0}
	if target_id.is_empty() or not is_discovered(target_id):
		return result
	if not locations.has(current_location_id) or not locations.has(target_id):
		return result
	if int((locations[target_id] as Dictionary).get("min_rank", 1)) > max_rank:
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
		var cur_loc: Dictionary = locations[cur] as Dictionary
		for raw_edge: Variant in cur_loc.get("neighbors", []) as Array:
			if not raw_edge is Dictionary:
				continue
			var edge: Dictionary = raw_edge as Dictionary
			var dest: String = str(edge.get("location_id", ""))
			if not is_discovered(dest) or not locations.has(dest):
				continue
			if int((locations[dest] as Dictionary).get("min_rank", 1)) > max_rank:
				continue
			var cost: int = int(days[cur]) + maxi(1, int(edge.get("days", 1)))
			if days.has(dest) and int(days[dest]) <= cost:
				continue
			if not days.has(dest):
				pending.append(dest)
			days[dest] = cost
			previous[dest] = cur
	return result


## 沿最短路线赶往指定南疆地点：校验境界门槛，并按途经天数同步推进山寨日历与蛊虫口粮消耗。
func travel_to(target_id: String, walk: VillageWalk) -> Dictionary:
	if walk == null:
		return {"ok": false, "message": "缺少存档状态"}
	var loc: Dictionary = get_location(target_id)
	if loc.is_empty():
		return {"ok": false, "message": "未知南疆地点"}
	if target_id == current_location_id:
		return {"ok": true, "days": 0, "lost": 0, "message": "当前已身处 %s" % str(loc.get("name", target_id))}
	var gate: Dictionary = can_enter(target_id, walk)
	if not bool(gate["ok"]):
		return {"ok": false, "days": 0, "lost": 0, "message": str(gate["reason"])}
	var route: Dictionary = plan_route(target_id, walk.practice.rank)
	if not bool(route["ok"]):
		return {"ok": false, "days": 0, "lost": 0, "message": "沿途关卡境界不足或道路未通"}
	var total_days: int = int(route["total_days"])
	var lost_total: int = 0
	for _i: int in total_days:
		lost_total += _advance_one_day(walk)
	current_location_id = target_id
	var dest_name: String = str(loc.get("name", target_id))
	var msg: String = "跋涉 %d 日，抵达 %s" % [total_days, dest_name]
	if lost_total > 0:
		msg += "（途中 %d 只蛊虫断粮饿死）" % lost_total
	_append_log(msg)
	save_to_walk(walk)
	return {"ok": true, "days": total_days, "lost": lost_total, "stops": route["stops"], "message": msg}


## 在当前南疆地点耗时一日探索/采集：共享元石与口粮补给，有几率探明无名雾冢或遭遇兽潮。
func explore_here(walk: VillageWalk, meta: MetaProgress = null) -> Dictionary:
	if walk == null:
		return {"ok": false, "message": "无法探索"}
	var loc: Dictionary = get_location(current_location_id)
	if loc.is_empty():
		return {"ok": false, "message": "未知地点"}
	if current_location_id == HOME_ID:
		return {"ok": false, "message": "身处古月山寨内，请先赶往山外地点探索采集"}
	var lost_cnt: int = _advance_one_day(walk)
	completed_expeditions += 1
	var danger: int = int(loc.get("danger_level", 1))
	var roll: float = rng.randf("expedition")
	var base_stones: int = 4 + danger * 5 + rng.randi_range("expedition", 0, 6)
	walk.stones += base_stones
	var bonus_parts: Array[String] = ["元石 +%d" % base_stones]

	var fed_name: String = _refill_hungriest_gu(walk.practice, 2 + danger)
	if not fed_name.is_empty():
		bonus_parts.append("采粮补给「%s」" % fed_name)

	var found_secret: bool = false
	if current_location_id in ["quarry_market", "rime_creek", "iron_bamboo_ridge", "bai_clan_village"] and not is_discovered(SECRET_TOMB_ID):
		if roll >= 0.45 or completed_expeditions >= 2:
			discovered_locations.append(SECRET_TOMB_ID)
			found_secret = true
			if meta != null:
				meta.discovered_locations[SECRET_TOMB_ID] = true
			bonus_parts.append("探明秘地「无名雾冢」")

	var trigger_chapter: String = ""
	if danger >= 2 and roll < 0.35:
		trigger_chapter = suggested_chapter_id()
		bonus_parts.append("周边兽群异动（可迎战兽潮）")

	var msg: String = "在 %s 探索一日：%s" % [str(loc.get("name", current_location_id)), "，".join(bonus_parts)]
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


## 触发当前南疆名地专属剧情奇遇（如白家探访、熊寨赌斗、黄龙河护镖、白骨传承、商家城赌石、三王光柱、义天绝顶）。
func trigger_landmark_event(walk: VillageWalk, meta: MetaProgress = null) -> Dictionary:
	if walk == null:
		return {"ok": false, "message": "缺少存档状态"}
	var loc: Dictionary = get_location(current_location_id)
	var ev: Variant = loc.get("landmark_event", null)
	if not ev is Dictionary or (ev as Dictionary).is_empty():
		return {"ok": false, "message": "此处暂无专属奇遇"}
	var event_cfg: Dictionary = ev as Dictionary
	var eid: String = str(event_cfg.get("id", ""))
	var is_once: bool = bool(event_cfg.get("once", false))
	if is_once and claimed_events.has(eid):
		return {"ok": false, "message": "本世已夺得此处机缘，待春秋蝉轮回后再谋"}
	var cost: int = int(event_cfg.get("stone_cost", 0))
	if cost > 0 and walk.stones < cost:
		return {"ok": false, "message": "元石不足（需 %d 元石）" % cost}
	if cost > 0:
		walk.stones -= cost
	var days_cost: int = maxi(1, int(event_cfg.get("days", 1)))
	for _i: int in days_cost:
		_advance_one_day(walk)
	var first_time: bool = not claimed_events.has(eid)
	if first_time and not eid.is_empty():
		claimed_events.append(eid)

	var stones_gain: int = int(event_cfg.get("reward_stones", 0))
	if bool(event_cfg.get("gamble", false)):
		var gamble_roll: float = rng.randf("shang_gamble")
		if first_time:
			stones_gain = int(event_cfg.get("first_bonus_stones", 65))
		elif gamble_roll >= 0.72:
			stones_gain = 68
		elif gamble_roll >= 0.30:
			stones_gain = 36
		else:
			stones_gain = 10
	if stones_gain > 0:
		walk.stones += stones_gain
	var wins_gain: int = int(event_cfg.get("reward_wins", 0))
	if wins_gain > 0:
		walk.practice.wins += wins_gain
		walk.practice.total += wins_gain
	var unlock_gu: String = str(event_cfg.get("unlock_gu_id", ""))
	if meta != null and not unlock_gu.is_empty():
		meta.unlock_gu(unlock_gu)

	var msg: String = str(event_cfg.get("result_text", "奇遇圆满完成"))
	if bool(event_cfg.get("gamble", false)):
		var net: int = stones_gain - cost
		msg = "紫金赌石坊切石：投入 %d 元石，售得 %d 元石（净变动 %+d）%s" % [
			cost, stones_gain, net, "，初遇商心慈获赠商道厚礼！" if first_time else ""
		]
	_append_log(msg)
	save_to_walk(walk)
	return {
		"ok": true,
		"event_id": eid,
		"stones_gain": stones_gain,
		"wins_gain": wins_gain,
		"unlock_gu_id": unlock_gu,
		"message": msg,
	}


## 判断指定地点专属奇遇是否已完成（一次性传承）。
func is_event_claimed(event_id: String) -> bool:
	return claimed_events.has(event_id)


## 返回当前南疆地点对应的 3D 兽潮历练章节 ID。
func suggested_chapter_id() -> String:
	var loc: Dictionary = get_location(current_location_id)
	return str(loc.get("chapter_id", "ch_qingmao"))


## 催动春秋蝉逆流光阴：保留已探明南疆秘地与局外情报，重置本世所在与传承领取状态。
func perform_rebirth(walk: VillageWalk, meta: MetaProgress = null) -> Dictionary:
	if walk == null:
		return {"ok": false, "message": "无法轮回"}
	var next_count: int = walk.rebirth_count + 1
	current_location_id = HOME_ID
	claimed_events.clear()
	if meta != null:
		meta.rebirth_count = maxi(meta.rebirth_count + 1, next_count)
		for lid: String in discovered_locations:
			var lcfg: Dictionary = get_location(lid)
			if bool(lcfg.get("is_secret", false)):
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
		"claimed_events": claimed_events.duplicate(),
		"completed_expeditions": completed_expeditions,
		"expedition_log": expedition_log.slice(maxi(0, expedition_log.size() - 12)),
		"rng": rng.to_dict(),
	}


## 从字典恢复南疆远行状态（完全兼容旧版 9 地点存档）。
func restore(data: Variant) -> bool:
	_init_default_discovered()
	current_location_id = HOME_ID
	claimed_events.clear()
	completed_expeditions = 0
	expedition_log.clear()
	if not data is Dictionary or (data as Dictionary).is_empty():
		return true
	var d: Dictionary = data as Dictionary
	var raw_disc: Variant = d.get("discovered_locations", [])
	if raw_disc is Array:
		for item: Variant in raw_disc:
			var lid: String = str(item)
			if locations.has(lid) and not discovered_locations.has(lid):
				discovered_locations.append(lid)
	var raw_claimed: Variant = d.get("claimed_events", [])
	if raw_claimed is Array:
		for ev_id: Variant in raw_claimed:
			var s: String = str(ev_id)
			if not s.is_empty() and not claimed_events.has(s):
				claimed_events.append(s)
	var cid: String = str(d.get("current_location_id", HOME_ID))
	if locations.has(cid) and is_discovered(cid):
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
