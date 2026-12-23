extends Node
## 配置数据库单例：封装 DataLoader 与 DataTables，提供类型化查询接口。

const DEFAULT_DATA_DIR: String = "res://data"

var _loader: DataLoader = DataLoader.new()
var _tables: DataTables = DataTables.new()
var _loaded: bool = false
var _last_errors: Array[String] = []


func _ready() -> void:
	load_from_dir(DEFAULT_DATA_DIR)


## 从指定目录加载并校验全部配置表；失败时收集全部错误并经 EventBus 通知。
func load_from_dir(dir_path: String = DEFAULT_DATA_DIR) -> bool:
	var result: DataLoader.LoadResult = _loader.load_from_dir(dir_path)
	_tables = result.tables
	_last_errors = result.errors.duplicate()
	_loaded = result.ok
	if not result.ok:
		for err_msg: String in _last_errors:
			push_error(err_msg)
		EventBus.data_validation_failed.emit(_last_errors.duplicate())
	return _loaded


## 返回配置数据是否已成功通过校验并加载。
func is_loaded() -> bool:
	return _loaded


## 返回最近一次加载产生的全部错误消息。
func get_last_errors() -> Array[String]:
	return _last_errors.duplicate()


## 返回底层 DataTables 容器，便于传入纯逻辑模拟对象。
func get_tables() -> DataTables:
	return _tables


## 清空已加载的配置数据与错误列表。
func clear() -> void:
	_tables = DataTables.new()
	_last_errors.clear()
	_loaded = false


## 按 id 查询流派定义（避免与 Node.get_path 冲突，命名为 get_path_def）。
func get_path_def(id: String) -> PathDef:
	return _tables.get_path(id)


## 按 id 查询资质定义。
func get_talent(id: String) -> TalentDef:
	return _tables.get_talent(id)


## 按 id 查询物品定义。
func get_item(id: String) -> ItemDef:
	return _tables.get_item(id)


## 按 id 查询蛊定义。
func get_gu(id: String) -> GuDef:
	return _tables.get_gu(id)


## 按 id 查询合击定义。
func get_combo(id: String) -> ComboDef:
	return _tables.get_combo(id)


## 按 id 查询炼方定义。
func get_recipe(id: String) -> RecipeDef:
	return _tables.get_recipe(id)


## 按 id 查询地点定义。
func get_location(id: String) -> LocationDef:
	return _tables.get_location(id)


## 按 id 查询 NPC 定义。
func get_npc(id: String) -> NpcDef:
	return _tables.get_npc(id)


## 按 id 查询事件定义。
func get_event(id: String) -> EventDef:
	return _tables.get_event(id)


## 返回全局数值系数定义。
func get_balance() -> BalanceDef:
	return _tables.get_balance()


## 返回全部流派定义（按 id 排序）。
func get_all_paths() -> Array[PathDef]:
	return _tables.get_all_paths()


## 返回全部资质定义（按 id 排序）。
func get_all_talents() -> Array[TalentDef]:
	return _tables.get_all_talents()


## 返回全部物品定义（按 id 排序）。
func get_all_items() -> Array[ItemDef]:
	return _tables.get_all_items()


## 返回全部蛊定义（按 id 排序）。
func get_all_gu() -> Array[GuDef]:
	return _tables.get_all_gu()


## 返回全部合击定义（按 id 排序）。
func get_all_combos() -> Array[ComboDef]:
	return _tables.get_all_combos()


## 返回全部炼方定义（按 id 排序）。
func get_all_recipes() -> Array[RecipeDef]:
	return _tables.get_all_recipes()


## 返回全部地点定义（按 id 排序）。
func get_all_locations() -> Array[LocationDef]:
	return _tables.get_all_locations()


## 返回全部 NPC 定义（按 id 排序）。
func get_all_npcs() -> Array[NpcDef]:
	return _tables.get_all_npcs()


## 返回全部事件定义（按 id 排序）。
func get_all_events() -> Array[EventDef]:
	return _tables.get_all_events()
