class_name GuCodexFilter
extends RefCounted
## 蛊虫图鉴三维筛选、计数统计、解锁文案与装配校验纯逻辑（不依赖 Node 或场景树）。

const ROLE_ORDER: Array[String] = ["all", "main", "support", "passive", "special"]
const ROLE_LABELS: Dictionary = {
	"all": "全部",
	"main": "主攻蛊",
	"support": "辅助蛊",
	"passive": "被动蛊",
	"special": "特殊",
}
const CANONICAL_TAGS: Array[String] = [
	"投射", "穿透", "控制", "爆发", "传毒", "召唤", "增伤", "护盾", "回复", "回元",
]
const RANGE_TESTABLE_GU_IDS: Array[String] = [
	"lunar_blade_gu", "frost_needle", "crimson_blood_moon", "might_white_boar",
]


## 返回定位键对应的中文标签。
static func get_role_label(role_key: String) -> String:
	return str(ROLE_LABELS.get(role_key, role_key))


## 统计全部实际拥有蛊虫的流派列表，按数量降序、名称升序排列。
static func collect_path_counts(tables: DataTables) -> Array[Dictionary]:
	var counts: Dictionary = {}
	if tables == null:
		return []
	for k: Variant in tables.gu.keys():
		var g: GuDef = tables.gu[k] as GuDef
		if g == null or g.path_id.is_empty():
			continue
		counts[g.path_id] = int(counts.get(g.path_id, 0)) + 1
	var out: Array[Dictionary] = []
	for pid_v: Variant in counts.keys():
		var pid: String = str(pid_v)
		var pdef: PathDef = tables.get_path(pid)
		out.append({
			"path_id": pid,
			"name": pdef.name if pdef != null else pid,
			"count": int(counts[pid_v]),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: int = int(a["count"])
		var cb: int = int(b["count"])
		if ca != cb:
			return ca > cb
		return str(a["name"]) < str(b["name"])
	)
	return out


## 统计图鉴筛选标签及其对应蛊虫数量（保留核心标签顺序，并追加配置表里其他标签）。
static func collect_tag_counts(tables: DataTables) -> Array[Dictionary]:
	var counts: Dictionary = {}
	if tables == null:
		return []
	for k: Variant in tables.gu.keys():
		var g: GuDef = tables.gu[k] as GuDef
		if g == null:
			continue
		for t: String in g.get_effective_gallery_tags():
			counts[t] = int(counts.get(t, 0)) + 1

	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for t: String in CANONICAL_TAGS:
		seen[t] = true
		out.append({"tag": t, "count": int(counts.get(t, 0))})
	var extras: Array[String] = []
	for tv: Variant in counts.keys():
		var ts: String = str(tv)
		if not seen.has(ts):
			extras.append(ts)
	extras.sort()
	for ts: String in extras:
		out.append({"tag": ts, "count": int(counts[ts])})
	return out


## 按类型、标签、流派三维叠加筛选全部蛊虫；精配优先、已解锁优先、转数与名称次之。
static func filter_gu(
	tables: DataTables,
	meta: MetaProgress = null,
	role_filter: String = "all",
	tag_filter: String = "all",
	path_filter: String = "all",
	search_text: String = ""
) -> Array[GuDef]:
	var out: Array[GuDef] = []
	if tables == null:
		return out
	var q: String = search_text.strip_edges().to_lower()
	for k: Variant in tables.gu.keys():
		var g: GuDef = tables.gu[k] as GuDef
		if g == null:
			continue
		if role_filter != "all" and not role_filter.is_empty():
			if g.get_effective_role() != role_filter:
				continue
		if tag_filter != "all" and not tag_filter.is_empty():
			if not g.get_effective_gallery_tags().has(tag_filter):
				continue
		if path_filter != "all" and not path_filter.is_empty():
			if g.path_id != path_filter:
				continue
		if not q.is_empty():
			var pdef: PathDef = tables.get_path(g.path_id)
			var pname: String = pdef.name.to_lower() if pdef != null else ""
			if not g.name.to_lower().contains(q) and not g.id.to_lower().contains(q) and not pname.contains(q):
				continue
		out.append(g)

	out.sort_custom(func(a: GuDef, b: GuDef) -> bool:
		var ca: bool = not a.tier_stats.is_empty()
		var cb: bool = not b.tier_stats.is_empty()
		if ca != cb:
			return ca
		var ua: bool = meta != null and meta.is_gu_unlocked(a.id)
		var ub: bool = meta != null and meta.is_gu_unlocked(b.id)
		if ua != ub:
			return ua
		if a.rank != b.rank:
			return a.rank < b.rank
		return a.name < b.name
	)
	return out


## 返回该蛊虫在图鉴中的解锁状态/来源提示文本。
static func get_unlock_text(gu_def: GuDef, meta: MetaProgress, chapters: Array[ChapterDef]) -> String:
	if gu_def == null:
		return ""
	if meta != null and meta.is_gu_unlocked(gu_def.id):
		return "已解锁"
	if gu_def.is_special_dormant:
		return "特殊展示 / 轮回彩蛋（不作常规主攻蛊）"
	for ch: ChapterDef in chapters:
		if ch != null and ch.unlock_gu_on_clear.has(gu_def.id):
			return "通关 %s 解锁" % ch.name
	if not gu_def.tier_stats.is_empty():
		return "完成对应试炼或后续活动解锁"
	return "待后续章节开放（当前为图鉴预览）"


## 判断蛊虫是否允许设为默认开局主攻蛊。
static func can_equip_as_main(gu_def: GuDef, meta: MetaProgress) -> bool:
	if gu_def == null or meta == null:
		return false
	return meta.is_gu_unlocked(gu_def.id) and gu_def.get_effective_role() == "main"


## 判断蛊虫是否已在当前试蛊靶场实装可测效果。
static func can_test_in_range(gu_def: GuDef) -> bool:
	return gu_def != null and RANGE_TESTABLE_GU_IDS.has(gu_def.id)


## 推断图鉴动态演示画布的表现原型：projectile | summon | shield | heal | passive | special。
static func get_preview_archetype(gu_def: GuDef) -> String:
	if gu_def == null:
		return "projectile"
	if gu_def.is_special_dormant or gu_def.get_effective_role() == "special":
		return "special"
	var tags: Array[String] = gu_def.get_effective_gallery_tags()
	if tags.has("召唤"):
		return "summon"
	if gu_def.get_effective_role() == "passive":
		return "passive"
	if gu_def.get_effective_role() == "support":
		if tags.has("回复") and not tags.has("护盾"):
			return "heal"
		return "shield"
	return "projectile"


## 统计全部蛊虫中已解锁数量。
static func count_unlocked(tables: DataTables, meta: MetaProgress) -> int:
	if tables == null or meta == null:
		return 0
	var n: int = 0
	for k: Variant in tables.gu.keys():
		if meta.is_gu_unlocked(str(k)):
			n += 1
	return n
