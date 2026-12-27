class_name VillageStory
extends RefCounted
## 统一剧情与前世记忆数据服务（纯逻辑）：直接读取 data/qingmao.json 与 data/reborn_origin.json。

const STORY_FILE: String = "res://data/qingmao.json"
const ORIGIN_FILE: String = "res://data/reborn_origin.json"

## 山寨关键节点 -> 青茅山重生篇核心剧情页序列（复用全部原画与推演抉择）。
const MILESTONE_ORDER: Array[String] = [
	"prologue",
	"step_2",
	"step_4",
	"step_7",
	"step_8",
	"passed",
]

const MILESTONE_PAGES: Dictionary = {
	"prologue": {
		"label": "序幕 · 春雨重生",
		"pages": ["rain"],
	},
	"step_2": {
		"label": "开窍大典 · 丙等四成四",
		"pages": ["river", "talent"],
	},
	"step_4": {
		"label": "舅父家 · 两百块元石",
		"pages": ["offer"],
	},
	"step_7": {
		"label": "瀑后石缝 · 花酒影壁",
		"pages": ["cave", "spoils"],
	},
	"step_8": {
		"label": "客栈闭关 · 春秋蝉苏醒",
		"pages": ["struggle", "cicada"],
	},
	"passed": {
		"label": "演武场 · 双刃断颈夺魁",
		"pages": ["canon"],
	},
}

var _story_data: Dictionary = {}
var _origin_data: Dictionary = {}


func _init() -> void:
	var raw_story: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_FILE))
	if raw_story is Dictionary:
		_story_data = raw_story as Dictionary
	var raw_origin: Variant = JSON.parse_string(FileAccess.get_file_as_string(ORIGIN_FILE))
	if raw_origin is Dictionary:
		_origin_data = raw_origin as Dictionary


## 根据山寨推进后的状态判断本次新触发的剧情里程碑（已看过的不会重复弹出）。
func detect_new_milestone(prev_step: int, prev_passed: bool, walk: VillageWalk) -> String:
	if walk == null:
		return ""
	if not prev_passed and walk.passed() and not walk.seen_stories.has("passed"):
		return "passed"
	if walk.step > prev_step:
		var key: String = "step_%d" % walk.step
		if MILESTONE_PAGES.has(key) and not walk.seen_stories.has(key):
			return key
	return ""


## 返回某里程碑对应的剧情页列表（每页包含 id、art、area、title、body、hint、choices、fail）。
func get_milestone_pages(milestone_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not MILESTONE_PAGES.has(milestone_id):
		return out
	var pages_map: Dictionary = _story_data.get("pages", {}) as Dictionary
	var ids: Array = (MILESTONE_PAGES[milestone_id] as Dictionary).get("pages", []) as Array
	for raw_id: Variant in ids:
		var pid: String = str(raw_id)
		var entry: Dictionary = get_page(pid)
		if not entry.is_empty():
			out.append(entry)
	return out


## 读取单页青茅山剧情（用于分支推演失败页如 house/second/flee 回看）。
func get_page(page_id: String) -> Dictionary:
	var pages_map: Dictionary = _story_data.get("pages", {}) as Dictionary
	if not pages_map.has(page_id):
		return {}
	var raw: Dictionary = (pages_map[page_id] as Dictionary).duplicate(true)
	raw["id"] = page_id
	return raw


## 标记里程碑已阅并同步写入 VillageWalk.seen_stories。
func mark_seen(walk: VillageWalk, milestone_id: String) -> void:
	if walk == null or milestone_id.is_empty():
		return
	if not walk.seen_stories.has(milestone_id):
		walk.seen_stories.append(milestone_id)


## 返回可供「前世卷宗」回放的全部剧情章节及其解锁状态。
func list_milestones(walk: VillageWalk) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mid: String in MILESTONE_ORDER:
		var meta_info: Dictionary = MILESTONE_PAGES[mid] as Dictionary
		var unlocked: bool = mid == "prologue" or (walk != null and walk.seen_stories.has(mid))
		out.append({
			"id": mid,
			"label": str(meta_info.get("label", mid)),
			"unlocked": unlocked,
		})
	return out


## 返回前世六转血道蛊仙五百年记忆典藏标题与概述。
func get_origin_header() -> Dictionary:
	return {
		"title": str(_origin_data.get("origin_title", "前世六转血道蛊仙")),
		"summary": str(_origin_data.get("origin_summary", "")),
		"prev_life_rank": int(_origin_data.get("prev_life_rank", 6)),
	}


## 返回前世记忆五大典藏库（情报库/技术库/理论库/心性库）。
func get_knowledge_archive() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var raw: Variant = _origin_data.get("knowledge_archive", [])
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## 返回前世关键记忆卡列表。
func get_memory_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var raw: Variant = _origin_data.get("memory_cards", [])
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out
