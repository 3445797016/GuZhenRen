class_name SaveManager
extends RefCounted
## 存档与迁移管理器（纯逻辑）：局内(run)与局外(meta)分文件存储，损坏文件安全报错。

const DEFAULT_RUN_PATH: String = "user://save_run.json"
const DEFAULT_META_PATH: String = "user://save_meta.json"
const CURRENT_SAVE_VERSION: int = 4


## 保存局内世界存档至指定路径（战斗进行中禁存以保留战前检查点）。
static func save_run(world: WorldState, path: String = DEFAULT_RUN_PATH) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "世界状态为空"}
	if world.active_combat != null:
		return {"ok": false, "error": "战斗进行中无法存档，请先完成当前战斗"}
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


## 局内存档版本迁移框架（支持 v1 -> v2 -> v3 -> v4）。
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
		elif ver == 2:
			# v2 -> v3: 分离本世证物、承诺、剧情标记、伏击与供货账本。
			if not cur.has("run_evidence"):
				cur["run_evidence"] = {}
			if not cur.has("run_promises"):
				cur["run_promises"] = []
			if not cur.has("run_flags"):
				cur["run_flags"] = {}
			if not cur.has("active_ambushes"):
				cur["active_ambushes"] = []
			if not cur.has("supply_ledger"):
				cur["supply_ledger"] = {}
			if not cur.has("trace_tags"):
				cur["trace_tags"] = []
			if not cur.has("causal_log"):
				cur["causal_log"] = []
			if not cur.has("eligible_endings"):
				cur["eligible_endings"] = []
			if not cur.has("prev_life_boss_gu_ids"):
				cur["prev_life_boss_gu_ids"] = []
			ver = 3
			cur["save_version"] = 3
		elif ver == 3:
			# v3 -> v4: 割草模式转型兼容，旧回合制 run 存档结构保持不变仅升版本号并预留模式字段。
			if not cur.has("survivor_mode"):
				cur["survivor_mode"] = ""
			ver = 4
			cur["save_version"] = 4
		else:
			return {"ok": false, "error": "不支持从版本 %d 迁移" % ver}
	return {"ok": true, "data": cur, "error": "", "from_version": from_ver}


## 局外进度版本迁移框架（支持 v1 -> v2 -> v3 -> v4）。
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
		elif ver == 2:
			# v2 -> v3: 增加前世记忆卡与出身资质记录（保留已有秘地、炼方与 NPC 记忆）。
			if not cur.has("memory_cards"):
				cur["memory_cards"] = []
			if not cur.has("last_talent_id"):
				cur["last_talent_id"] = ""
			ver = 3
			cur["save_version"] = 3
		elif ver == 3:
			# v3 -> v4: 补齐割草模式永久解锁蛊、默认主攻蛊、永久元石、章节进度与设置。
			if not cur.has("unlocked_gu_ids"):
				cur["unlocked_gu_ids"] = MetaProgress.DEFAULT_UNLOCKED_GU_IDS.duplicate()
			if not cur.has("default_main_gu_id") or str(cur["default_main_gu_id"]).is_empty():
				cur["default_main_gu_id"] = MetaProgress.DEFAULT_MAIN_GU_ID
			if not cur.has("meta_stones"):
				cur["meta_stones"] = 0
			if not cur.has("chapter_progress"):
				cur["chapter_progress"] = {}
			if not cur.has("settings") or not (cur["settings"] is Dictionary):
				cur["settings"] = MetaProgress.DEFAULT_SETTINGS.duplicate(true)
			ver = 4
			cur["save_version"] = 4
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
