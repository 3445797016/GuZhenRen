class_name DataWorldParsers
extends RefCounted
## 世界与玩法表解析器：recipes、locations、npcs、events。

const VALID_KINDS: Array[String] = ["gu", "item"]
const VALID_FAIL_POLICIES: Array[String] = ["lose_all", "refund_partial"]
const VALID_TRIGGER_TYPES: Array[String] = ["fixed", "conditional"]
const VALID_ACTIONS: Array[String] = [
	"cultivate",
	"gather",
	"trade",
	"alchemy",
	"deduce",
	"intel",
	"rest",
	"explore",
]


## 解析 recipes.json 并写入 tables.recipes。
static func parse_recipes(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: RecipeDef = RecipeDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.primary_path = h.require_string(file_name, id, d, "primary_path")
		def.inputs = _parse_recipe_entries(h, file_name, id, d, "inputs", true)
		def.outputs = _parse_recipe_entries(h, file_name, id, d, "outputs", false)
		def.base_success_rate = h.require_float(file_name, id, d, "base_success_rate", 0.0, 1.0, true)
		def.essence_cost = h.require_int(file_name, id, d, "essence_cost", 0, 9999)
		def.days_cost = h.require_int(file_name, id, d, "days_cost", 1, 99)
		def.fail_policy = h.require_string(file_name, id, d, "fail_policy")
		if not def.fail_policy.is_empty() and not VALID_FAIL_POLICIES.has(def.fail_policy):
			h.add_error(file_name, id, "fail_policy", "未知 fail_policy \"%s\"" % def.fail_policy)
		def.dao_mark_reward = h.optional_int(file_name, id, d, "dao_mark_reward", 0, 0, 500)
		def.known_by_default = h.require_bool(file_name, id, d, "known_by_default")
		def.unlock_hint = h.require_string(file_name, id, d, "unlock_hint")
		def.description = h.require_string(file_name, id, d, "description")
		if not id.is_empty() and not id.begins_with("["):
			tables.recipes[id] = def


## 解析 locations.json 并写入 tables.locations。
static func parse_locations(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: LocationDef = LocationDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.description = h.require_string(file_name, id, d, "description")
		def.danger_level = h.require_int(file_name, id, d, "danger_level", 0, 4)
		def.is_secret = h.require_bool(file_name, id, d, "is_secret")
		def.is_safe_zone = h.optional_bool(file_name, id, d, "is_safe_zone", false)
		def.has_market = h.optional_bool(file_name, id, d, "has_market", false)
		def.has_alchemy_room = h.optional_bool(file_name, id, d, "has_alchemy_room", false)
		def.price_mult = h.optional_float(file_name, id, d, "price_mult", 1.0, 0.0, 10.0, true)
		var pos: Array[float] = h.parse_float_array(file_name, id, d, "map_pos", 2, 0.0, 1.0)
		if pos.size() == 2:
			def.map_pos = Vector2(pos[0], pos[1])
		def.actions = h.parse_string_array(file_name, id, d, "actions", true, 1)
		for a_idx: int in range(def.actions.size()):
			if not VALID_ACTIONS.has(def.actions[a_idx]):
				h.add_error(file_name, id, "actions[%d]" % a_idx, "未知行动类型 \"%s\"" % def.actions[a_idx])
		def.neighbors = _parse_neighbors(h, file_name, id, d)
		def.gather_drops = _parse_drops(h, file_name, id, d)
		def.shop_items = _parse_shop_items(h, file_name, id, d)
		def.intel_cost = h.optional_int(file_name, id, d, "intel_cost", 0, 0, 9999)
		if not id.is_empty() and not id.begins_with("["):
			tables.locations[id] = def


## 解析 npcs.json 并写入 tables.npcs。
static func parse_npcs(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: NpcDef = NpcDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.title = h.require_string(file_name, id, d, "title")
		def.rank = h.require_int(file_name, id, d, "rank", 1, 3)
		def.sub_stage = h.require_int(file_name, id, d, "sub_stage", 0, 3)
		def.talent_id = h.require_string(file_name, id, d, "talent_id")
		def.primary_path = h.require_string(file_name, id, d, "primary_path")
		def.home_location_id = h.require_string(file_name, id, d, "home_location_id")
		def.roam_location_ids = h.parse_string_array(file_name, id, d, "roam_location_ids", true, 1)
		var p_dict: Dictionary = h.require_dict(file_name, id, d, "personality")
		def.greed = h.require_float(file_name, id, p_dict, "greed", 0.0, 1.0, false, "personality")
		def.caution = h.require_float(file_name, id, p_dict, "caution", 0.0, 1.0, false, "personality")
		def.loyalty = h.require_float(file_name, id, p_dict, "loyalty", 0.0, 1.0, false, "personality")
		def.ambition = h.require_float(file_name, id, p_dict, "ambition", 0.0, 1.0, false, "personality")
		def.initial_gu = h.parse_string_array(file_name, id, d, "initial_gu", true, 1)
		def.initial_items = _parse_int_map(h, file_name, id, d, "initial_items", 1)
		def.initial_stones = h.require_int(file_name, id, d, "initial_stones", 0, 999999)
		def.initial_dao_marks = _parse_int_map(h, file_name, id, d, "initial_dao_marks", 0)
		def.secrets = _parse_npc_secrets(h, file_name, id, d)
		var r_dict: Dictionary = h.require_dict(file_name, id, d, "initial_player_relation")
		def.initial_affinity = h.require_int(file_name, id, r_dict, "affinity", -100, 100, "initial_player_relation")
		def.initial_trust = h.require_int(file_name, id, r_dict, "trust", 0, 100, "initial_player_relation")
		def.initial_grudge = h.require_int(file_name, id, r_dict, "grudge", 0, 100, "initial_player_relation")
		def.description = h.require_string(file_name, id, d, "description")
		if not id.is_empty() and not id.begins_with("["):
			tables.npcs[id] = def


## 解析 events.json 并写入 tables.events。
static func parse_events(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: EventDef = EventDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.text = h.require_string(file_name, id, d, "text")
		def.trigger_type = h.require_string(file_name, id, d, "trigger_type")
		if not def.trigger_type.is_empty() and not VALID_TRIGGER_TYPES.has(def.trigger_type):
			h.add_error(file_name, id, "trigger_type", "未知 trigger_type \"%s\"" % def.trigger_type)
		if def.trigger_type == "fixed":
			def.trigger_days = h.parse_int_array(file_name, id, d, "trigger_days", 0, 1, 9999)
			if def.trigger_days.is_empty():
				h.add_error(file_name, id, "trigger_days", "fixed 事件至少需要 1 个触发日期")
		elif d.has("trigger_days"):
			def.trigger_days = h.parse_int_array(file_name, id, d, "trigger_days", 0, 1, 9999)
		def.window_days = h.optional_int(file_name, id, d, "window_days", 0, 0, 999)
		def.location_ids = h.parse_string_array(file_name, id, d, "location_ids", false, 0)
		def.involved_npc_ids = h.parse_string_array(file_name, id, d, "involved_npc_ids", false, 0)
		def.conditions = h.optional_dict(file_name, id, d, "conditions")
		def.record_intel = h.optional_bool(file_name, id, d, "record_intel", false)
		def.intel_hint = h.optional_string(file_name, id, d, "intel_hint", "")
		def.choices = _parse_event_choices(h, file_name, id, d)
		if not id.is_empty() and not id.begins_with("["):
			tables.events[id] = def


static func _parse_recipe_entries(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary,
	key: String,
	allow_primary: bool
) -> Array[RecipeDef.EntryDef]:
	var raw: Array = h.require_array(file_name, entry_id, d, key, 1)
	var out: Array[RecipeDef.EntryDef] = []
	for i: int in range(raw.size()):
		var p: String = "%s[%d]" % [key, i]
		if not (raw[i] is Dictionary):
			h.add_error(file_name, entry_id, p, "条目必须是 Object")
			continue
		var ed: Dictionary = raw[i] as Dictionary
		var e: RecipeDef.EntryDef = RecipeDef.EntryDef.new()
		e.kind = h.require_string(file_name, entry_id, ed, "kind", false, p)
		if not e.kind.is_empty() and not VALID_KINDS.has(e.kind):
			h.add_error(file_name, entry_id, "%s.kind" % p, "kind 必须是 gu 或 item")
		e.ref_id = h.require_string(file_name, entry_id, ed, "ref_id", false, p)
		e.count = h.require_int(file_name, entry_id, ed, "count", 1, 999, p)
		if allow_primary:
			e.is_primary = h.optional_bool(file_name, entry_id, ed, "is_primary", false, p)
		out.append(e)
	return out


static func _parse_neighbors(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary
) -> Array[LocationDef.EdgeDef]:
	var raw: Array = h.require_array(file_name, entry_id, d, "neighbors", 1)
	var out: Array[LocationDef.EdgeDef] = []
	for i: int in range(raw.size()):
		var p: String = "neighbors[%d]" % i
		if not (raw[i] is Dictionary):
			h.add_error(file_name, entry_id, p, "邻接边必须是 Object")
			continue
		var ed: Dictionary = raw[i] as Dictionary
		var edge: LocationDef.EdgeDef = LocationDef.EdgeDef.new()
		edge.location_id = h.require_string(file_name, entry_id, ed, "location_id", false, p)
		edge.days = h.require_int(file_name, entry_id, ed, "days", 1, 99, p)
		out.append(edge)
	return out


static func _parse_drops(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary
) -> Array[LocationDef.DropDef]:
	var raw: Array = h.optional_array(file_name, entry_id, d, "gather_drops")
	var out: Array[LocationDef.DropDef] = []
	for i: int in range(raw.size()):
		var p: String = "gather_drops[%d]" % i
		if not (raw[i] is Dictionary):
			h.add_error(file_name, entry_id, p, "掉落条目必须是 Object")
			continue
		var dd: Dictionary = raw[i] as Dictionary
		var drop: LocationDef.DropDef = LocationDef.DropDef.new()
		drop.kind = h.require_string(file_name, entry_id, dd, "kind", false, p)
		if not drop.kind.is_empty() and not VALID_KINDS.has(drop.kind):
			h.add_error(file_name, entry_id, "%s.kind" % p, "kind 必须是 gu 或 item")
		drop.ref_id = h.require_string(file_name, entry_id, dd, "ref_id", false, p)
		drop.weight = h.require_float(file_name, entry_id, dd, "weight", 0.0, 10000.0, true, p)
		drop.min_count = h.require_int(file_name, entry_id, dd, "min_count", 1, 99, p)
		drop.max_count = h.require_int(file_name, entry_id, dd, "max_count", drop.min_count, 99, p)
		out.append(drop)
	return out


static func _parse_shop_items(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary
) -> Array[LocationDef.ShopEntryDef]:
	var raw: Array = h.optional_array(file_name, entry_id, d, "shop_items")
	var out: Array[LocationDef.ShopEntryDef] = []
	for i: int in range(raw.size()):
		var p: String = "shop_items[%d]" % i
		if not (raw[i] is Dictionary):
			h.add_error(file_name, entry_id, p, "商品条目必须是 Object")
			continue
		var sd: Dictionary = raw[i] as Dictionary
		var item: LocationDef.ShopEntryDef = LocationDef.ShopEntryDef.new()
		item.kind = h.require_string(file_name, entry_id, sd, "kind", false, p)
		if not item.kind.is_empty() and not VALID_KINDS.has(item.kind):
			h.add_error(file_name, entry_id, "%s.kind" % p, "kind 必须是 gu 或 item")
		item.ref_id = h.require_string(file_name, entry_id, sd, "ref_id", false, p)
		item.stock = h.require_int(file_name, entry_id, sd, "stock", 0, 999, p)
		out.append(item)
	return out


static func _parse_int_map(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary,
	key: String,
	min_val: int
) -> Dictionary:
	var raw: Dictionary = h.optional_dict(file_name, entry_id, d, key)
	var out: Dictionary = {}
	for k: Variant in raw.keys():
		var ks: String = str(k)
		var v: int = h.require_int(file_name, entry_id, raw, ks, min_val, 999999, key)
		out[ks] = v
	return out


static func _parse_npc_secrets(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary
) -> Array[NpcDef.SecretDef]:
	var raw: Array = h.require_array(file_name, entry_id, d, "secrets", 1)
	var out: Array[NpcDef.SecretDef] = []
	var local_ids: Dictionary = {}
	for i: int in range(raw.size()):
		var p: String = "secrets[%d]" % i
		if not (raw[i] is Dictionary):
			h.add_error(file_name, entry_id, p, "底细条目必须是 Object")
			continue
		var sd: Dictionary = raw[i] as Dictionary
		var sec: NpcDef.SecretDef = NpcDef.SecretDef.new()
		sec.id = h.require_string(file_name, entry_id, sd, "id", false, p)
		if not sec.id.is_empty():
			if not h.is_snake_case(sec.id):
				h.add_error(file_name, entry_id, "%s.id" % p, "底细 id 必须是小写 snake_case")
			elif local_ids.has(sec.id):
				h.add_error(file_name, entry_id, "%s.id" % p, "底细 id \"%s\" 重复" % sec.id)
			local_ids[sec.id] = true
		sec.text = h.require_string(file_name, entry_id, sd, "text", false, p)
		sec.unlocks_recipe_id = h.optional_string(file_name, entry_id, sd, "unlocks_recipe_id", "", p)
		sec.unlocks_location_id = h.optional_string(file_name, entry_id, sd, "unlocks_location_id", "", p)
		out.append(sec)
	return out


static func _parse_event_choices(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary
) -> Array[EventDef.ChoiceDef]:
	var raw: Array = h.require_array(file_name, entry_id, d, "choices", 1)
	var out: Array[EventDef.ChoiceDef] = []
	var local_ids: Dictionary = {}
	for i: int in range(raw.size()):
		var p: String = "choices[%d]" % i
		if not (raw[i] is Dictionary):
			h.add_error(file_name, entry_id, p, "选项必须是 Object")
			continue
		var cd: Dictionary = raw[i] as Dictionary
		var ch: EventDef.ChoiceDef = EventDef.ChoiceDef.new()
		ch.id = h.require_string(file_name, entry_id, cd, "id", false, p)
		if not ch.id.is_empty():
			if not h.is_snake_case(ch.id):
				h.add_error(file_name, entry_id, "%s.id" % p, "选项 id 必须是小写 snake_case")
			elif local_ids.has(ch.id):
				h.add_error(file_name, entry_id, "%s.id" % p, "选项 id \"%s\" 重复" % ch.id)
			local_ids[ch.id] = true
		ch.label = h.require_string(file_name, entry_id, cd, "label", false, p)
		ch.requirements = h.optional_dict(file_name, entry_id, cd, "requirements", p)
		ch.outcomes = h.optional_dict(file_name, entry_id, cd, "outcomes", p)
		out.append(ch)
	return out
