class_name VillageSaveStore
extends RefCounted
## 古月山寨统一存档管理器：支持 3 个独立槽位（槽 1 兼容原路径）、写入前 .bak1/.bak2 滚动备份与诊断摘要。

const SLOT_FILES: Array[String] = [
	"guyue_walk_v1.json",
	"guyue_walk_slot2.json",
	"guyue_walk_slot3.json",
]
const SLOT_COUNT: int = 3
const MAX_BACKUPS: int = 2


## 返回指定槽位（0~2）的存档文件路径；传入 base_dir 便于单元测试隔离。
static func slot_path(slot: int, base_dir: String = "user://") -> String:
	var idx: int = clampi(slot, 0, SLOT_COUNT - 1)
	var clean: String = base_dir.trim_suffix("/")
	if clean == "user:":
		return "user://%s" % SLOT_FILES[idx]
	return "%s/%s" % [clean, SLOT_FILES[idx]]


## 返回指定槽位的滚动备份文件路径（index = 1 或 2）。
static func backup_path(slot: int, index: int = 1, base_dir: String = "user://") -> String:
	return "%s.bak%d" % [slot_path(slot, base_dir), clampi(index, 1, MAX_BACKUPS)]


## 判断槽位是否存在主存档文件。
static func has_save(slot: int, base_dir: String = "user://") -> bool:
	return FileAccess.file_exists(slot_path(slot, base_dir))


## 判断槽位是否存在指定序号备份。
static func has_backup(slot: int, index: int = 1, base_dir: String = "user://") -> bool:
	return FileAccess.file_exists(backup_path(slot, index, base_dir))


## 原子写入存档并在覆盖前自动将旧存档滚动备份为 .bak1 / .bak2。
static func save_atomic(slot: int, data: Dictionary, base_dir: String = "user://") -> bool:
	var target: String = slot_path(slot, base_dir)
	var tmp: String = target + ".tmp"
	var abs_target: String = ProjectSettings.globalize_path(target)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp)

	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_ok: bool = file.get_error() == OK
	file.close()
	if not write_ok:
		return false

	# 仅在主文件存在且可正常打开时滚动备份，避免用损坏空文件冲掉旧备份。
	if FileAccess.file_exists(target):
		_rotate_backups(slot, base_dir)

	return DirAccess.rename_absolute(abs_tmp, abs_target) == OK


static func _parse_save_dict(raw: String) -> Variant:
	if raw.is_empty():
		return null
	var parser: JSON = JSON.new()
	if parser.parse(raw) != OK:
		return null
	if not (parser.data is Dictionary):
		return null
	return parser.data


static func _rotate_backups(slot: int, base_dir: String) -> void:
	var primary_path: String = slot_path(slot, base_dir)
	var content: String = FileAccess.get_file_as_string(primary_path)
	if _parse_save_dict(content) == null:
		return
	for i: int in range(MAX_BACKUPS, 1, -1):
		var newer: String = ProjectSettings.globalize_path(backup_path(slot, i - 1, base_dir))
		var older: String = ProjectSettings.globalize_path(backup_path(slot, i, base_dir))
		if FileAccess.file_exists(backup_path(slot, i - 1, base_dir)):
			if FileAccess.file_exists(backup_path(slot, i, base_dir)):
				DirAccess.remove_absolute(older)
			DirAccess.rename_absolute(newer, older)
	var bak1_path: String = backup_path(slot, 1, base_dir)
	if FileAccess.file_exists(bak1_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(bak1_path))
	var bfile: FileAccess = FileAccess.open(bak1_path, FileAccess.WRITE)
	if bfile != null:
		bfile.store_string(content)
		bfile.flush()
		bfile.close()


## 读取指定槽位主存档（不自动修改磁盘）。
static func load_slot(slot: int, base_dir: String = "user://") -> Dictionary:
	var target: String = slot_path(slot, base_dir)
	if not FileAccess.file_exists(target):
		return {"ok": false, "data": null, "error": "missing"}
	var raw: String = FileAccess.get_file_as_string(target)
	var parsed: Variant = _parse_save_dict(raw)
	if parsed == null:
		return {"ok": false, "data": null, "error": "corrupt_json"}
	return {"ok": true, "data": parsed, "error": ""}


## 用指定备份文件（.bak1/.bak2）覆盖恢复主存档；失败返回 false。
static func restore_backup(slot: int, index: int = 1, base_dir: String = "user://") -> bool:
	var bak: String = backup_path(slot, index, base_dir)
	if not FileAccess.file_exists(bak):
		return false
	var raw: String = FileAccess.get_file_as_string(bak)
	if _parse_save_dict(raw) == null:
		return false
	var target: String = slot_path(slot, base_dir)
	var tmp: String = target + ".restore.tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(raw)
	file.flush()
	var ok: bool = file.get_error() == OK
	file.close()
	if not ok:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(target)) == OK


## 返回单行槽位摘要文本，用于标题页槽位选择器。
static func summarize_slot(slot: int, base_dir: String = "user://") -> String:
	if not has_save(slot, base_dir):
		return "槽 %d：空存档" % (slot + 1)
	var res: Dictionary = load_slot(slot, base_dir)
	if not bool(res.get("ok", false)):
		return "槽 %d：文件损坏%s" % [slot + 1, "（可恢复备份）" if has_backup(slot, 1, base_dir) else ""]
	var d: Dictionary = res["data"] as Dictionary
	var life: int = int(d.get("rebirth_count", 0)) + 1
	var practice_var: Variant = d.get("practice", {})
	var day: int = int((practice_var as Dictionary).get("day", 1)) if practice_var is Dictionary else 1
	var rank_n: int = int((practice_var as Dictionary).get("rank", 1)) if practice_var is Dictionary else 1
	var step_n: int = int(d.get("step", 0))
	var realm_str: String = "%d转" % rank_n if step_n >= 1 else "未开窍"
	return "槽 %d：第%d世 · 第%d日 · %s" % [slot + 1, life, day, realm_str]


## 生成供玩家一键复制的诊断信息（不含任何敏感凭证）。
static func build_diagnostic_text(slot: int, walk: VillageWalk, last_error: String = "") -> String:
	var path: String = ProjectSettings.globalize_path(slot_path(slot))
	var lines: PackedStringArray = PackedStringArray([
		"=== 《蛊途》内测诊断摘要 ===",
		"引擎版本：Godot %s" % Engine.get_version_info().get("string", "unknown"),
		"运行平台：%s" % OS.get_name(),
		"当前槽位：槽 %d (%s)" % [slot + 1, path],
		"备份存在：bak1=%s, bak2=%s" % [str(has_backup(slot, 1)), str(has_backup(slot, 2))],
	])
	if walk != null:
		lines.append("进度快照：第 %d 世 / 第 %d 日 / step=%d / hunt=%d / exam=%s / stones=%d / region=%s" % [
			walk.rebirth_count + 1,
			walk.practice.day,
			walk.step,
			walk.hunt,
			walk.exam.stage,
			walk.stones,
			walk.roads.at,
		])
	if not last_error.is_empty():
		lines.append("异常记录：%s" % last_error)
	return "\n".join(lines)
