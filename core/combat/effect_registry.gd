class_name EffectRegistry
extends RefCounted
## 可扩展战斗效果处理器注册表（纯逻辑，数据驱动分发）。
## 新增效果类型时只需调用 register(type, handler)，无需修改战斗主循环。

var _handlers: Dictionary = {}


func _init(with_defaults: bool = true) -> void:
	if with_defaults:
		register_defaults()


## 注册或覆写一种效果处理器 Callable(effect: EffectDef, payload: Dictionary) -> Dictionary。
func register(effect_type: String, handler: Callable) -> void:
	_handlers[effect_type] = handler


## 查询是否已注册指定效果类型。
func has_handler(effect_type: String) -> bool:
	return _handlers.has(effect_type)


## 分发执行一条战斗效果，返回结构化结果字典。
func apply_effect(effect: EffectDef, payload: Dictionary) -> Dictionary:
	if not _handlers.has(effect.type):
		return {"ok": false, "value": 0, "detail": "未知效果类型: %s" % effect.type}
	var handler: Callable = _handlers[effect.type] as Callable
	return handler.call(effect, payload) as Dictionary


## 注册全部 MVP 内置效果处理器。
func register_defaults() -> void:
	register("damage", Callable(EffectRegistry, "_handle_damage"))
	register("heal", Callable(EffectRegistry, "_handle_heal"))
	register("shield", Callable(EffectRegistry, "_handle_shield"))
	register("apply_buff", Callable(EffectRegistry, "_handle_apply_buff"))
	register("drain_essence", Callable(EffectRegistry, "_handle_drain_essence"))
	register("restore_essence", Callable(EffectRegistry, "_handle_restore_essence"))
	register("dispel", Callable(EffectRegistry, "_handle_dispel"))
	register("life_steal", Callable(EffectRegistry, "_handle_life_steal"))


## 计算伤害值（与 AI 击杀预估共用同一公式；jitter_override > 0 时不消耗 RNG）。
static func calculate_damage(
	base_power: float,
	attacker: CombatantState,
	defender: CombatantState,
	dao_mult: float,
	tables: DataTables,
	rng: RngService,
	jitter_override: float = -1.0
) -> int:
	var b: BalanceDef = tables.get_balance()
	var diff: int = attacker.master.rank - defender.master.rank
	var rank_mult: float = 1.0
	if diff > 0:
		rank_mult = 1.0 + float(diff) * b.rank_diff_high_bonus
	elif diff < 0:
		rank_mult = maxf(b.rank_diff_min_mult, 1.0 + float(diff) * b.rank_diff_low_penalty)
	var raw: float = base_power * dao_mult * rank_mult
	var target_def: float = float(defender.master.get_defense(tables))
	var dealt_mult: float = attacker.master.stat_block.get_stat("damage_dealt_mult")
	var taken_mult: float = defender.master.stat_block.get_stat("damage_taken_mult")
	if defender.is_defending:
		taken_mult *= b.defend_damage_mult
	var jitter: float = jitter_override
	if jitter <= 0.0:
		jitter = rng.randf_range("combat", b.damage_jitter_min, b.damage_jitter_max)
	return maxi(1, int(floor((raw - target_def) * dealt_mult * taken_mult * jitter)))


static func _resolve_target(effect: EffectDef, payload: Dictionary) -> CombatantState:
	var default_self: bool = effect.type in ["heal", "shield", "restore_essence"]
	var target_key: String = effect.target if not effect.target.is_empty() else ("self" if default_self else "enemy")
	return payload["actor"] as CombatantState if target_key == "self" else payload["defender"] as CombatantState


static func _handle_damage(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var actor: CombatantState = payload["actor"] as CombatantState
	var target: CombatantState = _resolve_target(effect, payload)
	var ctx: SimContext = payload["ctx"] as SimContext
	var dao_mult: float = float(payload.get("dao_mult", 1.0))
	var power: float = effect.power

	if effect.params.has("consume_buff"):
		var buff_id: String = str(effect.params["consume_buff"])
		var bonus_per_stack: float = float(effect.params.get("bonus_per_stack", 0.0))
		var consumed: int = target.master.buffs.consume_buff(buff_id, ctx, target.master.is_player)
		power += float(consumed) * bonus_per_stack

	var dmg: int = calculate_damage(power, actor, target, dao_mult, ctx.tables, ctx.rng)
	var absorbed: Dictionary = target.absorb_damage(dmg, ctx)
	var hp_lost: int = int(absorbed["hp_lost"])
	var detail: String = "造成 %d 伤害（护盾吸收 %d，生命损失 %d）" % [dmg, int(absorbed["shield_absorbed"]), hp_lost]

	# 若防御方持有反弹灼烧 Buff 且攻击方为敌对目标，则回敬灼烧层数。
	if target != actor and dmg > 0 and target.master.buffs.has_buff("burn_reflect"):
		var ref_buff: BuffInstance = target.master.buffs.get_buff("burn_reflect")
		var stacks: int = maxi(1, int(ref_buff.params.get("reflect_burn_stacks", 1)))
		var burn_inst: BuffInstance = _build_buff_from_data("burn", stacks, 2, {"power_per_turn": 6.0})
		actor.master.buffs.apply_buff(burn_inst, ctx, actor.master.is_player)
		detail += "，触发反灼烧 %d 层" % stacks

	# 影殇/金罡反震：按实际生命损失反伤攻击方。
	if target != actor and hp_lost > 0 and target.master.buffs.has_buff("thorn_reflect"):
		var th_buff: BuffInstance = target.master.buffs.get_buff("thorn_reflect")
		var ratio: float = float(th_buff.params.get("reflect_ratio", 0.15))
		var recoil: int = maxi(1, int(floor(float(hp_lost) * ratio)))
		var rec_ab: Dictionary = actor.absorb_damage(recoil, ctx)
		detail += "，反震造成 %d 伤害" % int(rec_ab["hp_lost"])

	return {"ok": true, "target_id": target.master.id, "value": dmg, "detail": detail, "hp_lost": hp_lost}


static func _handle_life_steal(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var res: Dictionary = _handle_damage(effect, payload)
	var actor: CombatantState = payload["actor"] as CombatantState
	var ctx: SimContext = payload["ctx"] as SimContext
	var ratio: float = clampf(float(effect.params.get("ratio", 0.45)), 0.0, 2.0)
	var hp_lost: int = int(res.get("hp_lost", 0))
	var heal_amt: int = int(floor(float(hp_lost) * ratio))
	if heal_amt > 0 and actor.master.alive:
		var before: int = actor.master.hp
		actor.master.set_hp(before + heal_amt, ctx)
		res["detail"] = str(res["detail"]) + "，嗜血回复 %d" % (actor.master.hp - before)
	return res


static func _handle_heal(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var target: CombatantState = _resolve_target(effect, payload)
	var ctx: SimContext = payload["ctx"] as SimContext
	var dao_mult: float = float(payload.get("dao_mult", 1.0))
	var amount: int = maxi(1, int(round(effect.power * dao_mult)))
	var before: int = target.master.hp
	target.master.set_hp(before + amount, ctx)
	var actual: int = target.master.hp - before
	return {"ok": true, "target_id": target.master.id, "value": actual, "detail": "恢复 %d 生命" % actual}


static func _handle_shield(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var target: CombatantState = _resolve_target(effect, payload)
	var dao_mult: float = float(payload.get("dao_mult", 1.0))
	var amount: int = maxi(1, int(round(effect.power * dao_mult)))
	var dur: int = maxi(1, effect.duration)
	target.apply_shield(amount, dur)
	return {"ok": true, "target_id": target.master.id, "value": amount, "detail": "获得 %d 护盾（%d 回合）" % [amount, dur]}


static func _handle_apply_buff(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var target: CombatantState = _resolve_target(effect, payload)
	var ctx: SimContext = payload["ctx"] as SimContext
	var buff: BuffInstance = _build_buff_from_data(effect.buff_id, effect.stacks, maxi(1, effect.duration), effect.params)
	target.master.buffs.apply_buff(buff, ctx, target.master.is_player)
	return {
		"ok": true,
		"target_id": target.master.id,
		"value": effect.stacks,
		"detail": "施加状态 %s（%d 层，%d 回合）" % [effect.buff_id, effect.stacks, maxi(1, effect.duration)],
	}


static func _handle_drain_essence(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var actor: CombatantState = payload["actor"] as CombatantState
	var target: CombatantState = _resolve_target(effect, payload)
	var ctx: SimContext = payload["ctx"] as SimContext
	var drain_req: int = maxi(1, int(round(effect.power)))
	var drained: int = mini(target.master.essence, drain_req)
	target.master.set_essence(target.master.essence - drained, ctx)
	var ratio: float = float(effect.params.get("restore_ratio", 0.5))
	var gained: int = int(floor(float(drained) * ratio))
	if gained > 0:
		actor.master.set_essence(actor.master.essence + gained, ctx)
	return {
		"ok": true,
		"target_id": target.master.id,
		"value": drained,
		"detail": "吸取 %d 本元，自身回复 %d" % [drained, gained],
	}


static func _handle_restore_essence(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var target: CombatantState = _resolve_target(effect, payload)
	var ctx: SimContext = payload["ctx"] as SimContext
	var amount: int = maxi(1, int(round(effect.power)))
	var before: int = target.master.essence
	target.master.set_essence(before + amount, ctx)
	var gained: int = target.master.essence - before
	return {"ok": true, "target_id": target.master.id, "value": gained, "detail": "回复 %d 本元" % gained}


static func _handle_dispel(effect: EffectDef, payload: Dictionary) -> Dictionary:
	var target: CombatantState = _resolve_target(effect, payload)
	var ctx: SimContext = payload["ctx"] as SimContext
	var dispel_type: String = str(effect.params.get("dispel_type", "debuff"))
	var count: int = maxi(1, int(effect.params.get("count", 1)))
	if dispel_type == "shield":
		var cleared: int = target.clear_shield()
		return {"ok": true, "target_id": target.master.id, "value": cleared, "detail": "驱散护盾 %d 点" % cleared}
	var removed: Array[String] = target.master.buffs.dispel(dispel_type, count, ctx, target.master.is_player)
	return {"ok": true, "target_id": target.master.id, "value": removed.size(), "detail": "驱散 %s 状态 %d 个" % [dispel_type, removed.size()]}


static func _build_buff_from_data(buff_id: String, stacks: int, duration: int, params: Dictionary) -> BuffInstance:
	var tags: Array[String] = []
	var mods: Array[Modifier] = []
	var stack_rule: String = Modifier.STACK_REFRESH
	var max_stacks: int = 1
	var ppt: float = float(params.get("power_per_turn", 0.0))

	if buff_id in ["burn", "chill", "weak", "poison", "bleed", "seal"]:
		tags.append("debuff")
	else:
		tags.append("buff")
	if buff_id in ["burn", "regen", "poison", "bleed"]:
		tags.append("dot")
		stack_rule = Modifier.STACK_STACK
		max_stacks = 12 if buff_id in ["poison", "bleed"] else 9

	if params.has("speed_delta"):
		mods.append(Modifier.create("speed", Modifier.OP_FLAT, float(params["speed_delta"])))
	if params.has("defense_delta"):
		mods.append(Modifier.create("defense", Modifier.OP_FLAT, float(params["defense_delta"])))
	if params.has("damage_mult"):
		mods.append(Modifier.create("damage_dealt_mult", Modifier.OP_MULTIPLY, float(params["damage_mult"])))
	if params.has("damage_taken_mult"):
		mods.append(Modifier.create("damage_taken_mult", Modifier.OP_MULTIPLY, float(params["damage_taken_mult"])))

	return BuffInstance.create(buff_id, Modifier.DURATION_TURNS, duration, tags, stack_rule, stacks, max_stacks, ppt, mods, params)
