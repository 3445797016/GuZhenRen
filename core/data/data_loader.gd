class_name DataLoader
extends RefCounted
## JSON 配置加载器（纯逻辑）：读取并全量校验全部 10 个配置文件。

const FILE_PATHS: String = "paths.json"
const FILE_TALENTS: String = "talents.json"
const FILE_ITEMS: String = "items.json"
const FILE_GU: String = "gu.json"
const FILE_COMBOS: String = "combos.json"
const FILE_RECIPES: String = "recipes.json"
const FILE_LOCATIONS: String = "locations.json"
const FILE_NPCS: String = "npcs.json"
const FILE_EVENTS: String = "events.json"
const FILE_BALANCE: String = "balance.json"


## 加载结果封装。
class LoadResult extends RefCounted:
	var ok: bool = false
	var tables: DataTables = DataTables.new()
	var errors: Array[String] = []


## 从指定目录加载并校验全部配置表；一次性收集全部错误后再返回。
func load_from_dir(dir_path: String = "res://data") -> LoadResult:
	var result: LoadResult = LoadResult.new()
	var helpers: DataValidationHelpers = DataValidationHelpers.new()
	var tables: DataTables = DataTables.new()

	var clean_dir: String = dir_path.trim_suffix("/")
	var paths_arr: Variant = _read_json_array(helpers, clean_dir, FILE_PATHS)
	var talents_arr: Variant = _read_json_array(helpers, clean_dir, FILE_TALENTS)
	var items_arr: Variant = _read_json_array(helpers, clean_dir, FILE_ITEMS)
	var gu_arr: Variant = _read_json_array(helpers, clean_dir, FILE_GU)
	var combos_arr: Variant = _read_json_array(helpers, clean_dir, FILE_COMBOS)
	var recipes_arr: Variant = _read_json_array(helpers, clean_dir, FILE_RECIPES)
	var locations_arr: Variant = _read_json_array(helpers, clean_dir, FILE_LOCATIONS)
	var npcs_arr: Variant = _read_json_array(helpers, clean_dir, FILE_NPCS)
	var events_arr: Variant = _read_json_array(helpers, clean_dir, FILE_EVENTS)
	var balance_dict: Variant = _read_json_dict(helpers, clean_dir, FILE_BALANCE)

	if paths_arr is Array:
		DataTableParsers.parse_paths(helpers, FILE_PATHS, paths_arr as Array, tables)
	if talents_arr is Array:
		DataTableParsers.parse_talents(helpers, FILE_TALENTS, talents_arr as Array, tables)
	if items_arr is Array:
		DataTableParsers.parse_items(helpers, FILE_ITEMS, items_arr as Array, tables)
	if gu_arr is Array:
		DataTableParsers.parse_gu(helpers, FILE_GU, gu_arr as Array, tables)
	if combos_arr is Array:
		DataTableParsers.parse_combos(helpers, FILE_COMBOS, combos_arr as Array, tables)
	if recipes_arr is Array:
		DataWorldParsers.parse_recipes(helpers, FILE_RECIPES, recipes_arr as Array, tables)
	if locations_arr is Array:
		DataWorldParsers.parse_locations(helpers, FILE_LOCATIONS, locations_arr as Array, tables)
	if npcs_arr is Array:
		DataWorldParsers.parse_npcs(helpers, FILE_NPCS, npcs_arr as Array, tables)
	if events_arr is Array:
		DataWorldParsers.parse_events(helpers, FILE_EVENTS, events_arr as Array, tables)
	if balance_dict is Dictionary:
		DataBalanceParser.parse_balance(helpers, FILE_BALANCE, balance_dict as Dictionary, tables)

	DataCrossRefValidator.validate_all(helpers, tables)
	if FileAccess.file_exists(clean_dir + "/quests.json"):
		_validate_quest_targets(helpers, clean_dir, tables)

	result.tables = tables
	result.errors = helpers.errors
	result.ok = helpers.errors.is_empty()
	return result


func _read_json_array(helpers: DataValidationHelpers, dir_path: String, file_name: String) -> Variant:
	var parsed: Variant = _read_json(helpers, dir_path, file_name)
	if parsed == null:
		return null
	if not (parsed is Array):
		helpers.add_error(file_name, "<root>", "", "顶层结构必须是 JSON 数组")
		return null
	return parsed


func _read_json_dict(helpers: DataValidationHelpers, dir_path: String, file_name: String) -> Variant:
	var parsed: Variant = _read_json(helpers, dir_path, file_name)
	if parsed == null:
		return null
	if not (parsed is Dictionary):
		helpers.add_error(file_name, "<root>", "", "顶层结构必须是 JSON 对象")
		return null
	return parsed


func _read_json(helpers: DataValidationHelpers, dir_path: String, file_name: String) -> Variant:
	var full_path: String = "%s/%s" % [dir_path, file_name]
	if not FileAccess.file_exists(full_path):
		helpers.add_error(file_name, "<file>", "", "配置文件不存在: %s" % full_path)
		return null
	var file: FileAccess = FileAccess.open(full_path, FileAccess.READ)
	if file == null:
		helpers.add_error(file_name, "<file>", "", "无法打开配置文件: %s" % full_path)
		return null
	var text: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		helpers.add_error(
			file_name,
			"<json>",
			"line_%d" % json.get_error_line(),
			"JSON 解析失败: %s" % json.get_error_message()
		)
		return null
	return json.data


# 任务与详图是独立配置；仅在包含任务的目录中校验导航引用。
func _validate_quest_targets(helpers: DataValidationHelpers, dir_path: String, tables: DataTables) -> void:
	var quests: Variant = _read_json_array(helpers, dir_path, "quests.json")
	if not quests is Array:
		return
	var details: Variant = _read_json_dict(helpers, dir_path, "location_details.json")
	if not details is Dictionary:
		return
	for row: Variant in quests as Array:
		if not row is Dictionary:
			continue
		var quest: Dictionary = row as Dictionary
		var qid: String = str(quest.get("id", ""))
		var lid: String = str(quest.get("target_location_id", ""))
		var pin: String = str(quest.get("target_landmark_id", ""))
		if lid.is_empty() and pin.is_empty():
			continue
		if tables.get_location(lid) == null or not (details as Dictionary).has(lid):
			helpers.add_error("quests.json", qid, "target_location_id", "地点或详图不存在：" + lid)
			continue
		if pin.is_empty():
			continue
		var detail: Variant = details[lid]
		var pins: Variant = detail.get("landmarks", []) if detail is Dictionary else []
		var found: bool = false
		if pins is Array:
			for entry: Variant in pins as Array:
				if entry is Dictionary and str(entry.get("id", "")) == pin:
					found = true
					break
		if not found:
			helpers.add_error("quests.json", qid, "target_landmark_id", "该地点不存在地标：" + pin)
