class_name SurvivorCombatMath
extends RefCounted
## 割草模式纯数学与数值计算工具（分离斥力、自动索敌、击退、蛊虫参数加成）。


## 计算某个敌人与其他敌人之间的软性分离斥力向量（避免怪堆完全叠成一个点）。
static func compute_separation(
	self_index: int,
	self_pos: Vector2,
	self_radius: float,
	positions: Array[Vector2],
	radii: Array[float],
	strength: float = 135.0
) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	var count: int = mini(positions.size(), radii.size())
	for i: int in range(count):
		if i == self_index:
			continue
		var diff: Vector2 = self_pos - positions[i]
		var min_dist: float = self_radius + radii[i]
		var dist_sq: float = diff.length_squared()
		if dist_sq >= min_dist * min_dist:
			continue
		if dist_sq < 0.0001:
			# 完全重合时按索引给出稳定确定方向推开
			var ang: float = float((self_index + i + 1) % 8) * (TAU / 8.0)
			push += Vector2(cos(ang), sin(ang)) * strength
		else:
			var dist: float = sqrt(dist_sq)
			var ratio: float = (min_dist - dist) / maxf(1.0, min_dist)
			push += (diff / dist) * (ratio * strength)
	return push


## 在射程内查找最近敌人的单位方向向量；无目标时返回 fallback_dir。
static func find_nearest_enemy_dir(
	origin: Vector2,
	positions: Array[Vector2],
	max_range: float,
	fallback_dir: Vector2 = Vector2.RIGHT
) -> Vector2:
	var best_dist_sq: float = max_range * max_range
	var best_dir: Vector2 = fallback_dir.normalized() if fallback_dir.length_squared() > 0.0001 else Vector2.RIGHT
	var found: bool = false
	for p: Vector2 in positions:
		var diff: Vector2 = p - origin
		var d2: float = diff.length_squared()
		if d2 <= best_dist_sq and d2 > 0.0001:
			best_dist_sq = d2
			best_dir = diff / sqrt(d2)
			found = true
	return best_dir if found else (fallback_dir.normalized() if fallback_dir.length_squared() > 0.0001 else Vector2.RIGHT)


## 计算受抗击退属性缩放后的击退位移向量。
static func compute_knockback(hit_dir: Vector2, base_force: float, knockback_resist: float) -> Vector2:
	var n: Vector2 = hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector2.RIGHT
	var mult: float = clampf(1.0 - knockback_resist, 0.0, 1.0)
	return n * (base_force * mult)


## 计算叠加被动蛊虫加成后的实际 1~4 转施法参数。
static func compute_scaled_gu_stats(gu_def: GuDef, tier_rank: int, passive_bonuses: Dictionary) -> Dictionary:
	var base: Dictionary = gu_def.get_tier_stat(tier_rank)
	var dmg_mult: float = maxf(0.1, float(passive_bonuses.get("damage_mult", 1.0)))
	var cd_mult: float = clampf(float(passive_bonuses.get("cooldown_mult", 1.0)), 0.35, 2.0)
	var kb_mult: float = maxf(0.5, float(passive_bonuses.get("knockback_mult", 1.0)))

	var dmg: int = maxi(0, int(round(float(base.get("damage", 0)) * dmg_mult)))
	var cd: float = maxf(0.12, float(base.get("cooldown", 1.0)) * cd_mult) if float(base.get("cooldown", 0.0)) > 0.0 else 0.0
	var slow_ratio: float = 0.0
	var slow_duration: float = 0.0
	var lifesteal_ratio: float = 0.0
	var bleed_dps: float = 0.0
	var base_kb: float = 110.0 * kb_mult

	match gu_def.id:
		"lunar_blade_gu":
			base_kb = 135.0 * kb_mult
		"frost_needle":
			slow_ratio = 0.30 if tier_rank == 1 else (0.38 if tier_rank == 2 else (0.48 if tier_rank == 3 else 0.56))
			slow_duration = 1.8 + float(tier_rank - 1) * 0.4
			base_kb = 75.0 * kb_mult
		"crimson_blood_moon":
			lifesteal_ratio = 0.04 if tier_rank == 1 else (0.06 if tier_rank == 2 else (0.08 if tier_rank == 3 else 0.11))
			bleed_dps = 6.0 * float(tier_rank)
			base_kb = 155.0 * kb_mult

	return {
		"gu_id": gu_def.id,
		"name": gu_def.name,
		"rank": clampi(tier_rank, 1, 4),
		"damage": dmg,
		"cooldown": cd,
		"range": float(base.get("range", 300.0)),
		"projectiles": int(base.get("projectiles", 1)),
		"pierce": int(base.get("pierce", 0)),
		"speed": float(base.get("speed", 420.0)),
		"area_radius": float(base.get("area_radius", 0.0)),
		"note": str(base.get("note", "")),
		"slow_ratio": slow_ratio,
		"slow_duration": slow_duration,
		"lifesteal_ratio": lifesteal_ratio,
		"bleed_dps": bleed_dps,
		"knockback": base_kb,
	}


## 返回多弹道扇形发射的各角度偏移（弧度）。
static func compute_fan_angles(count: int, spread_deg: float = 14.0) -> Array[float]:
	var angles: Array[float] = []
	var n: int = maxi(1, count)
	if n == 1:
		angles.append(0.0)
		return angles
	var step: float = deg_to_rad(spread_deg)
	var half: float = step * float(n - 1) * 0.5
	for i: int in range(n):
		angles.append(-half + step * float(i))
	return angles
