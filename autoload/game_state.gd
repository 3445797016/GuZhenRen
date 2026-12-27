extends Node
## 全局运行时状态单例：管理 WorldState、MetaProgress、存读档、轮回并桥接 SimContext 信号至 EventBus。

const HERO_NAME: String = "方源"

var world_seed: int = 0
var is_run_active: bool = false
var sim_context: SimContext = null
var player: GuMaster = null
var world: WorldState = null
var meta: MetaProgress = MetaProgress.new()
var last_rebirth_summary: Dictionary = {}

## 割草模式状态机与独立配置加载器（Phase 1 预留接入，不影响现有主场景）。
var survivor_flow: SurvivorFlow = SurvivorFlow.new()
var survivor_data: SurvivorDataLoader = SurvivorDataLoader.new()
## 统一山寨桥接器：协调统一标题页状态、兽潮/靶场奖励回流与跨场景返回。
var village_bridge: VillageBridge = VillageBridge.new()

## 用户设置（音量、文字速度与内测模式）。
var master_volume: float = 0.8
var text_speed: float = 1.0
var beta_mode: bool = true


func _ready() -> void:
	load_meta_or_default()
	load_survivor_data()


## 加载割草模式敌人、波次与章节配置表。
func load_survivor_data(dir_path: String = SurvivorDataLoader.DEFAULT_DATA_DIR) -> Dictionary:
	return survivor_data.load_from_dir(dir_path, DataDB.get_tables())


## 从磁盘读取局外永久进度，不存在或损坏时使用空进度。
func load_meta_or_default() -> void:
	var res: Dictionary = SaveManager.load_meta()
	if bool(res["ok"]):
		meta = res["meta"] as MetaProgress
	else:
		meta = MetaProgress.new()


## 开始全新游戏（可指定世界种子；留空则由时间/默认固定种子生成）。
func start_new_game(seed_value: int = 20261223, player_name: String = "", forced_talent_id: String = "") -> void:
	meta = MetaProgress.new()
	world = WorldState.create_new(seed_value, DataDB.get_tables(), player_name, forced_talent_id, [], beta_mode)
	if beta_mode:
		OriginService.apply_to_run(meta, world)
	SaveManager.save_meta(meta)
	_bind_world(world)
	SaveManager.save_run(world)


## 开启阶段③ D135「药庐失窃→商路改签→炉心蝉断粮」试玩起点。
func start_demo_d135(seed_value: int = 20261223) -> void:
	world = WorldState.create_demo_d135(seed_value, DataDB.get_tables(), meta.get_known_recipes(), beta_mode)
	if beta_mode and meta.origin_title.is_empty():
		OriginService.apply_to_run(meta, world)
		SaveManager.save_meta(meta)
	_bind_world(world)
	SaveManager.save_run(world)


## 兼容阶段 3 旧测试入口：仅初始化玩家与 SimContext。
func start_new_run(seed_value: int, player_name: String = "", forced_talent_id: String = "") -> void:
	world = WorldState.create_new(seed_value, DataDB.get_tables(), player_name, forced_talent_id, [], beta_mode)
	_bind_world(world)


## 读取已保存的局内世界存档。
func continue_game() -> Dictionary:
	var res: Dictionary = SaveManager.load_run(DataDB.get_tables())
	if not bool(res["ok"]):
		return res
	world = res["world"] as WorldState
	beta_mode = world.beta_mode
	if world.beta_mode and (meta.origin_title.is_empty() or meta.knowledge_archive.is_empty() or meta.get_known_recipes().size() < 10):
		OriginService.apply_to_run(meta, world)
		SaveManager.save_meta(meta)
	_bind_world(world)
	return {"ok": true, "error": ""}


## 保存当前局内与局外进度。
func save_game() -> Dictionary:
	if world == null:
		return {"ok": false, "error": "当前无进行中的对局"}
	var r1: Dictionary = SaveManager.save_run(world)
	var r2: Dictionary = SaveManager.save_meta(meta)
	if not bool(r1["ok"]):
		return r1
	return r2


## 判断是否存在可继续的局内存档。
func has_saved_run() -> bool:
	return SaveManager.has_run_save()


## 结算本世并写入永久情报，准备进入轮回结算界面。
func settle_rebirth(cause: String) -> Dictionary:
	if world == null:
		return {}
	last_rebirth_summary = RebirthService.settle_run(world, meta, cause)
	SaveManager.save_meta(meta)
	SaveManager.delete_run()
	return last_rebirth_summary


## 按同一世界种子开启下一世（携带全部永久情报）。
func begin_next_life(player_name: String = "", forced_talent_id: String = "") -> void:
	var seed_val: int = world.world_seed if world != null else world_seed
	world = RebirthService.start_next_life(seed_val, meta, DataDB.get_tables(), player_name, forced_talent_id, beta_mode)
	_bind_world(world)
	SaveManager.save_run(world)


## 重置运行时壳状态到初始值。
func reset_shell() -> void:
	world_seed = 0
	is_run_active = false
	sim_context = null
	player = null
	world = null


func _bind_world(w: WorldState) -> void:
	world_seed = w.world_seed
	sim_context = w.ctx
	player = w.player
	is_run_active = true
	_connect_signals(w.ctx)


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
	ctx.location_changed.connect(func(lid: String) -> void: EventBus.location_changed.emit(lid))
	ctx.event_triggered.connect(func(eid: String) -> void: EventBus.event_triggered.emit(eid))
	ctx.npc_relation_changed.connect(func(nid: String, a: int, t: int, g: int) -> void: EventBus.npc_relation_changed.emit(nid, a, t, g))
	ctx.npc_betrayed.connect(func(nid: String, act: String) -> void: EventBus.npc_betrayed.emit(nid, act))
	ctx.intel_unlocked.connect(func(it: String, iid: String) -> void: EventBus.intel_unlocked.emit(it, iid))
	ctx.rebirth_triggered.connect(func(c: String, cnt: int) -> void: EventBus.rebirth_triggered.emit(c, cnt))
	ctx.victory_reached.connect(func(eid: String) -> void: EventBus.victory_reached.emit(eid))
	ctx.log_message.connect(func(txt: String, lv: String) -> void: EventBus.log_message.emit(txt, lv))
