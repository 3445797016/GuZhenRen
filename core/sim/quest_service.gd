class_name QuestService
extends RefCounted
## 任务中心纯逻辑服务：数据驱动读取 data/quests.json，管理世界任务、角色任务与活动任务。

const DEFAULT_QUESTS_PATH: String = "res://data/quests.json"

static var _cache: Dictionary = {}


## 读取并缓存全部任务定义列表。
static func load_quests(path: String = DEFAULT_QUESTS_PATH, force_reload: bool = false) -> Array[Dictionary]:
	if not force_reload and _cache.has(path):
		return _cache[path] as Array[Dictionary]
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Array:
		for row: Variant in (parsed as Array):
			if row is Dictionary:
				out.append((row as Dictionary).duplicate(true))
	_cache[path] = out
	return out


## 按 ID 查询单个任务定义。
static func get_quest(quest_id: String, path: String = DEFAULT_QUESTS_PATH) -> Dictionary:
	for q: Dictionary in load_quests(path):
		if str(q.get("id", "")) == quest_id:
			return q
	return {}


## 返回指定分类（world / character / activity）下的任务列表；空串返回全部。
static func get_quests_by_category(category: String, path: String = DEFAULT_QUESTS_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q: Dictionary in load_quests(path):
		if category.is_empty() or str(q.get("category", "")) == category:
			out.append(q)
	return out


static func _ensure_state(world: WorldState) -> Dictionary:
	if not world.quest_state.has("accepted") or not (world.quest_state["accepted"] is Dictionary):
		world.quest_state["accepted"] = {}
	if not world.quest_state.has("completed") or not (world.quest_state["completed"] is Dictionary):
		world.quest_state["completed"] = {}
	if not world.quest_state.has("tracked_id"):
		world.quest_state["tracked_id"] = ""
	return world.quest_state


## 查询任务状态：completed / active / available / locked。
static func get_status(world: WorldState, quest: Dictionary) -> String:
	var qs: Dictionary = _ensure_state(world)
	var qid: String = str(quest.get("id", ""))
	if (qs["completed"] as Dictionary).has(qid):
		return "completed"
	if not bool(check_prereqs(world, quest)["ok"]):
		return "locked"
	if (qs["accepted"] as Dictionary).has(qid):
		return "active"
	return "available"


## 检查任务前置条件（前置任务、标记、最小天数）。
static func check_prereqs(world: WorldState, quest: Dictionary) -> Dictionary:
	var qs: Dictionary = _ensure_state(world)
	var completed: Dictionary = qs["completed"] as Dictionary
	var min_day: int = int(quest.get("min_day", 1))
	if world.ctx.calendar.total_days < min_day:
		return {"ok": false, "reason": "需推进至第 %d 天" % min_day}
	var prereq_q: Variant = quest.get("prereq_quests", [])
	if prereq_q is Array:
		for pq_v: Variant in (prereq_q as Array):
			var pq: String = str(pq_v)
			if not completed.has(pq):
				var pdef: Dictionary = get_quest(pq)
				var pname: String = str(pdef.get("name", pq))
				return {"ok": false, "reason": "需先完成：%s" % pname}
	var prereq_f: Variant = quest.get("prereq_flags", [])
	if prereq_f is Array:
		for pf_v: Variant in (prereq_f as Array):
			var pf: String = str(pf_v)
			if not world.has_flag(pf):
				return {"ok": false, "reason": "缺少关键条件：%s" % pf}
	return {"ok": true, "reason": ""}


## 接取任务并设为当前追踪目标。
static func accept_quest(world: WorldState, quest_id: String, path: String = DEFAULT_QUESTS_PATH) -> Dictionary:
	var q: Dictionary = get_quest(quest_id, path)
	if q.is_empty():
		return {"ok": false, "reason": "任务不存在"}
	var st: String = get_status(world, q)
	if st == "completed":
		return {"ok": false, "reason": "该任务已完成"}
	if st == "locked":
		return {"ok": false, "reason": str(check_prereqs(world, q)["reason"])}
	var qs: Dictionary = _ensure_state(world)
	(qs["accepted"] as Dictionary)[quest_id] = world.ctx.calendar.total_days
	qs["tracked_id"] = quest_id
	return {"ok": true, "reason": "", "quest_name": str(q.get("name", quest_id))}


## 切换右侧栏追踪的任务。
static func set_tracked(world: WorldState, quest_id: String) -> void:
	var qs: Dictionary = _ensure_state(world)
	qs["tracked_id"] = quest_id


## 执行任务分支抉择并结算奖励、推进天数、自动追踪下一条可接主线。
static func resolve_choice(
	world: WorldState,
	quest_id: String,
	choice_id: String,
	path: String = DEFAULT_QUESTS_PATH
) -> Dictionary:
	var q: Dictionary = get_quest(quest_id, path)
	if q.is_empty():
		return {"ok": false, "reason": "任务不存在"}
	var st: String = get_status(world, q)
	if st == "completed":
		return {"ok": false, "reason": "该任务已完成"}
	if st == "locked":
		return {"ok": false, "reason": str(check_prereqs(world, q)["reason"])}

	var chosen: Dictionary = {}
	var raw_choices: Variant = q.get("choices", [])
	if raw_choices is Array:
		for c_v: Variant in (raw_choices as Array):
			if c_v is Dictionary and str((c_v as Dictionary).get("id", "")) == choice_id:
				chosen = c_v as Dictionary
				break
	if chosen.is_empty():
		return {"ok": false, "reason": "选项不存在"}

	var req_stones: int = int(chosen.get("requires_stones", 0))
	if req_stones > 0 and world.player.spirit_stones < req_stones:
		return {"ok": false, "reason": "元石不足（需 %d 元石）" % req_stones}

	var days_cost: int = int(chosen.get("days_cost", 0))
	if days_cost > 0:
		DayRunner.advance_days(world.player, days_cost, world.ctx, false)

	var rewards: Dictionary = chosen.get("rewards", {}) as Dictionary
	var notes: Array[String] = []
	if rewards.has("spirit_stones"):
		var sd: int = int(rewards["spirit_stones"])
		world.player.add_stones(sd, world.ctx)
		notes.append("元石 %+d" % sd)
	if rewards.has("reputation"):
		var rd: int = int(rewards["reputation"])
		if rd != 0:
			world.player.add_reputation(rd, world.ctx)
			notes.append("声望 %+d" % rd)
	if rewards.has("dao_marks") and rewards["dao_marks"] is Dictionary:
		for pk_v: Variant in (rewards["dao_marks"] as Dictionary).keys():
			var pid: String = str(pk_v)
			var dv: int = int((rewards["dao_marks"] as Dictionary)[pk_v])
			world.player.add_dao_mark(pid, dv, world.ctx)
			var pdef: PathDef = world.ctx.tables.get_path(pid)
			notes.append("%s道痕 %+d" % [pdef.name if pdef != null else pid, dv])
	if rewards.has("items") and rewards["items"] is Dictionary:
		for ik_v: Variant in (rewards["items"] as Dictionary).keys():
			var iid: String = str(ik_v)
			var cnt: int = int((rewards["items"] as Dictionary)[ik_v])
			if cnt > 0 and world.ctx.tables.get_item(iid) != null:
				world.player.add_item(iid, cnt)
				var idef: ItemDef = world.ctx.tables.get_item(iid)
				notes.append("得 %s×%d" % [idef.name if idef != null else iid, cnt])
	if rewards.has("gu_ids") and rewards["gu_ids"] is Array:
		for gid_v: Variant in (rewards["gu_ids"] as Array):
			var gid: String = str(gid_v)
			var gdef: GuDef = world.ctx.tables.get_gu(gid)
			if gdef == null:
				continue
			var inst: GuInstance = GuLifecycleService.acquire_gu(world.player, gid, world.ctx, false)
			if inst != null:
				notes.append("得蛊「%s」" % gdef.name)
			else:
				world.player.add_stones(gdef.base_price, world.ctx)
				notes.append("空窍已满，「%s」折算 %d 元石" % [gdef.name, gdef.base_price])
	if rewards.has("set_flags") and rewards["set_flags"] is Array:
		for fl_v: Variant in (rewards["set_flags"] as Array):
			world.set_flag(str(fl_v), true)
	if rewards.has("recipe_ids") and rewards["recipe_ids"] is Array:
		for rid_v: Variant in (rewards["recipe_ids"] as Array):
			world.ctx.learn_recipe(str(rid_v))
	if rewards.has("discover_locations") and rewards["discover_locations"] is Array:
		for lid_v: Variant in (rewards["discover_locations"] as Array):
			world.discover_location(str(lid_v))
	if rewards.has("causal_text"):
		world.add_causal_entry(world.ctx.calendar.total_days, str(rewards["causal_text"]), "quest")

	var qs: Dictionary = _ensure_state(world)
	(qs["accepted"] as Dictionary).erase(quest_id)
	(qs["completed"] as Dictionary)[quest_id] = choice_id
	world.update_records()

	# 自动追踪下一条可接主线任务。
	if str(qs["tracked_id"]) == quest_id or str(qs["tracked_id"]).is_empty():
		qs["tracked_id"] = _find_next_suggested_id(world, path)

	var result_text: String = str(chosen.get("result_text", ""))
	if not notes.is_empty():
		result_text += "\n奖励：" + "、".join(notes)
	return {
		"ok": true,
		"reason": "",
		"result_text": result_text,
		"rewards_summary": "、".join(notes),
	}


static func _find_next_suggested_id(world: WorldState, path: String) -> String:
	for cat: String in ["world", "character", "activity"]:
		for q: Dictionary in get_quests_by_category(cat, path):
			var st: String = get_status(world, q)
			if st == "active" or st == "available":
				return str(q.get("id", ""))
	return ""


## 返回当前追踪任务摘要，供右侧栏快捷展示。
static func get_tracked_summary(world: WorldState, path: String = DEFAULT_QUESTS_PATH) -> Dictionary:
	if world == null:
		return {}
	var qs: Dictionary = _ensure_state(world)
	var tid: String = str(qs["tracked_id"])
	if tid.is_empty() or (qs["completed"] as Dictionary).has(tid):
		tid = _find_next_suggested_id(world, path)
		qs["tracked_id"] = tid
	if tid.is_empty():
		return {}
	var q: Dictionary = get_quest(tid, path)
	if q.is_empty():
		return {}
	return {
		"id": tid,
		"name": str(q.get("name", tid)),
		"category": str(q.get("category", "world")),
		"location_hint": str(q.get("location_hint", "")),
		"target_location_id": str(q.get("target_location_id", "")),
		"target_landmark_id": str(q.get("target_landmark_id", "")),
		"route_note": str(q.get("route_note", "")),
		"status": get_status(world, q),
	}
