class_name UiTexts
extends RefCounted
## 界面通用框架文案集中表（业务内容文案一律来自 data/*.json）。

const GAME_TITLE: String = "蛊途"
const SUBTITLE: String = "修仙 Roguelite · 青茅山古月山寨"
const BTN_NEW_GAME: String = "新游戏"
const BTN_CONTINUE: String = "继续"
const BTN_SETTINGS: String = "设置"
const BTN_CLOSE: String = "关闭"
const BTN_SAVE: String = "存档"
const BTN_APERTURE: String = "空窍"
const BTN_CHARACTER: String = "角色"
const BTN_ALCHEMY: String = "炼方"
const BTN_INTEL: String = "情报"
const BTN_QUESTS: String = "任务"
const BTN_TRACKED_QUEST: String = "查看任务"
const BTN_SHOW_TARGET: String = "定位目标"
const BTN_FIRST_LEG: String = "先到%s（%d天） · 共%d天"
const BTN_DIRECT: String = "启程前往（%d天）"
const ROUTE_NONE: String = "暂无已发现的路线"
const MAP_HINT: String = "点击任意地点印记，切换局部详图"
const TRACKER_TITLE: String = "★ %s\n%s"
const TRACKER_EMPTY: String = "★ 任务中心：可自由探索"
const ROUTE_NEXT: String = "下一站 %s · %d天"
const ROUTE_TOTAL: String = "%s（共%d天）"
const ROUTE_HERE: String = "已在%s · 无需赶路"
const ROUTE_OPTIONAL: String = "路线仅供参考，可直接在任务中心做出选择。"
const BTN_TITLE: String = "返回标题"
const BTN_MODE_VILLAGE: String = "古月山寨（2.5D探索）"
const BTN_MODE_STORY: String = "青茅山重生篇"
const BTN_MODE_TRIAL: String = "试炼营地 · 78蛊图鉴"
const BTN_MODE_WORLD: String = "南疆大地图模拟（任务寻路 / 炼蛊 / 轮回）"
const BTN_BACK_VILLAGE: String = "返回古月山寨"
const BTN_REBIRTH: String = "带着记忆轮回（同种子）"
const BTN_DEFEND: String = "凝神防御"
const BTN_FLEE: String = "尝试逃跑"
const BTN_CULTIVATE_1: String = "闭关 1 天"
const BTN_CULTIVATE_5: String = "闭关 5 天"
const BTN_CULTIVATE_STONE: String = "聚灵修炼 1 天"
const BTN_GATHER: String = "采集（1天）"
const BTN_EXPLORE: String = "探索（1天）"
const BTN_INTEL_ACTION: String = "打探消息（1天）"
const BTN_REST: String = "休整（1天）"
const BTN_BREAKTHROUGH: String = "尝试突破"
const BTN_STONE_ESSENCE: String = "元石回元(1石)"
const BTN_FEED_MAIN: String = "喂食主料"
const BTN_FEED_ALT: String = "喂食替代"
const BTN_REFINE: String = "炼化"
const BTN_CRAFT: String = "合炼"
const BTN_DEDUCE: String = "开始推演"
const LABEL_SEED: String = "世界种子："
const LABEL_VOLUME: String = "音量"
const LABEL_TEXT_SPEED: String = "文字速度"
const LABEL_LOG: String = "消息日志"
const LABEL_ACTIONS: String = "当前地点行动"
const LABEL_MARKET: String = "坊市交易"
const RANK_NAMES: Array[String] = ["一转", "二转", "三转"]
const SUB_STAGE_NAMES: Array[String] = ["初阶", "中阶", "高阶", "巅峰"]


## 将转数与小境界格式化为中文显示。
static func format_stage(rank: int, sub_stage: int) -> String:
	var r_text: String = RANK_NAMES[clampi(rank - 1, 0, RANK_NAMES.size() - 1)]
	var s_text: String = SUB_STAGE_NAMES[clampi(sub_stage, 0, SUB_STAGE_NAMES.size() - 1)]
	return "%s%s" % [r_text, s_text]


## 将死因/结局标识格式化为中文提示。
static func format_cause(cause: String) -> String:
	match cause:
		"lifespan_exhausted":
			return "寿元耗尽，寒毒攻心而逝"
		"combat_defeat":
			return "斗法落败，殒命当场"
		"refine_backlash":
			return "强行跨转炼化，遭蛊虫反噬身亡"
		"breakthrough_backlash":
			return "冲关失败，走火入魔"
		"explore_hazard":
			return "误触险地杀机，重伤不治"
		"ending_village_rule":
			return "通关：破局执寨（正战路线）"
		"ending_fog_escape":
			return "通关：远遁秘境（先知路线）"
		_:
			if cause.begins_with("event:"):
				return "事件遇险身亡"
			return cause if not cause.is_empty() else "本世终结"


## 路线仅累计赶路时间，不包含剧情选择、休整等额外用时。
static func format_route(route: TravelRoute, tables: DataTables, note: String = "") -> String:
	if route.stops.is_empty():
		return note if not note.is_empty() else ROUTE_NONE
	if route.stops.size() == 1:
		return ROUTE_HERE % tables.get_location(route.stops[0]).name
	var names: Array[String] = []
	for id: String in route.stops:
		names.append(tables.get_location(id).name)
	var total: String = ROUTE_TOTAL % [" → ".join(names), route.total_days]
	if route.stops.size() == 2:
		return total
	return (ROUTE_NEXT % [names[1], route.next_days]) + "\n" + total
