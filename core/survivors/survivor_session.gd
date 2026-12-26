class_name SurvivorSession
extends RefCounted
## 割草模式单局纯逻辑会话（整合血量/无敌帧/冷却/击杀/元石/结算，不依赖 Node）。

const BASE_MAX_HP: int = 100
const BASE_MAX_ESSENCE: int = 100
const BASE_MOVE_SPEED: float = 215.0
const INVULN_DURATION: float = 0.65

var chapter_id: String = "ch_qingmao"
var mode: String = "normal"
var hero_name: String = "方源"
var main_gu_id: String = "lunar_blade_gu"

var max_hp: int = BASE_MAX_HP
var hp: int = BASE_MAX_HP
var max_essence: int = BASE_MAX_ESSENCE
var essence: float = float(BASE_MAX_ESSENCE)
var move_speed: float = BASE_MOVE_SPEED
var invuln_timer: float = 0.0
var auto_aim: bool = true
var show_damage_numbers: bool = true

var kills: int = 0
var stones_earned: int = 0
var damage_dealt: int = 0
var is_finished: bool = false
var is_victory: bool = false

var spawner: WaveSpawner = WaveSpawner.new()
var progression: SurvivorProgression = SurvivorProgression.new()
var weapon_cooldowns: Dictionary = {}


## 初始化单局割草战斗状态。
func setup(
	p_chapter_id: String,
	p_mode: String,
	p_waves: Array[WaveDef],
	p_main_gu_id: String = "lunar_blade_gu",
	p_auto_aim: bool = true,
	p_show_dmg: bool = true
) -> void:
	chapter_id = p_chapter_id
	mode = p_mode
	main_gu_id = p_main_gu_id
	auto_aim = p_auto_aim
	show_damage_numbers = p_show_dmg

	var safe_main: String = "lunar_blade_gu" if p_main_gu_id == "might_white_boar" else p_main_gu_id
	progression.setup(safe_main)
	spawner.setup(p_waves, p_mode == "endless")

	max_hp = BASE_MAX_HP + int(progression.get_passive_bonuses()["max_hp_bonus"])
	hp = max_hp
	max_essence = BASE_MAX_ESSENCE
	essence = float(max_essence)
	move_speed = BASE_MOVE_SPEED
	invuln_timer = 0.0
	kills = 0
	stones_earned = 0
	damage_dealt = 0
	is_finished = false
	is_victory = false
	weapon_cooldowns.clear()
	var mains: Array[String] = progression.get_equipped_main_gu_ids()
	if not mains.is_empty():
		weapon_cooldowns[mains[0]] = 0.15


## 推进玩家无敌帧与真元自然回复。
func tick_player_timers(dt: float) -> void:
	if dt <= 0.0 or is_finished:
		return
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - dt)
	essence = minf(float(max_essence), essence + 9.0 * dt)


## 试蛊靶场专用：实时切换主攻蛊、1~4 转数以及白豕蛊被动开关。
func set_range_loadout(new_main_gu_id: String, tier_rank: int, boar_rank: int) -> void:
	var safe_main: String = "lunar_blade_gu" if new_main_gu_id == "might_white_boar" else new_main_gu_id
	main_gu_id = safe_main
	progression.gu_ranks.clear()
	progression.gu_ranks[safe_main] = clampi(tier_rank, 1, SurvivorProgression.MAX_TIER_RANK)
	if boar_rank > 0:
		progression.gu_ranks["might_white_boar"] = clampi(boar_rank, 1, SurvivorProgression.MAX_TIER_RANK)
	max_hp = BASE_MAX_HP + int(progression.get_passive_bonuses()["max_hp_bonus"])
	hp = max_hp
	weapon_cooldowns.clear()
	weapon_cooldowns[safe_main] = 0.12


## 尝试对玩家造成接触伤害；处于无敌帧、靶场模式或已结束时忽略并返回 0。
func apply_player_damage(raw_damage: int) -> int:
	if is_finished or mode == "range" or raw_damage <= 0 or invuln_timer > 0.0:
		return 0
	var dealt: int = maxi(1, raw_damage)
	hp = maxi(0, hp - dealt)
	invuln_timer = INVULN_DURATION
	if hp <= 0:
		is_finished = true
		is_victory = false
	return dealt


## 治疗玩家气血并返回实际恢复值。
func heal_player(amount: int) -> int:
	if amount <= 0 or is_finished:
		return 0
	var old_hp: int = hp
	hp = mini(max_hp, hp + amount)
	return hp - old_hp


## 记录一次敌人击杀及元石掉落。
func record_kill(stone_drop: int) -> void:
	kills += 1
	stones_earned += maxi(0, stone_drop)


## 应用升级 3 选 1 项并同步最大气血/被动加成。
func apply_level_up_choice(choice: Dictionary) -> Dictionary:
	var prev_max_hp: int = max_hp
	var res: Dictionary = progression.apply_choice(choice)
	var new_max: int = BASE_MAX_HP + int(progression.get_passive_bonuses()["max_hp_bonus"])
	if new_max > prev_max_hp:
		max_hp = new_max
		hp = mini(max_hp, hp + (new_max - prev_max_hp))
	var hr: float = float(res.get("heal_ratio", 0.0))
	if hr > 0.0:
		heal_player(int(round(float(max_hp) * hr)))
		essence = float(max_essence)
	var bonus_st: int = int(res.get("stones", 0))
	if bonus_st > 0:
		stones_earned += bonus_st
	var gid: String = str(res.get("gu_id", ""))
	if not gid.is_empty() and gid != "might_white_boar" and not weapon_cooldowns.has(gid):
		weapon_cooldowns[gid] = 0.2
	return res


## 更新所有已装备主攻蛊冷却，返回本帧准备释放的蛊虫参数列表。
func tick_weapons(dt: float, tables: DataTables) -> Array[Dictionary]:
	var ready: Array[Dictionary] = []
	if is_finished or dt <= 0.0 or tables == null:
		return ready
	var passives: Dictionary = progression.get_passive_bonuses()
	for gid: String in progression.get_equipped_main_gu_ids():
		var gdef: GuDef = tables.get_gu(gid)
		if gdef == null:
			continue
		var r: int = progression.get_gu_rank(gid)
		var stats: Dictionary = SurvivorCombatMath.compute_scaled_gu_stats(gdef, r, passives)
		var cd: float = float(weapon_cooldowns.get(gid, 0.1)) - dt
		if cd <= 0.0:
			weapon_cooldowns[gid] = float(stats["cooldown"])
			ready.append(stats)
		else:
			weapon_cooldowns[gid] = cd
	return ready


## 构建结算摘要字典。
func build_result_summary(victory: bool, chapter_reward_stones: int = 0) -> Dictionary:
	is_finished = true
	is_victory = victory
	var total_stones: int = stones_earned + (chapter_reward_stones if victory else 0)
	return {
		"victory": victory,
		"chapter_id": chapter_id,
		"mode": mode,
		"elapsed_sec": spawner.total_elapsed,
		"wave_reached": spawner.get_display_wave_number(),
		"level_reached": progression.level,
		"kills": kills,
		"damage_dealt": damage_dealt,
		"stones_earned": total_stones,
		"newly_unlocked_gu_ids": [],
	}


## 将本局结算写入 MetaProgress（永久元石、通关进度、解锁蛊虫、设置），返回结算摘要。
func settle_to_meta(
	meta: MetaProgress,
	victory: bool,
	chapter_reward_stones: int = 0,
	chapter_def: ChapterDef = null
) -> Dictionary:
	var summary: Dictionary = build_result_summary(victory, chapter_reward_stones)
	if meta != null:
		meta.add_meta_stones(int(summary["stones_earned"]))
		if mode == "endless":
			meta.record_chapter_clear(chapter_id, "endless", int(round(spawner.total_elapsed)))
		elif victory:
			meta.record_chapter_clear(chapter_id, mode)
			var unlocked: Array[String] = SurvivorRules.settle_chapter_unlocks(meta, chapter_def, mode, victory)
			summary["newly_unlocked_gu_ids"] = unlocked
		meta.settings["auto_aim"] = auto_aim
		meta.settings["show_damage_numbers"] = show_damage_numbers
	return summary
