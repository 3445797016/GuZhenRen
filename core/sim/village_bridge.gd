class_name VillageBridge
extends RefCounted
## 统一玩法桥接器（纯逻辑）：将古月山寨养成存档与 3D 兽潮/靶场实时战斗无缝双向打通。

const VILLAGE_SCENE_PATH: String = "res://scenes/village/guyue.tscn"

## GuPractice 蛊虫 ID 到 3D 兽潮/靶场蛊虫 ID 的映射。
const PRACTICE_TO_SURVIVOR_GU: Dictionary = {
	"moon_01": "lunar_blade_gu",
	"bleed_01": "crimson_blood_moon",
	"frost_01": "frost_needle",
	"frost_03": "frost_needle",
	"frost_05": "frost_needle",
	"moon_chill": "frost_needle",
	"ice_knife": "frost_needle",
	"ice_crystal": "frost_needle",
	"strength_07": "might_white_boar",
	"wine_01": "edict_brew_grub",
	"rewind_01": "chronicle_cicada",
}

const MAIN_COMBAT_GU_IDS: Array[String] = [
	"lunar_blade_gu",
	"frost_needle",
	"crimson_blood_moon",
]

## 本次运行是否已离开统一标题页（从兽潮/靶场返回山寨时不再重弹标题页）。
var session_started: bool = false
## 待写入山寨存档的最近一次兽潮/靶场结算结果。
var pending_battle_reward: Dictionary = {}


## 根据当前山寨空窍已炼蛊虫，同步解锁状态至 MetaProgress，返回推荐出战主攻蛊 ID。
static func sync_practice_to_meta(practice: GuPractice, meta: MetaProgress) -> String:
	if meta != null and practice != null:
		for pid: String in PRACTICE_TO_SURVIVOR_GU:
			if practice.count(pid) > 0:
				var sid: String = str(PRACTICE_TO_SURVIVOR_GU[pid])
				meta.unlock_gu(sid)
	var chosen: String = preferred_main_gu(practice, meta)
	if meta != null and MAIN_COMBAT_GU_IDS.has(chosen) and meta.is_gu_unlocked(chosen):
		meta.default_main_gu_id = chosen
	return chosen


## 优先取玩家在空窍主栏（0~2）已装配的对应攻击蛊，否则沿用 MetaProgress 默认主攻蛊。
static func preferred_main_gu(practice: GuPractice, meta: MetaProgress) -> String:
	if practice != null:
		for raw_slot: Variant in practice.slots:
			var pid: String = str(raw_slot)
			if pid.is_empty() or practice.count(pid) <= 0:
				continue
			var mapped: String = str(PRACTICE_TO_SURVIVOR_GU.get(pid, ""))
			if MAIN_COMBAT_GU_IDS.has(mapped):
				return mapped
	if meta != null and not meta.default_main_gu_id.is_empty():
		return meta.default_main_gu_id
	return MetaProgress.DEFAULT_MAIN_GU_ID


## 暂存 3D 兽潮/靶场结束后的结算数据，待回到古月山寨时统一入账。
func record_battle_result(summary: Dictionary, mode: String, chapter_id: String) -> void:
	if mode == "range":
		pending_battle_reward = {
			"mode": "range",
			"chapter_id": chapter_id,
			"victory": false,
			"stones_earned": 0,
			"kills": int(summary.get("kills", 0)),
			"elapsed_sec": int(summary.get("elapsed_sec", 0)),
			"newly_unlocked": [],
		}
		return
	var unlocked: Array[String] = []
	var raw_unlocked: Variant = summary.get("newly_unlocked", [])
	if raw_unlocked is Array:
		for item: Variant in raw_unlocked:
			unlocked.append(str(item))
	pending_battle_reward = {
		"mode": mode,
		"chapter_id": chapter_id,
		"victory": bool(summary.get("victory", false)),
		"stones_earned": maxi(0, int(summary.get("stones_earned", 0))),
		"kills": maxi(0, int(summary.get("kills", 0))),
		"elapsed_sec": maxi(0, int(summary.get("elapsed_sec", 0))),
		"newly_unlocked": unlocked,
	}


## 将待领取的兽潮战果入账到山寨存档（共享元石与突破胜绩），返回提示文本。
func consume_battle_reward(walk: VillageWalk) -> String:
	if pending_battle_reward.is_empty() or walk == null:
		return ""
	var data: Dictionary = pending_battle_reward.duplicate(true)
	pending_battle_reward.clear()
	var mode: String = str(data.get("mode", "normal"))
	if mode == "range":
		return "已从试蛊靶场返回演武场"
	var stones_gain: int = int(data.get("stones_earned", 0))
	var victory: bool = bool(data.get("victory", false))
	var kills: int = int(data.get("kills", 0))
	var elapsed: int = int(data.get("elapsed_sec", 0))
	if stones_gain > 0:
		walk.stones += stones_gain
	var win_added: bool = false
	if (mode in ["normal", "elite"] and victory) or (mode == "endless" and elapsed >= 60):
		walk.practice.wins += 1
		walk.practice.total += 1
		win_added = true
	var parts: Array[String] = []
	if stones_gain > 0:
		parts.append("元石 +%d" % stones_gain)
	if win_added:
		parts.append("实战胜绩 +1")
	if kills > 0:
		parts.append("击杀 %d" % kills)
	var prefix: String = "出寨兽潮凯旋" if victory else ("无尽历练归来" if mode == "endless" else "出寨历练归来")
	if parts.is_empty():
		return prefix
	return "%s：%s" % [prefix, "，".join(parts)]


## 是否仍有待领取的结算战果。
func has_pending_reward() -> bool:
	return not pending_battle_reward.is_empty()


## 重置桥接状态（用于开新世或测试清理）。
func reset() -> void:
	session_started = false
	pending_battle_reward.clear()
