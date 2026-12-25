class_name DataTableParsers
extends RefCounted
## 基础定义表解析器：paths、talents、items、gu、combos。

const VALID_ITEM_CATEGORIES: Array[String] = [
	"food",
	"material",
	"food_material",
	"consumable",
	"junk",
]
const VALID_COMBO_PATH_MODES: Array[String] = ["primary", "hybrid_average"]


## 解析 paths.json 并写入 tables.paths。
static func parse_paths(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: PathDef = PathDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.description = h.require_string(file_name, id, d, "description")
		def.color_hex = h.require_string(file_name, id, d, "color_hex")
		if not def.color_hex.is_empty() and not h.is_hex_color(def.color_hex):
			h.add_error(file_name, id, "color_hex", "颜色格式必须是 #RRGGBB")
		def.conflict_paths = h.parse_string_array(file_name, id, d, "conflict_paths", true, 0)
		def.parent_path = h.optional_string(file_name, id, d, "parent_path", "")
		if not id.is_empty() and not id.begins_with("["):
			tables.paths[id] = def


## 解析 talents.json 并写入 tables.talents。
static func parse_talents(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: TalentDef = TalentDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.aperture_cap_ratio = h.require_float(file_name, id, d, "aperture_cap_ratio", 0.0, 1.0, true)
		def.regen_mult = h.require_float(file_name, id, d, "regen_mult", 0.0, 10.0, true)
		def.breakthrough_bonus = h.require_float(file_name, id, d, "breakthrough_bonus", -0.5, 0.5)
		def.comprehension_bonus = h.optional_int(file_name, id, d, "comprehension_bonus", 0, -5, 10)
		def.weight = h.require_float(file_name, id, d, "weight", 0.0, 10000.0)
		def.description = h.require_string(file_name, id, d, "description")
		if not id.is_empty() and not id.begins_with("["):
			tables.talents[id] = def


## 解析 items.json 并写入 tables.items。
static func parse_items(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: ItemDef = ItemDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.category = h.require_string(file_name, id, d, "category")
		if not def.category.is_empty() and not VALID_ITEM_CATEGORIES.has(def.category):
			h.add_error(file_name, id, "category", "未知物品类别 \"%s\"" % def.category)
		def.base_price = h.require_int(file_name, id, d, "base_price", 0, 999999)
		def.description = h.require_string(file_name, id, d, "description")
		def.effects = h.optional_dict(file_name, id, d, "effects")
		if not id.is_empty() and not id.begins_with("["):
			tables.items[id] = def


## 解析 gu.json 并写入 tables.gu。
static func parse_gu(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: GuDef = GuDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.path_id = h.require_string(file_name, id, d, "path_id")
		def.is_special_dormant = h.optional_bool(file_name, id, d, "is_special_dormant", false)
		def.is_legend_archive = h.optional_bool(file_name, id, d, "is_legend_archive", false)
		var max_rank: int = 10 if (def.is_special_dormant or def.is_legend_archive) else 3
		def.rank = h.require_int(file_name, id, d, "rank", 1, max_rank)
		def.tags = h.parse_string_array(file_name, id, d, "tags", true, 1)
		def.essence_cost = h.require_int(file_name, id, d, "essence_cost", 1, 9999)
		def.daily_hunger = h.require_int(file_name, id, d, "daily_hunger", 1, 100)
		def.food_item_id = h.require_string(file_name, id, d, "food_item_id")
		def.food_restore = h.require_int(file_name, id, d, "food_restore", 1, 100)
		def.alt_food_item_ids = h.parse_string_array(file_name, id, d, "alt_food_item_ids", false, 0)
		def.max_starve_days_override = h.optional_int(file_name, id, d, "max_starve_days_override", 0, 0, 99)
		def.base_price = h.require_int(file_name, id, d, "base_price", 0, 999999)
		def.description = h.require_string(file_name, id, d, "description")
		def.effects = h.parse_effect_list(file_name, id, d, "effects")
		def.acquisition_hint = h.optional_string(file_name, id, d, "acquisition_hint", "")
		def.special_food_text = h.optional_string(file_name, id, d, "special_food_text", "")
		def.dormant_refine_max_rank = h.optional_int(file_name, id, d, "dormant_refine_max_rank", 0, 0, 9)
		def.use_effect = h.optional_dict(file_name, id, d, "use_effect")
		def.gu_role = h.optional_string(file_name, id, d, "gu_role", "")
		if not def.gu_role.is_empty() and not (def.gu_role in ["main", "support", "passive", "special"]):
			h.add_error(file_name, id, "gu_role", "未知 gu_role \"%s\"" % def.gu_role)
		def.gallery_tags = h.parse_string_array(file_name, id, d, "gallery_tags", false, 0)
		if d.has("tier_stats"):
			if not (d["tier_stats"] is Array):
				h.add_error(file_name, id, "tier_stats", "tier_stats 必须是 Array")
			else:
				for ti: int in range((d["tier_stats"] as Array).size()):
					var tv: Variant = (d["tier_stats"] as Array)[ti]
					if tv is Dictionary:
						def.tier_stats.append((tv as Dictionary).duplicate(true))
					else:
						h.add_error(file_name, id, "tier_stats[%d]" % ti, "元素必须是 Object")
		if not id.is_empty() and not id.begins_with("["):
			tables.gu[id] = def


## 解析 combos.json 并写入 tables.combos。
static func parse_combos(h: DataValidationHelpers, file_name: String, rows: Array, tables: DataTables) -> void:
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			h.add_error(file_name, "[%d]" % i, "", "条目必须是 Object")
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = h.validate_entry_id(file_name, i, d)
		var def: ComboDef = ComboDef.new()
		def.id = id
		def.name = h.require_string(file_name, id, d, "name")
		def.description = h.require_string(file_name, id, d, "description")
		def.primary_path = h.require_string(file_name, id, d, "primary_path")
		def.path_mode = h.optional_string(file_name, id, d, "path_mode", "primary")
		if not VALID_COMBO_PATH_MODES.has(def.path_mode):
			h.add_error(file_name, id, "path_mode", "未知 path_mode \"%s\"" % def.path_mode)
		def.hybrid_paths = h.parse_string_array(file_name, id, d, "hybrid_paths", false, 0)
		if def.path_mode == "hybrid_average" and def.hybrid_paths.size() < 2:
			h.add_error(file_name, id, "hybrid_paths", "hybrid_average 模式至少需要 2 个流派")
		def.universal_bonus = h.optional_float(file_name, id, d, "universal_bonus", 0.0, 0.0, 5.0)
		def.essence_cost_mult = h.require_float(file_name, id, d, "essence_cost_mult", 0.0, 5.0, true)
		def.flat_essence_cost = h.optional_int(file_name, id, d, "flat_essence_cost", 0, 0, 999)
		def.slots = _parse_combo_slots(h, file_name, id, d)
		def.effects = h.parse_effect_list(file_name, id, d, "effects")
		if not id.is_empty() and not id.begins_with("["):
			tables.combos[id] = def


static func _parse_combo_slots(
	h: DataValidationHelpers,
	file_name: String,
	entry_id: String,
	d: Dictionary
) -> Array[ComboDef.SlotDef]:
	var raw_slots: Array = h.require_array(file_name, entry_id, d, "slots", 2)
	var out: Array[ComboDef.SlotDef] = []
	for i: int in range(raw_slots.size()):
		var sp: String = "slots[%d]" % i
		if not (raw_slots[i] is Dictionary):
			h.add_error(file_name, entry_id, sp, "槽位必须是 Object")
			continue
		var sd: Dictionary = raw_slots[i] as Dictionary
		var slot: ComboDef.SlotDef = ComboDef.SlotDef.new()
		slot.gu_id = h.optional_string(file_name, entry_id, sd, "gu_id", "", sp)
		slot.path_id = h.optional_string(file_name, entry_id, sd, "path_id", "", sp)
		slot.path_ids = h.parse_string_array(file_name, entry_id, sd, "path_ids", false, 0, sp)
		slot.tags_all = h.parse_string_array(file_name, entry_id, sd, "tags_all", false, 0, sp)
		slot.tags_any = h.parse_string_array(file_name, entry_id, sd, "tags_any", false, 0, sp)
		slot.min_rank = h.optional_int(file_name, entry_id, sd, "min_rank", 1, 1, 3, sp)
		var has_cond: bool = (
			not slot.gu_id.is_empty()
			or not slot.path_id.is_empty()
			or not slot.path_ids.is_empty()
			or not slot.tags_all.is_empty()
			or not slot.tags_any.is_empty()
		)
		if not has_cond:
			h.add_error(file_name, entry_id, sp, "槽位至少需要指定一个匹配条件")
		out.append(slot)
	return out
