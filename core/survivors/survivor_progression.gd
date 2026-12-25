class_name SurvivorProgression
extends RefCounted
## 割草模式局内等级、经验曲线、已装备蛊转数与升级 3 选 1 强化池（纯逻辑）。

const MVP_GU_POOL: Array[String] = [
	"lunar_blade_gu",
	"frost_needle",
	"crimson_blood_moon",
	"might_white_boar",
]
const MAX_TIER_RANK: int = 4

var level: int = 1
var xp: int = 0
var xp_to_next: int = 35
var gu_ranks: Dictionary = {} # gu_id -> tier_rank (1..4)
var pending_level_ups: int = 0
var bonus_stones_picked: int = 0


## 初始化局内开局主攻蛊（默认 1 转）。
func setup(start_main_gu_id: String = "lunar_blade_gu") -> void:
	level = 1
	xp = 0
	xp_to_next = calc_xp_to_next(1)
	pending_level_ups = 0
	bonus_stones_picked = 0
	gu_ranks.clear()
	var gid: String = start_main_gu_id if MVP_GU_POOL.has(start_main_gu_id) else "lunar_blade_gu"
	gu_ranks[gid] = 1


## 经验曲线：随着等级平滑递增。
static func calc_xp_to_next(lv: int) -> int:
	var n: int = maxi(1, lv)
	return 35 + (n - 1) * 28 + (n - 1) * (n - 1) * 4


## 增加经验并返回本次触发的升级次数。
func gain_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	xp += amount
	var gained: int = 0
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = calc_xp_to_next(level)
		pending_level_ups += 1
		gained += 1
	return gained


## 获取某只蛊在当前局内的转数（0 表示未装配）。
func get_gu_rank(gu_id: String) -> int:
	return int(gu_ranks.get(gu_id, 0))


## 获取所有已装配的主攻蛊 ID（保持固定顺序）。
func get_equipped_main_gu_ids() -> Array[String]:
	var out: Array[String] = []
	for gid: String in MVP_GU_POOL:
		if gid != "might_white_boar" and get_gu_rank(gid) > 0:
			out.append(gid)
	return out


## 计算被动蛊虫（白豕蛊）带来的全局数值加成。
func get_passive_bonuses() -> Dictionary:
	var boar_rank: int = get_gu_rank("might_white_boar")
	var dmg_bonus: float = 0.0
	var hp_bonus: int = 0
	var kb_mult: float = 1.0
	match boar_rank:
		1:
			dmg_bonus = 0.12
			hp_bonus = 15
		2:
			dmg_bonus = 0.24
			hp_bonus = 35
		3:
			dmg_bonus = 0.38
			hp_bonus = 60
		4:
			dmg_bonus = 0.55
			hp_bonus = 90
			kb_mult = 1.40
	return {
		"damage_mult": 1.0 + dmg_bonus,
		"max_hp_bonus": hp_bonus,
		"cooldown_mult": 1.0,
		"knockback_mult": kb_mult,
	}


## 从 4 只 MVP 蛊中抽取最多 count 个不重复的升级/获取选项；全满转后补元石/回血选项。
func roll_level_up_choices(tables: DataTables, rng: RngService, count: int = 3) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	for gid: String in MVP_GU_POOL:
		var cur_r: int = get_gu_rank(gid)
		if cur_r >= MAX_TIER_RANK:
			continue
		var gdef: GuDef = tables.get_gu(gid) if tables != null else null
		var next_r: int = cur_r + 1
		var name_str: String = gdef.name if gdef != null else gid
		var note_str: String = ""
		if gdef != null:
			note_str = str(gdef.get_tier_stat(next_r).get("note", ""))
		candidates.append({
			"kind": "gu_upgrade" if cur_r > 0 else "gu_acquire",
			"gu_id": gid,
			"name": name_str,
			"from_rank": cur_r,
			"to_rank": next_r,
			"role": gdef.get_effective_role() if gdef != null else "main",
			"desc": note_str if not note_str.is_empty() else ("%d转强化" % next_r),
		})

	# 使用确定性洗牌
	rng.shuffle_array("survivor_levelup", candidates)
	var picked: Array[Dictionary] = []
	for c: Dictionary in candidates:
		if picked.size() >= count:
			break
		picked.append(c)

	# 兜底：若可选蛊不足 3 项，补充气血恢复 / 灵石奖励
	if picked.size() < count:
		picked.append({
			"kind": "heal",
			"gu_id": "",
			"name": "元泉疗伤",
			"from_rank": 0,
			"to_rank": 0,
			"role": "support",
			"desc": "立即恢复 45% 最大气血并补满真元",
		})
	if picked.size() < count:
		picked.append({
			"kind": "stones",
			"gu_id": "",
			"name": "拾取元石",
			"from_rank": 0,
			"to_rank": 0,
			"role": "passive",
			"desc": "本局额外获得 25 枚元石",
		})
	return picked


## 应用玩家在升级弹窗中选中的强化项，返回变化摘要。
func apply_choice(choice: Dictionary) -> Dictionary:
	if pending_level_ups > 0:
		pending_level_ups -= 1
	var kind: String = str(choice.get("kind", ""))
	if kind == "gu_acquire" or kind == "gu_upgrade":
		var gid: String = str(choice.get("gu_id", ""))
		var next_r: int = clampi(int(choice.get("to_rank", 1)), 1, MAX_TIER_RANK)
		gu_ranks[gid] = next_r
		return {"kind": kind, "gu_id": gid, "rank": next_r, "heal_ratio": 0.0, "stones": 0}
	if kind == "heal":
		return {"kind": "heal", "gu_id": "", "rank": 0, "heal_ratio": 0.45, "stones": 0}
	if kind == "stones":
		bonus_stones_picked += 25
		return {"kind": "stones", "gu_id": "", "rank": 0, "heal_ratio": 0.0, "stones": 25}
	return {"kind": "none", "gu_id": "", "rank": 0, "heal_ratio": 0.0, "stones": 0}
