class_name RangeTargetController
extends RefCounted
## 试蛊靶场木桩与移动练习怪控制器（从 SurvivorBattle 抽离以控制单文件长度）。

var dummy_node: BattleEnemyNode = null
var moving_mobs_enabled: bool = false
var _orbit_angle: float = 0.0
var _dummy_pos: Vector2 = Vector2(210.0, 0.0)


func reset() -> void:
	dummy_node = null
	moving_mobs_enabled = false
	_orbit_angle = 0.0


## 在玩家前方生成高血量不死木桩。
func setup_dummy(pool: ObjectPool, sdata: SurvivorDataLoader, pos: Vector2 = Vector2(210.0, 0.0)) -> void:
	_dummy_pos = pos
	if pool == null or sdata == null:
		return
	var dummy_def: EnemyDef = sdata.get_enemy("enemy_target_dummy")
	if dummy_def == null:
		return
	var node: BattleEnemyNode = pool.acquire() as BattleEnemyNode
	if node != null:
		node.setup(dummy_def, pos, 1.0, 0.0)
		dummy_node = node


## 开启或关闭环绕木桩的 3 只练习怪（contact_damage = 0，不攻击玩家）。
func set_moving_mobs(enabled: bool, pool: ObjectPool, sdata: SurvivorDataLoader) -> void:
	moving_mobs_enabled = enabled
	if pool == null:
		return
	for n: Node in pool.get_active_items():
		var e: BattleEnemyNode = n as BattleEnemyNode
		if e != null and e != dummy_node:
			pool.release(e)
	if enabled:
		_spawn_practice_mobs(pool, sdata)


## 维护木桩血量与练习怪环绕轨迹。
func tick(dt: float, pool: ObjectPool, sdata: SurvivorDataLoader) -> void:
	if dummy_node != null and dummy_node.hp < 500000:
		dummy_node.hp = dummy_node.max_hp
	if not moving_mobs_enabled or pool == null:
		return
	_orbit_angle += dt * 0.9
	var center: Vector2 = dummy_node.position if dummy_node != null else _dummy_pos
	var mob_idx: int = 0
	for n: Node in pool.get_active_items():
		var e: BattleEnemyNode = n as BattleEnemyNode
		if e == null or not e.alive or e == dummy_node:
			continue
		var target_pos: Vector2 = center + Vector2(
			cos(_orbit_angle + float(mob_idx) * 2.1),
			sin(_orbit_angle + float(mob_idx) * 2.1)
		) * 115.0
		e.position = e.position.lerp(target_pos, minf(1.0, dt * 3.5))
		mob_idx += 1
	if mob_idx == 0:
		_spawn_practice_mobs(pool, sdata)


func _spawn_practice_mobs(pool: ObjectPool, sdata: SurvivorDataLoader) -> void:
	if sdata == null:
		return
	var wolf_def: EnemyDef = sdata.get_enemy("enemy_wild_wolf")
	var boar_def: EnemyDef = sdata.get_enemy("enemy_mountain_boar")
	var center: Vector2 = dummy_node.position if dummy_node != null else _dummy_pos
	for i: int in range(3):
		var ed: EnemyDef = boar_def if i == 2 else wolf_def
		if ed == null:
			continue
		var mob: BattleEnemyNode = pool.acquire() as BattleEnemyNode
		if mob != null:
			var ang: float = float(i) * TAU / 3.0
			mob.setup(ed, center + Vector2(cos(ang), sin(ang)) * 115.0, 3.0, 0.65)
			mob.contact_damage = 0
