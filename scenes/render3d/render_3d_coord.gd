class_name Render3DCoord
extends RefCounted
## 2D 逻辑平面 (XY) 与 3D 渲染空间 (XZ) 坐标映射、射线求交及屏幕投影工具。
## 轴向约定：逻辑 +X -> 世界 +X，逻辑 +Y(屏下) -> 世界 +Z(朝向镜头)，竖直向上为 +Y。

const PX_TO_M: float = 0.01
const M_TO_PX: float = 100.0

## 防 Z-fighting 分层微高度（米）
const LAYER_GROUND: float = 0.0
const LAYER_SHADOW: float = 0.012
const LAYER_PATH: float = 0.016
const LAYER_LAMP_GLOW: float = 0.018
const LAYER_RUNE: float = 0.020
const LAYER_INTERACT: float = 0.028
const LAYER_PORTAL_PAD: float = 0.036
const LAYER_ORB: float = 0.24
const LAYER_PROJECTILE: float = 0.42

const RAY_PARALLEL_EPS: float = 0.0001


## 将 2D 逻辑坐标（像素）映射为 3D 世界坐标（米）。
static func to_world(logic_pos: Vector2, height_y: float = 0.0) -> Vector3:
	return Vector3(logic_pos.x * PX_TO_M, height_y, logic_pos.y * PX_TO_M)


## 将 3D 世界坐标（米）映射回 2D 逻辑坐标（像素），忽略高度 Y。
static func to_logic(world_pos: Vector3) -> Vector2:
	return Vector2(world_pos.x * M_TO_PX, world_pos.z * M_TO_PX)


## 将 2D 逻辑方向向量映射到 3D 水平面 XZ。
static func dir_to_world(logic_dir: Vector2) -> Vector3:
	if logic_dir.length_squared() <= 0.000001:
		return Vector3.ZERO
	var n: Vector2 = logic_dir.normalized()
	return Vector3(n.x, 0.0, n.y)


## 将 3D 方向向量映射回 2D 逻辑平面并归一化。
static func dir_to_logic(world_dir: Vector3) -> Vector2:
	var flat: Vector2 = Vector2(world_dir.x, world_dir.z)
	if flat.length_squared() <= 0.000001:
		return Vector2.ZERO
	return flat.normalized()


## 纯数学射线与水平面 y = plane_y 求交（便于无头单元测试）。
## 返回 {"ok": bool, "world_pos": Vector3, "logic_pos": Vector2, "aim_dir": Vector2}。
static func ray_to_ground_logic(
	origin: Vector3,
	dir: Vector3,
	fallback_dir: Vector2 = Vector2.RIGHT,
	origin_logic: Vector2 = Vector2.ZERO,
	plane_y: float = 0.0
) -> Dictionary:
	var fb: Vector2 = fallback_dir.normalized() if fallback_dir.length_squared() > 0.000001 else Vector2.RIGHT
	if absf(dir.y) < RAY_PARALLEL_EPS:
		return {
			"ok": false,
			"world_pos": Vector3.ZERO,
			"logic_pos": origin_logic,
			"aim_dir": fb,
		}
	var t: float = (plane_y - origin.y) / dir.y
	if t < 0.0 or is_nan(t) or is_inf(t):
		return {
			"ok": false,
			"world_pos": Vector3.ZERO,
			"logic_pos": origin_logic,
			"aim_dir": fb,
		}
	var hit: Vector3 = origin + dir * t
	var hit_logic: Vector2 = to_logic(hit)
	var delta: Vector2 = hit_logic - origin_logic
	var aim: Vector2 = delta.normalized() if delta.length_squared() > 0.0001 else fb
	return {
		"ok": true,
		"world_pos": hit,
		"logic_pos": hit_logic,
		"aim_dir": aim,
	}


## 使用 Camera3D 将屏幕像素坐标投射到水平地面并算出逻辑瞄准方向。
static func screen_to_logic_aim(
	cam: Camera3D,
	screen_pos: Vector2,
	origin_logic: Vector2,
	fallback_dir: Vector2 = Vector2.RIGHT,
	plane_y: float = 0.0
) -> Vector2:
	if cam == null:
		return fallback_dir.normalized() if fallback_dir.length_squared() > 0.000001 else Vector2.RIGHT
	var ro: Vector3 = cam.project_ray_origin(screen_pos)
	var rd: Vector3 = cam.project_ray_normal(screen_pos)
	var res: Dictionary = ray_to_ground_logic(ro, rd, fallback_dir, origin_logic, plane_y)
	return res["aim_dir"] as Vector2


## 纯数学计算倾斜透视相机四角射线与 y = plane_y 交点距焦点的最大水平半径（米）。
static func compute_frustum_max_ground_radius(
	cam_offset: Vector3,
	pitch_deg: float,
	fov_y_deg: float,
	aspect: float,
	plane_y: float = 0.0
) -> float:
	var half_v: float = tan(deg_to_rad(fov_y_deg * 0.5))
	var half_h: float = half_v * maxf(0.1, aspect)
	var basis: Basis = Basis.from_euler(Vector3(deg_to_rad(pitch_deg), 0.0, 0.0))
	var max_r: float = 0.0
	var corners: Array[Vector2] = [
		Vector2(-half_h, half_v),
		Vector2(half_h, half_v),
		Vector2(-half_h, -half_v),
		Vector2(half_h, -half_v),
	]
	for c: Vector2 in corners:
		var local_dir: Vector3 = Vector3(c.x, c.y, -1.0).normalized()
		var world_dir: Vector3 = basis * local_dir
		var res: Dictionary = ray_to_ground_logic(cam_offset, world_dir, Vector2.RIGHT, Vector2.ZERO, plane_y)
		if bool(res["ok"]):
			var hp: Vector3 = res["world_pos"] as Vector3
			var r: float = Vector2(hp.x, hp.z).length()
			if r > max_r:
				max_r = r
	return max_r


## 使用实际 Camera3D 四角射线求交 y = plane_y，返回距焦点水平最大可见半径（米）。
static func compute_camera_ground_radius(
	cam: Camera3D,
	vp_size: Vector2,
	focus_world: Vector3,
	plane_y: float = 0.0
) -> float:
	if cam == null or vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return 0.0
	var corners: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(vp_size.x, 0.0),
		Vector2(0.0, vp_size.y),
		Vector2(vp_size.x, vp_size.y),
	]
	var max_r: float = 0.0
	for sc: Vector2 in corners:
		var ro: Vector3 = cam.project_ray_origin(sc)
		var rd: Vector3 = cam.project_ray_normal(sc)
		var res: Dictionary = ray_to_ground_logic(ro, rd, Vector2.RIGHT, Vector2.ZERO, plane_y)
		if bool(res["ok"]):
			var hp: Vector3 = res["world_pos"] as Vector3
			var r: float = Vector2(hp.x - focus_world.x, hp.z - focus_world.z).length()
			if r > max_r:
				max_r = r
	return max_r


## 将 3D 视锥可见半径换算为安全逻辑刷怪内外环半径（像素，不低于 2D 基准）。
static func compute_safe_spawn_radii_px(
	frustum_radius_m: float,
	base_min_px: float,
	base_max_px: float,
	margin_px: float = 80.0
) -> Vector2:
	var min_px: float = maxf(base_min_px, frustum_radius_m * M_TO_PX + margin_px)
	var span: float = maxf(110.0, base_max_px - base_min_px)
	var max_px: float = maxf(base_max_px, min_px + span)
	return Vector2(min_px, max_px)


## 计算倾斜透视相机四角射线与 y = plane_y 的地面四边形（米，相对于焦点：[远左, 远右, 近右, 近左]）。
static func compute_frustum_ground_quad(
	cam_offset: Vector3,
	pitch_deg: float,
	fov_y_deg: float,
	aspect: float,
	plane_y: float = 0.0
) -> PackedVector2Array:
	var safe_fov: float = clampf(fov_y_deg, 10.0, 120.0)
	var safe_aspect: float = clampf(aspect, 0.2, 6.0)
	var half_v: float = tan(deg_to_rad(safe_fov * 0.5))
	var half_h: float = half_v * safe_aspect
	var basis: Basis = Basis.from_euler(Vector3(deg_to_rad(pitch_deg), 0.0, 0.0))
	var corners: Array[Vector2] = [
		Vector2(-half_h, half_v),
		Vector2(half_h, half_v),
		Vector2(half_h, -half_v),
		Vector2(-half_h, -half_v),
	]
	var quad: PackedVector2Array = PackedVector2Array()
	for c: Vector2 in corners:
		var local_dir: Vector3 = Vector3(c.x, c.y, -1.0).normalized()
		var world_dir: Vector3 = basis * local_dir
		var res: Dictionary = ray_to_ground_logic(cam_offset, world_dir, Vector2.RIGHT, Vector2.ZERO, plane_y)
		if bool(res["ok"]):
			var hp: Vector3 = res["world_pos"] as Vector3
			quad.append(Vector2(hp.x, hp.z))
	return quad


## 判定某地面点（米，相对于焦点）是否严格位于凸四边形视锥外侧。
static func is_outside_quad_m(point_m: Vector2, quad_m: PackedVector2Array) -> bool:
	if quad_m.size() != 4:
		return true
	var has_pos: bool = false
	var has_neg: bool = false
	for i: int in range(4):
		var a: Vector2 = quad_m[i]
		var b: Vector2 = quad_m[(i + 1) % 4]
		var cross: float = (b - a).cross(point_m - a)
		if cross > 0.0001:
			has_pos = true
		elif cross < -0.0001:
			has_neg = true
		if has_pos and has_neg:
			return true
	return false


## 沿地面透视梯形四边外扩 [expand_min_m, expand_max_m] 均匀采样刷怪逻辑坐标（四边零穿帮且入场均衡）。
static func sample_trapezoid_outer_pos_logic(
	quad_m: PackedVector2Array,
	focus_logic: Vector2,
	expand_min_m: float,
	expand_max_m: float,
	rng: RngService,
	stream: String = "render3d_spawn"
) -> Vector2:
	if quad_m.size() != 4 or rng == null:
		return focus_logic + Vector2(950.0, 0.0)
	var center: Vector2 = (quad_m[0] + quad_m[1] + quad_m[2] + quad_m[3]) * 0.25
	var lengths: Array[float] = []
	var total_len: float = 0.0
	for i: int in range(4):
		var l: float = maxf(0.1, quad_m[i].distance_to(quad_m[(i + 1) % 4]))
		lengths.append(l)
		total_len += l
	var pick: float = rng.randf(stream) * total_len
	var edge_idx: int = 0
	var acc: float = 0.0
	for i: int in range(4):
		acc += lengths[i]
		if pick <= acc:
			edge_idx = i
			break
	var a: Vector2 = quad_m[edge_idx]
	var b: Vector2 = quad_m[(edge_idx + 1) % 4]
	var t: float = rng.randf(stream)
	var base_pt: Vector2 = a.lerp(b, t)
	var edge_dir: Vector2 = (b - a).normalized()
	var outward: Vector2 = Vector2(-edge_dir.y, edge_dir.x)
	if outward.dot(base_pt - center) < 0.0:
		outward = -outward
	var dist_m: float = lerpf(maxf(0.2, expand_min_m), maxf(expand_min_m + 0.1, expand_max_m), rng.randf(stream))
	var out_m: Vector2 = base_pt + outward * dist_m
	return focus_logic + out_m * M_TO_PX


## 安全投影 3D 世界坐标至 2D 屏幕坐标，背面目标返回 visible = false。
static func project_to_screen(cam: Camera3D, world_pos: Vector3) -> Dictionary:
	if cam == null or cam.is_position_behind(world_pos):
		return {"visible": false, "screen_pos": Vector2.ZERO}
	return {"visible": true, "screen_pos": cam.unproject_position(world_pos)}
