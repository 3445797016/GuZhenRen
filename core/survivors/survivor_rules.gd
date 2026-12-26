class_name SurvivorRules
extends RefCounted
## 割草模式章节解锁、精英倍率、无尽选蛊校验、通关解锁与刷怪安全外环规则（纯逻辑）。

const VIEWPORT_HALF_SIZE: Vector2 = Vector2(640.0, 360.0)
## 1280x720 半对角线约 734.3 px，取 750~860 px 确保怪物从可视区外自然走入。
const SPAWN_RADIUS_MIN: float = 750.0
const SPAWN_RADIUS_MAX: float = 860.0

const ELITE_HP_MULT: float = 1.45
const ELITE_SPEED_MULT: float = 1.12
const ELITE_INTERVAL_MULT: float = 0.78
const ELITE_MAX_ALIVE_BONUS: int = 10

const ENDLESS_CANDIDATE_GU_IDS: Array[String] = [
	"lunar_blade_gu",
	"frost_needle",
	"crimson_blood_moon",
	"ember_spark",
	"bone_spear_gu",
	"enslave_hound_tame",
]


## 判断某章节是否已解锁（无前置章节，或前置章节已完成普通/精英试炼）。
static func is_chapter_unlocked(chapter: ChapterDef, meta: MetaProgress) -> bool:
	if chapter == null:
		return false
	if chapter.unlock_chapter_id.is_empty():
		return true
	if meta == null:
		return false
	var prog: Dictionary = meta.get_chapter_progress(chapter.unlock_chapter_id)
	return bool(prog.get("normal_cleared", false)) or bool(prog.get("elite_cleared", false))


## 按模式复制波次列表并应用精英试炼缩放（不修改缓存中的原 WaveDef）。
static func build_mode_waves(base_waves: Array[WaveDef], mode: String) -> Array[WaveDef]:
	var out: Array[WaveDef] = []
	var is_elite: bool = mode == "elite"
	for src: WaveDef in base_waves:
		if src == null:
			continue
		var w: WaveDef = WaveDef.new()
		w.id = src.id
		w.name = src.name
		w.duration_sec = src.duration_sec
		w.spawn_interval_sec = maxf(0.18, src.spawn_interval_sec * (ELITE_INTERVAL_MULT if is_elite else 1.0))
		w.max_alive = src.max_alive + (ELITE_MAX_ALIVE_BONUS if is_elite else 0)
		w.hp_scale = src.hp_scale * (ELITE_HP_MULT if is_elite else 1.0)
		w.speed_scale = src.speed_scale * (ELITE_SPEED_MULT if is_elite else 1.0)
		w.is_endless_loop = src.is_endless_loop
		w.spawns = src.spawns.duplicate(true)
		w.guaranteed_enemy_ids = src.guaranteed_enemy_ids.duplicate()
		out.append(w)
	return out


## 校验某只蛊是否可作为无尽生存开局主攻蛊。
static func can_select_endless_gu(gu_id: String, meta: MetaProgress, tables: DataTables) -> bool:
	if meta == null or not meta.is_gu_unlocked(gu_id):
		return false
	if tables == null:
		return gu_id != "might_white_boar"
	var gdef: GuDef = tables.get_gu(gu_id)
	return gdef != null and gdef.get_effective_role() == "main"


## 获取指定蛊虫的解锁条件提示文本。
static func get_gu_unlock_hint(gu_id: String, chapters: Array[ChapterDef]) -> String:
	for ch: ChapterDef in chapters:
		if ch != null and ch.unlock_gu_on_clear.has(gu_id):
			return "通关 %s 解锁" % ch.name
	return "完成高阶试炼或图鉴收集解锁"


## 在通关时将章节对应的 unlock_gu_on_clear 写入 MetaProgress，返回本次新解锁的 ID 列表。
static func settle_chapter_unlocks(meta: MetaProgress, chapter: ChapterDef, mode: String, victory: bool) -> Array[String]:
	var newly_unlocked: Array[String] = []
	if meta == null or chapter == null or not victory:
		return newly_unlocked
	if mode != "normal" and mode != "elite":
		return newly_unlocked
	for gid: String in chapter.unlock_gu_on_clear:
		if meta.unlock_gu(gid):
			newly_unlocked.append(gid)
	return newly_unlocked


## 判断某个坐标是否严格落在以 center 为中心、half_size 为半宽半高的视野矩形外侧。
static func is_outside_viewport_rect(pos: Vector2, center: Vector2, half_size: Vector2 = VIEWPORT_HALF_SIZE) -> bool:
	return absf(pos.x - center.x) > half_size.x or absf(pos.y - center.y) > half_size.y
