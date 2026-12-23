class_name SaveManager
extends RefCounted
## 存档与迁移管理器（纯逻辑）：局内(run)与局外(meta)分文件存储，损坏文件安全报错。

const DEFAULT_RUN_PATH: String = "user://save_run.json"
const DEFAULT_META_PATH: String = "user://save_meta.json"
const CURRENT_SAVE_VERSION: int = 2


## 保存局内世界存档至指定路径。
static func save_run(world: WorldState, path: String = DEFAULT_RUN_PATH) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "世界状态为空"}
	var payload: Dictionary = world.to_dict()
	payload["save_version"] = CURRENT_SAVE_VERSION
	return _write_json(path, payload)


## 读取并迁移局内世界存档；文件不存在或损坏时安全返回错误，不崩溃。
static func load_run(tables: DataTables, path: String = DEFAULT_RUN_PATH) -> Dictionary:
	var raw: Dictionary = _read_json(path)
	if not bool(raw["ok"]):
		return raw
	var data: Dictionary = raw["data"] as Dictionary
	var migrated: Dictionary = migrate_run_data(data)
	if not bool(migrated["ok"]):
		return migrated
	var migrated_dict: Dictionary = migrated["data"] as Dictionary
	if not migrated_dict.has("player") or not migrated_dict.has("ctx"):
		return {"ok": false, "error": "局内存档缺少必要字段（player/ctx）"}
	var world: WorldState = WorldState.from_dict(migrated_dict, tables)
	return {"ok": true, "world": world, "error": "", "migrated_from": int(migrated["from_version"])}


## 保存局外永久进度存档至指定路径。
static func save_meta(meta: MetaProgress, path: String = DEFAULT_META_PATH) -> Dictionary:
	if meta == null:
		return {"ok": false, "error": "永久进度为空"}
	var payload: Dictionary = meta.to_dict()
	payload["save_version"] = CURRENT_SAVE_VERSION
	return _write_json(path, payload)


## 读取并迁移局外永久进度存档；损坏时安全返回错误。
static func load_meta(path: String = DEFAULT_META_PATH) -> Dictionary:
	var raw: Dictionary = _read_json(path)
	if not bool(raw["ok"]):
		return raw
	var migrated: Dictionary = migrate_meta_data(raw["data"] as Dictionary)
	if not bool(migrated["ok"]):
		return migrated
	var meta: MetaProgress = MetaProgress.from_dict(migrated["data"] as Dictionary)
	return {"ok": true, "meta": meta, "error": "", "migrated_from": int(migrated["from_version"])}


## 删除局内存档（如轮回后清理旧局）。
static func delete_run(path: String = DEFAULT_RUN_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## 检查局内存档是否存在。
static func has_run_save(path: String = DEFAULT_RUN_PATH) -> bool:
	return FileAccess.file_exists(path)


## 局内存档版本迁移框架（支持 v1 -> v2）。
static func migrate_run_data(data: Dictionary) -> Dictionary:
	var ver: int = int(data.get("save_version", 0))
	if ver <= 0:
		return {"ok": false, "error": "存档版本号无效或缺失"}
	if ver > CURRENT_SAVE_VERSION:
		return {"ok": false, "error": "存档版本(%d)高于当前支持版本(%d)" % [ver, CURRENT_SAVE_VERSION]}
	var cur: Dictionary = data.duplicate(true)
	var from_ver: int = ver
	while ver < CURRENT_SAVE_VERSION:
		if ver == 1:
			# v1 -> v2: 补齐新记录字段与情报缓存结构。
			if not cur.has("recorded_event_intel"):
				cur["recorded_event_intel"] = {}
			if not cur.has("new_intel_this_run"):
				cur["new_intel_this_run"] = []
			if not cur.has("max_rank_reached"):
				cur["max_rank_reached"] = 1
			if not cur.has("max_sub_stage_reached"):
				cur["max_sub_stage_reached"] = 0
			ver = 2
			cur["save_version"] = 2
		else:
			return {"ok": false, "error": "不支持从版本 %d 迁移" % ver}
	return {"ok": true, "data": cur, "error": "", "from_version": from_ver}


## 局外进度版本迁移框架（支持 v1 -> v2）。
static func migrate_meta_data(data: Dictionary) -> Dictionary:
	var ver: int = int(data.get("save_version", 0))
	if ver <= 0:
		return {"ok": false, "error": "永久存档版本号无效或缺失"}
	if ver > CURRENT_SAVE_VERSION:
		return {"ok": false, "error": "永久存档版本(%d)高于当前支持版本(%d)" % [ver, CURRENT_SAVE_VERSION]}
	var cur: Dictionary = data.duplicate(true)
	var from_ver: int = ver
	while ver < CURRENT_SAVE_VERSION:
		if ver == 1:
			# v1 -> v2: 补齐 endings_reached 与 unlocked_starts。
			if not cur.has("endings_reached"):
				cur["endings_reached"] = []
			if not cur.has("unlocked_starts"):
				cur["unlocked_starts"] = []
			if not cur.has("best_rank"):
				cur["best_rank"] = 1
			ver = 2
			cur["save_version"] = 2
		else:
			return {"ok": false, "error": "不支持从版本 %d 迁移" % ver}
	return {"ok": true, "data": cur, "error": "", "from_version": from_ver}


static func _write_json(path: String, payload: Dictionary) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "无法写入存档文件: %s" % path}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return {"ok": true, "error": ""}


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "存档文件不存在"}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "无法读取存档文件"}
	var text: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK or not (json.data is Dictionary):
		return {"ok": false, "error": "存档文件已损坏，无法解析"}
	return {"ok": true, "data": json.data as Dictionary, "error": ""}
