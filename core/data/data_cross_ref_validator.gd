class_name DataCrossRefValidator
extends RefCounted
## 跨表引用完整性校验器：在全部单表解析完毕后统一运行。


## 校验全部配置表之间的引用完整性，错误统一追加到 h.errors。
static func validate_all(h: DataValidationHelpers, tables: DataTables) -> void:
	_check_paths(h, tables)
	_check_gu(h, tables)
	_check_combos(h, tables)
	_check_recipes(h, tables)
	_check_locations(h, tables)
	_check_npcs(h, tables)
	_check_events(h, tables)
	_check_balance(h, tables)


static func _check_paths(h: DataValidationHelpers, tables: DataTables) -> void:
	for path_def: PathDef in tables.get_all_paths():
		if not path_def.parent_path.is_empty():
			if path_def.parent_path == path_def.id:
				h.add_error("paths.json", path_def.id, "parent_path", "流派不能以自身为母流派")
			elif not tables.paths.has(path_def.parent_path):
				h.add_error("paths.json", path_def.id, "parent_path", "引用的母流派 \"%s\" 不存在" % path_def.parent_path)
		for i: int in range(path_def.conflict_paths.size()):
			var cid: String = path_def.conflict_paths[i]
			if cid == path_def.id:
				h.add_error("paths.json", path_def.id, "conflict_paths[%d]" % i, "流派不能与自身冲突")
			elif not tables.paths.has(cid):
				h.add_error("paths.json", path_def.id, "conflict_paths[%d]" % i, "引用的流派 \"%s\" 不存在" % cid)


static func _check_gu(h: DataValidationHelpers, tables: DataTables) -> void:
	for g: GuDef in tables.get_all_gu():
		if not g.path_id.is_empty() and not tables.paths.has(g.path_id):
			h.add_error("gu.json", g.id, "path_id", "引用的流派 \"%s\" 不存在" % g.path_id)
		if not g.food_item_id.is_empty() and not tables.items.has(g.food_item_id):
			h.add_error("gu.json", g.id, "food_item_id", "引用的物品 \"%s\" 不存在" % g.food_item_id)
		for i: int in range(g.alt_food_item_ids.size()):
			var aid: String = g.alt_food_item_ids[i]
			if not tables.items.has(aid):
				h.add_error("gu.json", g.id, "alt_food_item_ids[%d]" % i, "引用的物品 \"%s\" 不存在" % aid)
		_check_effect_paths(h, "gu.json", g.id, g.effects, tables)


static func _check_combos(h: DataValidationHelpers, tables: DataTables) -> void:
	for c: ComboDef in tables.get_all_combos():
		if not c.primary_path.is_empty() and not tables.paths.has(c.primary_path):
			h.add_error("combos.json", c.id, "primary_path", "引用的流派 \"%s\" 不存在" % c.primary_path)
		for i: int in range(c.hybrid_paths.size()):
			var hp: String = c.hybrid_paths[i]
			if not tables.paths.has(hp):
				h.add_error("combos.json", c.id, "hybrid_paths[%d]" % i, "引用的流派 \"%s\" 不存在" % hp)
		for i: int in range(c.slots.size()):
			var s: ComboDef.SlotDef = c.slots[i]
			var sp: String = "slots[%d]" % i
			if not s.gu_id.is_empty() and not tables.gu.has(s.gu_id):
				h.add_error("combos.json", c.id, "%s.gu_id" % sp, "引用的蛊 \"%s\" 不存在" % s.gu_id)
			if not s.path_id.is_empty() and not tables.paths.has(s.path_id):
				h.add_error("combos.json", c.id, "%s.path_id" % sp, "引用的流派 \"%s\" 不存在" % s.path_id)
			for j: int in range(s.path_ids.size()):
				var pid: String = s.path_ids[j]
				if not tables.paths.has(pid):
					h.add_error("combos.json", c.id, "%s.path_ids[%d]" % [sp, j], "引用的流派 \"%s\" 不存在" % pid)
		_check_effect_paths(h, "combos.json", c.id, c.effects, tables)


static func _check_recipes(h: DataValidationHelpers, tables: DataTables) -> void:
	for r: RecipeDef in tables.get_all_recipes():
		if not r.primary_path.is_empty() and not tables.paths.has(r.primary_path):
			h.add_error("recipes.json", r.id, "primary_path", "引用的流派 \"%s\" 不存在" % r.primary_path)
		_check_entries_ref(h, "recipes.json", r.id, "inputs", r.inputs, tables)
		_check_entries_ref(h, "recipes.json", r.id, "outputs", r.outputs, tables)


static func _check_locations(h: DataValidationHelpers, tables: DataTables) -> void:
	for loc: LocationDef in tables.get_all_locations():
		for i: int in range(loc.neighbors.size()):
			var nid: String = loc.neighbors[i].location_id
			if nid == loc.id:
				h.add_error("locations.json", loc.id, "neighbors[%d].location_id" % i, "地点不能连接到自身")
			elif not nid.is_empty() and not tables.locations.has(nid):
				h.add_error("locations.json", loc.id, "neighbors[%d].location_id" % i, "引用的地点 \"%s\" 不存在" % nid)
		for i: int in range(loc.gather_drops.size()):
			var dr: LocationDef.DropDef = loc.gather_drops[i]
			_check_kind_ref(h, "locations.json", loc.id, "gather_drops[%d].ref_id" % i, dr.kind, dr.ref_id, tables)
		for i: int in range(loc.shop_items.size()):
			var si: LocationDef.ShopEntryDef = loc.shop_items[i]
			_check_kind_ref(h, "locations.json", loc.id, "shop_items[%d].ref_id" % i, si.kind, si.ref_id, tables)


static func _check_npcs(h: DataValidationHelpers, tables: DataTables) -> void:
	var slot_caps: Array[int] = tables.balance.gu_slot_cap_by_rank
	for n: NpcDef in tables.get_all_npcs():
		if not n.talent_id.is_empty() and not tables.talents.has(n.talent_id):
			h.add_error("npcs.json", n.id, "talent_id", "引用的资质 \"%s\" 不存在" % n.talent_id)
		if not n.primary_path.is_empty() and not tables.paths.has(n.primary_path):
			h.add_error("npcs.json", n.id, "primary_path", "引用的流派 \"%s\" 不存在" % n.primary_path)
		if not n.home_location_id.is_empty() and not tables.locations.has(n.home_location_id):
			h.add_error("npcs.json", n.id, "home_location_id", "引用的地点 \"%s\" 不存在" % n.home_location_id)
		for i: int in range(n.roam_location_ids.size()):
			var lid: String = n.roam_location_ids[i]
			if not tables.locations.has(lid):
				h.add_error("npcs.json", n.id, "roam_location_ids[%d]" % i, "引用的地点 \"%s\" 不存在" % lid)
		for i: int in range(n.initial_gu.size()):
			var gid: String = n.initial_gu[i]
			if not tables.gu.has(gid):
				h.add_error("npcs.json", n.id, "initial_gu[%d]" % i, "引用的蛊 \"%s\" 不存在" % gid)
		if slot_caps.size() == 3 and n.rank >= 1 and n.rank <= 3:
			if n.initial_gu.size() > slot_caps[n.rank - 1]:
				h.add_error("npcs.json", n.id, "initial_gu", "初始蛊数量 %d 超过 %d 转空窍槽位上限 %d" % [n.initial_gu.size(), n.rank, slot_caps[n.rank - 1]])
		for item_id_var: Variant in n.initial_items.keys():
			var item_id: String = str(item_id_var)
			if not tables.items.has(item_id):
				h.add_error("npcs.json", n.id, "initial_items.%s" % item_id, "引用的物品 \"%s\" 不存在" % item_id)
		for path_id_var: Variant in n.initial_dao_marks.keys():
			var path_id: String = str(path_id_var)
			if not tables.paths.has(path_id):
				h.add_error("npcs.json", n.id, "initial_dao_marks.%s" % path_id, "引用的流派 \"%s\" 不存在" % path_id)
		for i: int in range(n.secrets.size()):
			var s: NpcDef.SecretDef = n.secrets[i]
			if not s.unlocks_recipe_id.is_empty() and not tables.recipes.has(s.unlocks_recipe_id):
				h.add_error("npcs.json", n.id, "secrets[%d].unlocks_recipe_id" % i, "引用的炼方 \"%s\" 不存在" % s.unlocks_recipe_id)
			if not s.unlocks_location_id.is_empty() and not tables.locations.has(s.unlocks_location_id):
				h.add_error("npcs.json", n.id, "secrets[%d].unlocks_location_id" % i, "引用的地点 \"%s\" 不存在" % s.unlocks_location_id)


static func _check_events(h: DataValidationHelpers, tables: DataTables) -> void:
	for ev: EventDef in tables.get_all_events():
		for i: int in range(ev.location_ids.size()):
			var lid: String = ev.location_ids[i]
			if not tables.locations.has(lid):
				h.add_error("events.json", ev.id, "location_ids[%d]" % i, "引用的地点 \"%s\" 不存在" % lid)
		for i: int in range(ev.involved_npc_ids.size()):
			var nid: String = ev.involved_npc_ids[i]
			if not tables.npcs.has(nid):
				h.add_error("events.json", ev.id, "involved_npc_ids[%d]" % i, "引用的 NPC \"%s\" 不存在" % nid)
		for i: int in range(ev.choices.size()):
			_check_event_choice(h, ev.id, i, ev.choices[i], tables)


static func _check_event_choice(
	h: DataValidationHelpers,
	event_id: String,
	idx: int,
	ch: EventDef.ChoiceDef,
	tables: DataTables
) -> void:
	var rp: String = "choices[%d].requirements" % idx
	_check_req_dict(h, event_id, rp, ch.requirements, tables)

	var op: String = "choices[%d].outcomes" % idx
	_check_outcome_dict(h, event_id, op, ch.outcomes, tables)
	for sub_key: String in ["on_win", "on_lose", "on_flee"]:
		if ch.outcomes.has(sub_key) and ch.outcomes[sub_key] is Dictionary:
			_check_outcome_dict(h, event_id, "%s.%s" % [op, sub_key], ch.outcomes[sub_key] as Dictionary, tables)


static func _check_req_dict(
	h: DataValidationHelpers,
	event_id: String,
	rp: String,
	req: Dictionary,
	tables: DataTables
) -> void:
	if req.has("all_of") and req["all_of"] is Array:
		var arr: Array = req["all_of"] as Array
		for i: int in range(arr.size()):
			if arr[i] is Dictionary:
				_check_req_dict(h, event_id, "%s.all_of[%d]" % [rp, i], arr[i] as Dictionary, tables)
	if req.has("any_of") and req["any_of"] is Array:
		var arr: Array = req["any_of"] as Array
		for i: int in range(arr.size()):
			if arr[i] is Dictionary:
				_check_req_dict(h, event_id, "%s.any_of[%d]" % [rp, i], arr[i] as Dictionary, tables)
	if req.has("knows_location"):
		var loc_id: String = str(req["knows_location"])
		if not tables.locations.has(loc_id):
			h.add_error("events.json", event_id, "%s.knows_location" % rp, "引用的地点 \"%s\" 不存在" % loc_id)
	if req.has("has_item"):
		var item_id: String = str(req["has_item"])
		if not tables.items.has(item_id):
			h.add_error("events.json", event_id, "%s.has_item" % rp, "引用的物品 \"%s\" 不存在" % item_id)
	if req.has("knows_npc_secret"):
		var npc_id: String = str(req["knows_npc_secret"])
		if not tables.npcs.has(npc_id):
			h.add_error("events.json", event_id, "%s.knows_npc_secret" % rp, "引用的 NPC \"%s\" 不存在" % npc_id)
	if req.has("has_alive_gu"):
		var gid: String = str(req["has_alive_gu"])
		if not tables.gu.has(gid):
			h.add_error("events.json", event_id, "%s.has_alive_gu" % rp, "引用的蛊 \"%s\" 不存在" % gid)


static func _check_outcome_dict(
	h: DataValidationHelpers,
	event_id: String,
	op: String,
	o: Dictionary,
	tables: DataTables
) -> void:
	_check_id_array_ref(h, "events.json", event_id, "%s.grant_gu_ids" % op, o.get("grant_gu_ids", []), tables.gu, "蛊")
	_check_id_array_ref(h, "events.json", event_id, "%s.unlock_recipe_ids" % op, o.get("unlock_recipe_ids", []), tables.recipes, "炼方")
	_check_id_array_ref(h, "events.json", event_id, "%s.unlock_location_ids" % op, o.get("unlock_location_ids", []), tables.locations, "地点")
	_check_id_array_ref(h, "events.json", event_id, "%s.reveal_npc_secrets" % op, o.get("reveal_npc_secrets", []), tables.npcs, "NPC")
	if o.has("start_combat_npc_id"):
		var combat_npc: String = str(o["start_combat_npc_id"])
		if not combat_npc.is_empty() and not tables.npcs.has(combat_npc):
			h.add_error("events.json", event_id, "%s.start_combat_npc_id" % op, "引用的 NPC \"%s\" 不存在" % combat_npc)
	for items_key: String in ["grant_items", "consume_items"]:
		if o.has(items_key) and o[items_key] is Dictionary:
			for k: Variant in (o[items_key] as Dictionary).keys():
				var iid: String = str(k)
				if not tables.items.has(iid):
					h.add_error("events.json", event_id, "%s.%s.%s" % [op, items_key, iid], "引用的物品 \"%s\" 不存在" % iid)
	if o.has("grant_dao_marks") and o["grant_dao_marks"] is Dictionary:
		for k: Variant in (o["grant_dao_marks"] as Dictionary).keys():
			var pid: String = str(k)
			if not tables.paths.has(pid):
				h.add_error("events.json", event_id, "%s.grant_dao_marks.%s" % [op, pid], "引用的流派 \"%s\" 不存在" % pid)
	if o.has("relation_deltas") and o["relation_deltas"] is Dictionary:
		for k: Variant in (o["relation_deltas"] as Dictionary).keys():
			var nid: String = str(k)
			if not tables.npcs.has(nid):
				h.add_error("events.json", event_id, "%s.relation_deltas.%s" % [op, nid], "引用的 NPC \"%s\" 不存在" % nid)
	if o.has("redirect_batches") and o["redirect_batches"] is Dictionary:
		var dest_id: String = str((o["redirect_batches"] as Dictionary).get("destination_id", ""))
		if not dest_id.is_empty() and not tables.locations.has(dest_id):
			h.add_error("events.json", event_id, "%s.redirect_batches.destination_id" % op, "引用的地点 \"%s\" 不存在" % dest_id)


static func _check_balance(h: DataValidationHelpers, tables: DataTables) -> void:
	var b: BalanceDef = tables.balance
	if not b.starting_location_id.is_empty() and not tables.locations.has(b.starting_location_id):
		h.add_error("balance.json", "balance", "starting_location_id", "引用的地点 \"%s\" 不存在" % b.starting_location_id)
	if not b.gu_remnant_item_id.is_empty() and not tables.items.has(b.gu_remnant_item_id):
		h.add_error("balance.json", "balance", "gu_remnant_item_id", "引用的物品 \"%s\" 不存在" % b.gu_remnant_item_id)
	for i: int in range(b.starter_gu_ids.size()):
		var gid: String = b.starter_gu_ids[i]
		if not tables.gu.has(gid):
			h.add_error("balance.json", "balance", "starter_gu_ids[%d]" % i, "引用的蛊 \"%s\" 不存在" % gid)
	if not b.victory_boss_npc_id.is_empty() and not tables.npcs.has(b.victory_boss_npc_id):
		h.add_error("balance.json", "balance", "victory_boss_npc_id", "引用的 NPC \"%s\" 不存在" % b.victory_boss_npc_id)
	if not b.victory_tomb_location_id.is_empty() and not tables.locations.has(b.victory_tomb_location_id):
		h.add_error("balance.json", "balance", "victory_tomb_location_id", "引用的地点 \"%s\" 不存在" % b.victory_tomb_location_id)
	if not b.victory_tomb_gu_id.is_empty() and not tables.gu.has(b.victory_tomb_gu_id):
		h.add_error("balance.json", "balance", "victory_tomb_gu_id", "引用的蛊 \"%s\" 不存在" % b.victory_tomb_gu_id)


static func _check_effect_paths(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	effects: Array[EffectDef],
	tables: DataTables
) -> void:
	for i: int in range(effects.size()):
		var p: String = effects[i].path
		if not p.is_empty() and not tables.paths.has(p):
			h.add_error(file_name, entry_id, "effects[%d].path" % i, "引用的流派 \"%s\" 不存在" % p)


static func _check_entries_ref(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	field_name: String,
	entries: Array[RecipeDef.EntryDef],
	tables: DataTables
) -> void:
	for i: int in range(entries.size()):
		var e: RecipeDef.EntryDef = entries[i]
		_check_kind_ref(h, file_name, entry_id, "%s[%d].ref_id" % [field_name, i], e.kind, e.ref_id, tables)


static func _check_kind_ref(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	field_path: String,
	kind: String,
	ref_id: String,
	tables: DataTables
) -> void:
	if ref_id.is_empty():
		return
	if kind == "gu" and not tables.gu.has(ref_id):
		h.add_error(file_name, entry_id, field_path, "引用的蛊 \"%s\" 不存在" % ref_id)
	elif kind == "item" and not tables.items.has(ref_id):
		h.add_error(file_name, entry_id, field_path, "引用的物品 \"%s\" 不存在" % ref_id)


static func _check_id_array_ref(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	field_path: String,
	arr_var: Variant,
	table: Dictionary,
	label: String
) -> void:
	if not (arr_var is Array):
		return
	var arr: Array = arr_var as Array
	for i: int in range(arr.size()):
		var ref_id: String = str(arr[i])
		if not table.has(ref_id):
			h.add_error(file_name, entry_id, "%s[%d]" % [field_path, i], "引用的%s \"%s\" 不存在" % [label, ref_id])
