extends Node
## 全局运行时状态单例：持有当前模拟上下文与玩家实体，并将 SimContext 信号桥接至 EventBus。

var world_seed: int = 0
var is_run_active: bool = false
var sim_context: SimContext = null
var player: GuMaster = null


## 初始化一局新运行态（使用全局 Rng 与 DataDB 配置表，并完成信号桥接）。
func start_new_run(seed_value: int, player_name: String = "", forced_talent_id: String = "") -> void:
	world_seed = seed_value
	Rng.reseed(seed_value)
	sim_context = SimContext.new(DataDB.get_tables(), Rng.get_service())
	_connect_signals(sim_context)
	var talent_id: String = forced_talent_id
	if talent_id.is_empty():
		talent_id = GuMaster.roll_talent_id(DataDB.get_tables(), Rng.get_service())
	player = GuMaster.create_new("player", player_name, talent_id, DataDB.get_tables(), true)
	is_run_active = true


## 重置运行时壳状态到初始值。
func reset_shell() -> void:
	world_seed = 0
	is_run_active = false
	sim_context = null
	player = null


func _connect_signals(ctx: SimContext) -> void:
	ctx.day_advanced.connect(func(d: int, m: int, y: int) -> void: EventBus.day_advanced.emit(d, m, y))
	ctx.lifespan_changed.connect(func(r: int) -> void: EventBus.lifespan_changed.emit(r))
	ctx.essence_changed.connect(func(c: int, mv: int) -> void: EventBus.essence_changed.emit(c, mv))
	ctx.hp_changed.connect(func(c: int, mv: int) -> void: EventBus.hp_changed.emit(c, mv))
	ctx.spirit_stones_changed.connect(func(a: int) -> void: EventBus.spirit_stones_changed.emit(a))
	ctx.reputation_changed.connect(func(v: int) -> void: EventBus.reputation_changed.emit(v))
	ctx.rank_up.connect(func(nr: int, ns: int) -> void: EventBus.rank_up.emit(nr, ns))
	ctx.cultivation_failed.connect(func(reason: String) -> void: EventBus.cultivation_failed.emit(reason))
	ctx.dao_mark_changed.connect(func(pid: String, tot: int) -> void: EventBus.dao_mark_changed.emit(pid, tot))
	ctx.gu_acquired.connect(func(uid: String, gid: String) -> void: EventBus.gu_acquired.emit(uid, gid))
	ctx.gu_refined.connect(func(uid: String, gid: String) -> void: EventBus.gu_refined.emit(uid, gid))
	ctx.gu_fed.connect(func(uid: String, sat: int) -> void: EventBus.gu_fed.emit(uid, sat))
	ctx.gu_starving.connect(func(uid: String, days: int) -> void: EventBus.gu_starving.emit(uid, days))
	ctx.gu_starved.connect(func(uid: String, gid: String) -> void: EventBus.gu_starved.emit(uid, gid))
	ctx.buff_applied.connect(func(tid: String, bid: String) -> void: EventBus.buff_applied.emit(tid, bid))
	ctx.buff_expired.connect(func(tid: String, bid: String) -> void: EventBus.buff_expired.emit(tid, bid))
	ctx.stats_dirty.connect(func(tid: String) -> void: EventBus.stats_dirty.emit(tid))
	ctx.combat_started.connect(func(eid: String) -> void: EventBus.combat_started.emit(eid))
	ctx.combat_log_added.connect(func(entry: Dictionary) -> void: EventBus.combat_log_added.emit(entry))
	ctx.combat_ended.connect(func(vic: bool, eid: String) -> void: EventBus.combat_ended.emit(vic, eid))
	ctx.recipe_learned.connect(func(rid: String) -> void: EventBus.recipe_learned.emit(rid))
	ctx.recipe_attempted.connect(func(rid: String, ok: bool) -> void: EventBus.recipe_attempted.emit(rid, ok))
