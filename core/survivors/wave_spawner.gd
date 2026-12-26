class_name WaveSpawner
extends RefCounted
## 割草模式波次推进与外环刷怪规划器（纯逻辑，使用 RngService 确定性随机）。

const ENDLESS_HP_STEP: float = 0.28
const ENDLESS_SPEED_STEP: float = 0.06
const ENDLESS_SPEED_CAP: float = 1.65

var waves: Array[WaveDef] = []
var is_endless: bool = false
var wave_index: int = 0
var wave_elapsed: float = 0.0
var total_elapsed: float = 0.0
var spawn_timer: float = 0.0
var loop_count: int = 0
var guaranteed_spawned_for_wave: bool = false
var all_waves_cleared: bool = false


## 配置波次列表并重置内部计时。
func setup(wave_list: Array[WaveDef], endless_mode: bool = false) -> void:
	waves = wave_list.duplicate()
	is_endless = endless_mode
	wave_index = 0
	wave_elapsed = 0.0
	total_elapsed = 0.0
	spawn_timer = 0.25
	loop_count = 0
	guaranteed_spawned_for_wave = false
	all_waves_cleared = waves.is_empty()


## 获取当前波次定义（无波次时返回 null）。
func get_current_wave() -> WaveDef:
	if waves.is_empty():
		return null
	var idx: int = clampi(wave_index, 0, waves.size() - 1)
	return waves[idx]


## 获取对外展示的波次序号（从 1 开始，无尽模式叠加轮次）。
func get_display_wave_number() -> int:
	if waves.is_empty():
		return 0
	return loop_count * waves.size() + wave_index + 1


## 获取当前波次剩余秒数。
func get_wave_time_remaining() -> float:
	var w: WaveDef = get_current_wave()
	if w == null:
		return 0.0
	return maxf(0.0, w.duration_sec - wave_elapsed)


## 推进刷怪器并返回本帧需要生成的敌人请求列表（尊重 max_alive 上限）。
func tick(
	dt: float,
	alive_count: int,
	player_pos: Vector2,
	spawn_radius_min: float,
	spawn_radius_max: float,
	rng: RngService
) -> Array[Dictionary]:
	var requests: Array[Dictionary] = []
	if all_waves_cleared or waves.is_empty() or dt <= 0.0:
		return requests

	total_elapsed += dt
	wave_elapsed += dt
	var wave: WaveDef = get_current_wave()
	var hp_mult: float = wave.hp_scale * (1.0 + float(loop_count) * ENDLESS_HP_STEP)
	var spd_mult: float = minf(ENDLESS_SPEED_CAP, wave.speed_scale * (1.0 + float(loop_count) * ENDLESS_SPEED_STEP))

	# 波次保底精英/首领只触发一次
	if not guaranteed_spawned_for_wave:
		guaranteed_spawned_for_wave = true
		for eid: String in wave.guaranteed_enemy_ids:
			if alive_count + requests.size() >= wave.max_alive:
				break
			requests.append({
				"enemy_id": eid,
				"pos": _pick_ring_pos(player_pos, spawn_radius_min, spawn_radius_max, rng),
				"hp_scale": hp_mult,
				"speed_scale": spd_mult,
				"is_guaranteed": true,
			})

	# 常规外环按间隔刷怪
	spawn_timer -= dt
	var guard: int = 0
	while spawn_timer <= 0.0 and guard < 8:
		guard += 1
		spawn_timer += wave.spawn_interval_sec
		if alive_count + requests.size() >= wave.max_alive:
			continue
		var picked: Dictionary = _pick_weighted_spawn(wave, rng)
		if picked.is_empty():
			continue
		var burst: int = maxi(1, int(picked.get("burst", 1)))
		var eid: String = str(picked.get("enemy_id", ""))
		for _i: int in range(burst):
			if alive_count + requests.size() >= wave.max_alive:
				break
			requests.append({
				"enemy_id": eid,
				"pos": _pick_ring_pos(player_pos, spawn_radius_min, spawn_radius_max, rng),
				"hp_scale": hp_mult,
				"speed_scale": spd_mult,
				"is_guaranteed": false,
			})

	# 推进波次
	if wave_elapsed >= wave.duration_sec:
		wave_elapsed -= wave.duration_sec
		guaranteed_spawned_for_wave = false
		if wave_index + 1 < waves.size():
			wave_index += 1
		elif is_endless:
			wave_index = 0
			loop_count += 1
		else:
			all_waves_cleared = true
			wave_elapsed = wave.duration_sec

	return requests


func _pick_weighted_spawn(wave: WaveDef, rng: RngService) -> Dictionary:
	if wave.spawns.is_empty():
		return {}
	var total_w: float = 0.0
	for s: Dictionary in wave.spawns:
		total_w += maxf(0.01, float(s.get("weight", 1.0)))
	var roll: float = rng.randf("survivor_spawn") * total_w
	var acc: float = 0.0
	for s: Dictionary in wave.spawns:
		acc += maxf(0.01, float(s.get("weight", 1.0)))
		if roll <= acc:
			return s
	return wave.spawns[wave.spawns.size() - 1]


func _pick_ring_pos(center: Vector2, r_min: float, r_max: float, rng: RngService) -> Vector2:
	var angle: float = rng.randf("survivor_spawn") * TAU
	var lo: float = minf(r_min, r_max)
	var hi: float = maxf(r_min, r_max)
	var dist: float = lo + (hi - lo) * rng.randf("survivor_spawn")
	return center + Vector2(cos(angle), sin(angle)) * dist
