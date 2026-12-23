class_name CombatSession
extends RefCounted
## 回合制战斗会话（纯逻辑，确定性可复现，结构化战斗日志）。

var player_state: CombatantState = null
var enemy_state: CombatantState = null
var ctx: SimContext = null
var effect_registry: EffectRegistry = null
var allow_flee: bool = true
var combat_mode: String = "lethal"
var enemy_npc_id: String = ""
var pending_event_id: String = ""
var pending_choice_id: String = ""
var on_win_outcomes: Dictionary = {}
var on_lose_outcomes: Dictionary = {}
var on_flee_outcomes: Dictionary = {}
var diff_banner: String = ""
var is_non_canon: bool = false

var _turn_number: int = 1
var _first_actor_id: String = ""
var _current_actor_id: String = ""
var _outcome: String = ""
var _log: Array[Dictionary] = []
var _damage_dealt_by: Dictionary = {}
var _no_progress_turns: int = 0
var _advancing_enemy: bool = false
var _spar_pre_hp: Dictionary = {}
var _spar_pre_ess: Dictionary = {}


## 启动一场回合制战斗并完成先手判定（支持 lethal / spar 模式）。
func start(
	p_player: GuMaster,
	p_enemy: GuMaster,
	p_ctx: SimContext,
	p_allow_flee: bool = true,
	p_registry: EffectRegistry = null,
	p_mode: String = "lethal",
	p_enemy_npc_id: String = "",
	auto_advance_enemy: bool = false
) -> void:
	player_state = CombatantState.new(p_player)
	enemy_state = CombatantState.new(p_enemy)
	combat_mode = p_mode if p_mode in ["lethal", "spar"] else "lethal"
	enemy_npc_id = p_enemy_npc_id if not p_enemy_npc_id.is_empty() else p_enemy.id
	var is_spar: bool = combat_mode == "spar"
	player_state.non_lethal = is_spar
	enemy_state.non_lethal = is_spar
	_spar_pre_hp = {p_player.id: p_player.hp, p_enemy.id: p_enemy.hp}
	_spar_pre_ess = {p_player.id: p_player.essence, p_enemy.id: p_enemy.essence}
	_damage_dealt_by = {p_player.id: 0, p_enemy.id: 0}
	_no_progress_turns = 0
	_advancing_enemy = false

	ctx = p_ctx
	allow_flee = p_allow_flee
	effect_registry = p_registry if p_registry != null else EffectRegistry.new(true)
	_log.clear()
	_outcome = ""
	_turn_number = 1

	var jitter: int = ctx.tables.get_balance().init_random_jitter
	var p_speed: int = p_player.get_speed(ctx.tables) + ctx.rng.randi_range("combat", -jitter, jitter)
	var e_speed: int = p_enemy.get_speed(ctx.tables) + ctx.rng.randi_range("combat", -jitter, jitter)
	_first_actor_id = p_player.id if p_speed >= e_speed else p_enemy.id
	_current_actor_id = _first_actor_id

	ctx.combat_started.emit(enemy_npc_id)
	var mode_tag: String = "（切磋点到为止）" if is_spar else ""
	_append_log("system", _first_actor_id, "initiative", combat_mode, "先手判定: %s (%d vs %d)%s" % [_first_actor_id, p_speed, e_speed, mode_tag], 0)
	if not diff_banner.is_empty():
		_append_log("system", enemy_npc_id, "diff_notice", "", diff_banner, 0)
	if auto_advance_enemy:
		advance_to_player_or_end()


## 自动推进敌方回合直到轮到玩家或战斗结束（防重入保护）。
func advance_to_player_or_end() -> void:
	if _advancing_enemy:
		return
	_advancing_enemy = true
	var guard: int = 0
	while not is_finished() and _current_actor_id != player_state.master.id and guard < 6:
		guard += 1
		var res: Dictionary = run_enemy_turn()
		if not bool(res.get("ok", false)):
			break
	_advancing_enemy = false


## 返回战斗是否已结束。
func is_finished() -> bool:
	return not _outcome.is_empty()


## 返回战斗结局（"" / "player_win" / "enemy_win" / "fled"）。
func get_outcome() -> String:
	return _outcome


## 返回当前行动方角色 ID。
func get_current_actor_id() -> String:
	return _current_actor_id


## 返回当前回合数。
func get_turn_number() -> int:
	return _turn_number


## 返回双方本场累计造成的有效生命伤害。
func get_damage_dealt(actor_id: String) -> int:
	return int(_damage_dealt_by.get(actor_id, 0))


## 返回结构化战斗日志副本。
func get_log() -> Array[Dictionary]:
	return _log.duplicate(true)


## 执行当前行动方的一步指令（use_gu / use_combo / defend / struggle / flee）。
func execute_action(actor_id: String, action: Dictionary) -> Dictionary:
	if is_finished():
		return {"ok": false, "reason": "战斗已结束"}
	if actor_id != _current_actor_id:
		return {"ok": false, "reason": "并非当前行动方"}

	var actor: CombatantState = _state_for(actor_id)
	var defender: CombatantState = _opponent_of(actor_id)
	actor.is_defending = false
	var def_hp_before: int = defender.master.hp
	var def_sh_before: int = defender.shield
	var act_hp_before: int = actor.master.hp
	var act_sh_before: int = actor.shield

	var action_type: String = str(action.get("type", ""))
	var res: Dictionary = {"ok": false, "reason": "未知战斗指令"}
	match action_type:
		"use_gu":
			res = _exec_use_gu(actor, defender, str(action.get("gu_uid", "")))
		"use_combo":
			var raw_uids: Variant = action.get("assigned_uids", [])
			var uids: Array[String] = []
			if raw_uids is Array:
				for u: Variant in (raw_uids as Array):
					uids.append(str(u))
			res = _exec_use_combo(actor, defender, str(action.get("combo_id", "")), uids)
		"defend":
			res = _exec_defend(actor)
		"struggle":
			res = _exec_struggle(actor, defender)
		"flee":
			res = _exec_flee(actor, defender)

	if not bool(res["ok"]):
		return res

	var hp_dmg: int = maxi(0, def_hp_before - defender.master.hp)
	if hp_dmg > 0:
		_damage_dealt_by[actor_id] = int(_damage_dealt_by.get(actor_id, 0)) + hp_dmg
	var changed: bool = hp_dmg > 0 or defender.shield != def_sh_before or actor.master.hp != act_hp_before or actor.shield != act_sh_before
	if changed or action_type == "flee":
		_no_progress_turns = 0
	else:
		_no_progress_turns += 1

	if _check_and_finish():
		return res
	_advance_turn()
	return res


## 由敌方 AI 自动决策并执行当前敌方回合。
func run_enemy_turn() -> Dictionary:
	if is_finished() or _current_actor_id != enemy_state.master.id:
		return {"ok": false, "reason": "当前不是敌方回合"}
	var action: Dictionary = CombatAI.choose_action(enemy_state, player_state, ctx.tables)
	return execute_action(enemy_state.master.id, action)


func _exec_use_gu(actor: CombatantState, defender: CombatantState, gu_uid: String) -> Dictionary:
	var inst: GuInstance = actor.master.get_gu_by_uid(gu_uid)
	if inst == null or not inst.alive or not inst.is_refined():
		return {"ok": false, "reason": "蛊不可用"}
	var gu_def: GuDef = ctx.tables.get_gu(inst.gu_id)
	if gu_def == null:
		return {"ok": false, "reason": "蛊配置缺失"}
	if inst.is_dormant_special or gu_def.is_special_dormant:
		return {"ok": false, "reason": "沉睡奇蛊不可主动催动"}
	if gu_def.is_legend_archive:
		return {"ok": false, "reason": "图鉴奇蛊不可主动催动"}
	var cost: int = ComboMatcher.calc_gu_essence_cost(actor.master, gu_def, ctx.tables)
	if cost < 0:
		return {"ok": false, "reason": "转数相差悬殊"}
	if actor.master.essence < cost:
		return {"ok": false, "reason": "本元不足"}

	actor.master.set_essence(actor.master.essence - cost, ctx)
	var used_uids: Array[String] = [gu_uid]
	actor.consume_combat_satiety(used_uids, ctx.tables)

	var dao_mult: float = actor.master.get_dao_mult(gu_def.path_id, ctx.tables)
	for eff: EffectDef in gu_def.effects:
		var eff_mult: float = dao_mult if eff.path.is_empty() else actor.master.get_dao_mult(eff.path, ctx.tables)
		var out: Dictionary = effect_registry.apply_effect(eff, {
			"actor": actor,
			"defender": defender,
			"ctx": ctx,
			"dao_mult": eff_mult,
		})
		_append_log(actor.master.id, str(out.get("target_id", defender.master.id)), "use_gu", gu_def.id, str(out.get("detail", "")), int(out.get("value", 0)))
	return {"ok": true, "reason": "", "cost": cost}


func _exec_use_combo(
	actor: CombatantState,
	defender: CombatantState,
	combo_id: String,
	assigned_uids: Array[String]
) -> Dictionary:
	var combo: ComboDef = ctx.tables.get_combo(combo_id)
	if combo == null:
		return {"ok": false, "reason": "合击不存在"}
	var final_uids: Array[String] = assigned_uids
	if final_uids.is_empty():
		var candidates: Array[GuInstance] = ComboMatcher.get_eligible_gu(actor.master, ctx.tables)
		final_uids = ComboMatcher.match_combo(combo, candidates, ctx.tables)
	if final_uids.size() != combo.slots.size():
		return {"ok": false, "reason": "合击槽位不满足"}

	var seen: Dictionary = {}
	for uid: String in final_uids:
		if seen.has(uid):
			return {"ok": false, "reason": "同一只蛊不能同时占据两个槽位"}
		seen[uid] = true
		var inst: GuInstance = actor.master.get_gu_by_uid(uid)
		if inst == null or not inst.alive or not inst.is_refined() or inst.is_dormant_special:
			return {"ok": false, "reason": "合击包含不可用蛊"}

	var cost: int = ComboMatcher.calc_combo_essence_cost(actor.master, combo, final_uids, ctx.tables)
	if cost < 0:
		return {"ok": false, "reason": "转数相差悬殊"}
	if actor.master.essence < cost:
		return {"ok": false, "reason": "本元不足"}

	actor.master.set_essence(actor.master.essence - cost, ctx)
	actor.consume_combat_satiety(final_uids, ctx.tables)

	var dao_mult: float = actor.master.get_combo_dao_mult(combo, ctx.tables)
	for eff: EffectDef in combo.effects:
		var eff_mult: float = dao_mult if eff.path.is_empty() else actor.master.get_dao_mult(eff.path, ctx.tables)
		var out: Dictionary = effect_registry.apply_effect(eff, {
			"actor": actor,
			"defender": defender,
			"ctx": ctx,
			"dao_mult": eff_mult,
		})
		_append_log(actor.master.id, str(out.get("target_id", defender.master.id)), "use_combo", combo.id, str(out.get("detail", "")), int(out.get("value", 0)))
	return {"ok": true, "reason": "", "cost": cost}


func _exec_defend(actor: CombatantState) -> Dictionary:
	actor.is_defending = true
	var b: BalanceDef = ctx.tables.get_balance()
	var restore: int = int(floor(float(actor.master.get_max_essence(ctx.tables)) * b.defend_essence_restore_ratio))
	var before: int = actor.master.essence
	if restore > 0:
		actor.master.set_essence(before + restore, ctx)
	var gained: int = actor.master.essence - before
	_append_log(actor.master.id, actor.master.id, "defend", "", "凝神防御（减伤且回复 %d 本元）" % gained, gained)
	return {"ok": true, "reason": "", "essence_restored": gained}


func _exec_struggle(actor: CombatantState, defender: CombatantState) -> Dictionary:
	var b: BalanceDef = ctx.tables.get_balance()
	var raw_power: float = float(b.struggle_base_damage + actor.master.rank * b.struggle_rank_bonus)
	var dmg: int = maxi(2, EffectRegistry.calculate_damage(raw_power, actor, defender, 1.0, ctx.tables, ctx.rng))
	var ab: Dictionary = defender.absorb_damage(dmg, ctx)
	_append_log(actor.master.id, defender.master.id, "struggle", "", "撞肩猛撞，造成 %d 伤害（生命损失 %d）" % [dmg, int(ab["hp_lost"])], dmg)
	return {"ok": true, "reason": "", "damage": dmg, "hp_lost": int(ab["hp_lost"])}


func _exec_flee(actor: CombatantState, defender: CombatantState) -> Dictionary:
	if not allow_flee:
		return {"ok": false, "reason": "此战禁止逃跑"}
	var b: BalanceDef = ctx.tables.get_balance()
	var diff: int = actor.master.get_speed(ctx.tables) - defender.master.get_speed(ctx.tables)
	var rate: float = clampf(b.flee_base_rate + float(diff) * b.flee_speed_factor, b.flee_rate_min, b.flee_rate_max)
	if ctx.rng.chance("combat", rate):
		_finish_with_outcome("fled", "成功脱战逃跑", 1)
		return {"ok": true, "reason": "", "fled": true}
	_append_log(actor.master.id, actor.master.id, "flee", "", "逃跑失败", 0)
	return {"ok": true, "reason": "", "fled": false}


func _advance_turn() -> void:
	var next_actor: CombatantState = _opponent_of(_current_actor_id)
	_current_actor_id = next_actor.master.id
	if _current_actor_id == _first_actor_id:
		_turn_number += 1

	# 新行动方回合初结算护盾倒计时、持续伤害/再生与按回合 Buff 到期。
	if next_actor.tick_shield_turn():
		_append_log(next_actor.master.id, next_actor.master.id, "shield_expire", "", "护盾消散", 0)
	for buff: BuffInstance in next_actor.master.buffs.get_all_buffs():
		if buff.duration_type != Modifier.DURATION_TURNS or buff.power_per_turn <= 0.0:
			continue
		if not buff.has_tag("dot"):
			continue
		var amount: int = int(round(buff.power_per_turn * float(buff.stacks)))
		if buff.has_tag("debuff"):
			var dot_actor_id: String = _opponent_of(next_actor.master.id).master.id
			var lost: int = 0
			if bool(buff.params.get("ignores_shield", false)):
				var target_hp: int = next_actor.master.hp - amount
				if next_actor.non_lethal and target_hp < 1:
					lost = maxi(0, next_actor.master.hp - 1)
					target_hp = 1
				else:
					lost = mini(next_actor.master.hp, amount)
				next_actor.master.set_hp(target_hp, ctx, "combat_defeat")
			else:
				var ab: Dictionary = next_actor.absorb_damage(amount, ctx)
				lost = int(ab["hp_lost"])
			if lost > 0:
				_damage_dealt_by[dot_actor_id] = int(_damage_dealt_by.get(dot_actor_id, 0)) + lost
			_append_log("dot", next_actor.master.id, "buff_tick", buff.id, "持续效果 %s 造成 %d 伤害（生命损失 %d）" % [buff.id, amount, lost], amount)
		else:
			var before: int = next_actor.master.hp
			next_actor.master.set_hp(before + amount, ctx)
			_append_log("hot", next_actor.master.id, "buff_tick", buff.id, "持续效果 %s 回复 %d 生命" % [buff.id, next_actor.master.hp - before], next_actor.master.hp - before)
	next_actor.master.buffs.tick_turns(ctx, next_actor.master.is_player)
	_check_and_finish()


func _check_and_finish() -> bool:
	if not _outcome.is_empty():
		return true
	var b: BalanceDef = ctx.tables.get_balance()
	if combat_mode == "spar":
		if enemy_state.master.hp <= 1:
			_finish_with_outcome("player_win", "切磋点到为止，你赢下此局！", 1)
			return true
		if player_state.master.hp <= 1:
			_finish_with_outcome("enemy_win", "切磋点到为止，对方略胜一筹。", 0)
			return true
		if _turn_number > b.spar_turn_limit:
			var p_dmg: int = get_damage_dealt(player_state.master.id)
			var e_dmg: int = get_damage_dealt(enemy_state.master.id)
			var win: bool = p_dmg >= e_dmg
			_finish_with_outcome("player_win" if win else "enemy_win", "满 %d 回合裁定（有效伤害 %d vs %d）：%s" % [b.spar_turn_limit, p_dmg, e_dmg, "你胜出" if win else "对方胜出"], 1 if win else 0)
			return true
		return false

	if not enemy_state.master.alive or enemy_state.master.hp <= 0:
		enemy_state.master.alive = false
		_finish_with_outcome("player_win", "玩家胜出", 1)
		return true
	if not player_state.master.alive or player_state.master.hp <= 0:
		player_state.master.alive = false
		_finish_with_outcome("enemy_win", "玩家战败", 0)
		return true
	if _no_progress_turns >= b.stalemate_turn_limit:
		# 死斗长时间无实质进展时强行突围结束，避免无限防御死循环。
		player_state.master.set_hp(maxi(1, player_state.master.hp - 6), ctx, "combat_stalemate")
		_finish_with_outcome("fled", "久战难分，双方耗竭，你负伤突围（-6 生命）", 0)
		return true
	return false


func _finish_with_outcome(out: String, msg: String, val: int) -> void:
	_outcome = out
	if combat_mode == "spar":
		# 切磋结束确保双方保持存活（并还原非正式试战状态）。
		player_state.master.alive = true
		enemy_state.master.alive = true
		if is_non_canon:
			player_state.master.set_hp(int(_spar_pre_hp.get(player_state.master.id, player_state.master.hp)), ctx)
			player_state.master.set_essence(int(_spar_pre_ess.get(player_state.master.id, player_state.master.essence)), ctx)
			enemy_state.master.set_hp_capped(int(_spar_pre_hp.get(enemy_state.master.id, enemy_state.master.hp)), ctx.tables, null)
			enemy_state.master.set_essence_capped(int(_spar_pre_ess.get(enemy_state.master.id, enemy_state.master.essence)), ctx.tables, null)
		else:
			player_state.master.set_hp(maxi(1, player_state.master.hp), ctx)
			enemy_state.master.set_hp_capped(maxi(1, enemy_state.master.hp), ctx.tables, null)
	_append_log("system", enemy_npc_id, "combat_end", out, msg, val)
	ctx.combat_ended.emit(out == "player_win", enemy_npc_id)


func _state_for(actor_id: String) -> CombatantState:
	return player_state if actor_id == player_state.master.id else enemy_state


func _opponent_of(actor_id: String) -> CombatantState:
	return enemy_state if actor_id == player_state.master.id else player_state


func _append_log(
	actor_id: String,
	target_id: String,
	action: String,
	ref_id: String,
	detail: String,
	value: int
) -> void:
	var entry: Dictionary = {
		"turn": _turn_number,
		"actor_id": actor_id,
		"target_id": target_id,
		"action": action,
		"ref_id": ref_id,
		"detail": detail,
		"value": value,
	}
	_log.append(entry)
	ctx.combat_log_added.emit(entry.duplicate(true))
