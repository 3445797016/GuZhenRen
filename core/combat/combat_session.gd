class_name CombatSession
extends RefCounted
## 回合制战斗会话（纯逻辑，确定性可复现，结构化战斗日志）。

var player_state: CombatantState = null
var enemy_state: CombatantState = null
var ctx: SimContext = null
var effect_registry: EffectRegistry = null
var allow_flee: bool = true

var _turn_number: int = 1
var _first_actor_id: String = ""
var _current_actor_id: String = ""
var _outcome: String = ""
var _log: Array[Dictionary] = []


## 启动一场回合制战斗并完成先手判定。
func start(
	p_player: GuMaster,
	p_enemy: GuMaster,
	p_ctx: SimContext,
	p_allow_flee: bool = true,
	p_registry: EffectRegistry = null
) -> void:
	player_state = CombatantState.new(p_player)
	enemy_state = CombatantState.new(p_enemy)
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

	ctx.combat_started.emit(p_enemy.id)
	_append_log("system", _first_actor_id, "initiative", "", "先手判定: %s (%d vs %d)" % [_first_actor_id, p_speed, e_speed], 0)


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


## 返回结构化战斗日志副本。
func get_log() -> Array[Dictionary]:
	return _log.duplicate(true)


## 执行当前行动方的一步指令（use_gu / use_combo / defend / flee）。
func execute_action(actor_id: String, action: Dictionary) -> Dictionary:
	if is_finished():
		return {"ok": false, "reason": "战斗已结束"}
	if actor_id != _current_actor_id:
		return {"ok": false, "reason": "并非当前行动方"}

	var actor: CombatantState = _state_for(actor_id)
	var defender: CombatantState = _opponent_of(actor_id)
	actor.is_defending = false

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
		"flee":
			res = _exec_flee(actor, defender)

	if not bool(res["ok"]):
		return res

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
		if inst == null or not inst.alive or not inst.is_refined():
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


func _exec_flee(actor: CombatantState, defender: CombatantState) -> Dictionary:
	if not allow_flee:
		return {"ok": false, "reason": "此战禁止逃跑"}
	var b: BalanceDef = ctx.tables.get_balance()
	var diff: int = actor.master.get_speed(ctx.tables) - defender.master.get_speed(ctx.tables)
	var rate: float = clampf(b.flee_base_rate + float(diff) * b.flee_speed_factor, b.flee_rate_min, b.flee_rate_max)
	if ctx.rng.chance("combat", rate):
		_outcome = "fled"
		_append_log(actor.master.id, actor.master.id, "flee", "", "成功脱战逃跑", 1)
		ctx.combat_ended.emit(false, enemy_state.master.id)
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
			var ab: Dictionary = next_actor.absorb_damage(amount, ctx)
			_append_log("dot", next_actor.master.id, "buff_tick", buff.id, "持续效果 %s 造成 %d 伤害（生命损失 %d）" % [buff.id, amount, int(ab["hp_lost"])], amount)
		else:
			var before: int = next_actor.master.hp
			next_actor.master.set_hp(before + amount, ctx)
			_append_log("hot", next_actor.master.id, "buff_tick", buff.id, "持续效果 %s 回复 %d 生命" % [buff.id, next_actor.master.hp - before], next_actor.master.hp - before)
	next_actor.master.buffs.tick_turns(ctx, next_actor.master.is_player)
	_check_and_finish()


func _check_and_finish() -> bool:
	if not _outcome.is_empty():
		return true
	if not enemy_state.master.alive or enemy_state.master.hp <= 0:
		enemy_state.master.alive = false
		_outcome = "player_win"
		_append_log("system", enemy_state.master.id, "combat_end", "player_win", "玩家胜出", 1)
		ctx.combat_ended.emit(true, enemy_state.master.id)
		return true
	if not player_state.master.alive or player_state.master.hp <= 0:
		player_state.master.alive = false
		_outcome = "enemy_win"
		_append_log("system", player_state.master.id, "combat_end", "enemy_win", "玩家战败", 0)
		ctx.combat_ended.emit(false, enemy_state.master.id)
		return true
	return false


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
