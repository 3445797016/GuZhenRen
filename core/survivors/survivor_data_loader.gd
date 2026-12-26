class_name SurvivorDataLoader
extends RefCounted
## 割草模式配置加载与跨表校验器（纯逻辑，独立于旧回合制 DataLoader）。

const DEFAULT_DATA_DIR: String = "res://data"

var enemies: Dictionary = {}
var waves: Dictionary = {}
var chapters: Dictionary = {}
var errors: Array[String] = []


## 从目录加载 enemies.json、waves.json、chapters.json 并校验引用完整性。
func load_from_dir(dir_path: String = DEFAULT_DATA_DIR, tables: DataTables = null) -> Dictionary:
	enemies.clear()
	waves.clear()
	chapters.clear()
	errors.clear()

	_load_enemies(dir_path.path_join("enemies.json"))
	_load_waves(dir_path.path_join("waves.json"))
	_load_chapters(dir_path.path_join("chapters.json"))
	_validate_cross_refs(tables)

	return {
		"ok": errors.is_empty(),
		"errors": errors.duplicate(),
		"enemies": enemies,
		"waves": waves,
		"chapters": chapters,
	}


func get_enemy(id: String) -> EnemyDef:
	return enemies.get(id, null) as EnemyDef


func get_wave(id: String) -> WaveDef:
	return waves.get(id, null) as WaveDef


func get_chapter(id: String) -> ChapterDef:
	return chapters.get(id, null) as ChapterDef


func get_sorted_chapters() -> Array[ChapterDef]:
	var out: Array[ChapterDef] = []
	for v: Variant in chapters.values():
		out.append(v as ChapterDef)
	out.sort_custom(func(a: ChapterDef, b: ChapterDef) -> bool: return a.order < b.order)
	return out


func _read_array(path: String) -> Array:
	if not FileAccess.file_exists(path):
		errors.append("[%s] 文件不存在" % path.get_file())
		return []
	var raw: String = FileAccess.get_file_as_string(path)
	var json: JSON = JSON.new()
	if json.parse(raw) != OK or not (json.data is Array):
		errors.append("[%s] JSON 解析失败或根节点非数组" % path.get_file())
		return []
	return json.data as Array


func _load_enemies(path: String) -> void:
	var rows: Array = _read_array(path)
	var fn: String = path.get_file()
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			errors.append("[%s] [%d] 条目必须是 Object" % [fn, i])
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = str(d.get("id", "")).strip_edges()
		if id.is_empty():
			errors.append("[%s] [%d].id 缺失" % [fn, i])
			continue
		if enemies.has(id):
			errors.append("[%s] %s 重复 ID" % [fn, id])
			continue
		var e: EnemyDef = EnemyDef.new()
		e.id = id
		e.name = str(d.get("name", id))
		e.glyph = str(d.get("glyph", "兽"))
		e.tier = str(d.get("tier", "normal"))
		e.max_hp = maxi(1, int(d.get("max_hp", 30)))
		e.move_speed = maxf(0.0, float(d.get("move_speed", 90.0)))
		e.contact_damage = maxi(0, int(d.get("contact_damage", 6)))
		e.xp_drop = maxi(0, int(d.get("xp_drop", 10)))
		e.stone_drop = maxi(0, int(d.get("stone_drop", 1)))
		e.radius = maxf(4.0, float(d.get("radius", 16.0)))
		e.color_hex = str(d.get("color_hex", "#C0392B"))
		e.knockback_resist = clampf(float(d.get("knockback_resist", 0.0)), 0.0, 1.0)
		e.description = str(d.get("description", ""))
		enemies[id] = e


func _load_waves(path: String) -> void:
	var rows: Array = _read_array(path)
	var fn: String = path.get_file()
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			errors.append("[%s] [%d] 条目必须是 Object" % [fn, i])
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = str(d.get("id", "")).strip_edges()
		if id.is_empty():
			errors.append("[%s] [%d].id 缺失" % [fn, i])
			continue
		if waves.has(id):
			errors.append("[%s] %s 重复 ID" % [fn, id])
			continue
		var w: WaveDef = WaveDef.new()
		w.id = id
		w.name = str(d.get("name", id))
		w.duration_sec = maxf(1.0, float(d.get("duration_sec", 30.0)))
		w.spawn_interval_sec = maxf(0.05, float(d.get("spawn_interval_sec", 1.2)))
		w.max_alive = maxi(1, int(d.get("max_alive", 40)))
		w.hp_scale = maxf(0.1, float(d.get("hp_scale", 1.0)))
		w.speed_scale = maxf(0.1, float(d.get("speed_scale", 1.0)))
		w.is_endless_loop = bool(d.get("is_endless_loop", false))
		for s_v: Variant in d.get("spawns", []) as Array:
			if s_v is Dictionary:
				var sd: Dictionary = s_v as Dictionary
				w.spawns.append({
					"enemy_id": str(sd.get("enemy_id", "")),
					"weight": maxf(0.01, float(sd.get("weight", 1.0))),
					"burst": maxi(1, int(sd.get("burst", 1))),
				})
		for gid_v: Variant in d.get("guaranteed_enemy_ids", []) as Array:
			w.guaranteed_enemy_ids.append(str(gid_v))
		waves[id] = w


func _load_chapters(path: String) -> void:
	var rows: Array = _read_array(path)
	var fn: String = path.get_file()
	for i: int in range(rows.size()):
		if not (rows[i] is Dictionary):
			errors.append("[%s] [%d] 条目必须是 Object" % [fn, i])
			continue
		var d: Dictionary = rows[i] as Dictionary
		var id: String = str(d.get("id", "")).strip_edges()
		if id.is_empty():
			errors.append("[%s] [%d].id 缺失" % [fn, i])
			continue
		if chapters.has(id):
			errors.append("[%s] %s 重复 ID" % [fn, id])
			continue
		var c: ChapterDef = ChapterDef.new()
		c.id = id
		c.order = int(d.get("order", i + 1))
		c.name = str(d.get("name", id))
		c.subtitle = str(d.get("subtitle", ""))
		c.description = str(d.get("description", ""))
		c.bg_path = str(d.get("bg_path", ""))
		c.recommended_rank = maxi(1, int(d.get("recommended_rank", 1)))
		c.unlock_chapter_id = str(d.get("unlock_chapter_id", ""))
		for v: Variant in d.get("normal_wave_ids", []) as Array:
			c.normal_wave_ids.append(str(v))
		for v: Variant in d.get("elite_wave_ids", []) as Array:
			c.elite_wave_ids.append(str(v))
		for v: Variant in d.get("endless_wave_ids", []) as Array:
			c.endless_wave_ids.append(str(v))
		c.reward_stones_normal = maxi(0, int(d.get("reward_stones_normal", 60)))
		c.reward_stones_elite = maxi(0, int(d.get("reward_stones_elite", 140)))
		for v: Variant in d.get("unlock_gu_on_clear", []) as Array:
			c.unlock_gu_on_clear.append(str(v))
		chapters[id] = c


func _validate_cross_refs(tables: DataTables) -> void:
	for wid_v: Variant in waves.keys():
		var w: WaveDef = waves[wid_v] as WaveDef
		for s: Dictionary in w.spawns:
			var eid: String = str(s["enemy_id"])
			if not enemies.has(eid):
				errors.append("[waves.json] %s.spawns 未知 enemy_id \"%s\"" % [w.id, eid])
		for geid: String in w.guaranteed_enemy_ids:
			if not enemies.has(geid):
				errors.append("[waves.json] %s.guaranteed_enemy_ids 未知 enemy_id \"%s\"" % [w.id, geid])

	for cid_v: Variant in chapters.keys():
		var c: ChapterDef = chapters[cid_v] as ChapterDef
		if not c.unlock_chapter_id.is_empty() and not chapters.has(c.unlock_chapter_id):
			errors.append("[chapters.json] %s.unlock_chapter_id 未知 chapter \"%s\"" % [c.id, c.unlock_chapter_id])
		for wid: String in c.normal_wave_ids:
			if not waves.has(wid):
				errors.append("[chapters.json] %s.normal_wave_ids 未知 wave \"%s\"" % [c.id, wid])
		for wid: String in c.elite_wave_ids:
			if not waves.has(wid):
				errors.append("[chapters.json] %s.elite_wave_ids 未知 wave \"%s\"" % [c.id, wid])
		for wid: String in c.endless_wave_ids:
			if not waves.has(wid):
				errors.append("[chapters.json] %s.endless_wave_ids 未知 wave \"%s\"" % [c.id, wid])
		if tables != null:
			for gid: String in c.unlock_gu_on_clear:
				if tables.get_gu(gid) == null:
					errors.append("[chapters.json] %s.unlock_gu_on_clear 未知 gu_id \"%s\"" % [c.id, gid])
