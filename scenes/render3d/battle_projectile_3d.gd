class_name BattleProjectile3D
extends Node3D
## 对象池 3D 浮空投射物节点（y = 0.42m 无光照贴片，按飞行方向朝向或旋转）。

static var _shared_quad: PlaneMesh = null
static var _shared_mats: Dictionary = {}

var gu_id: String = "lunar_blade_gu"
var logic_pos: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.RIGHT
var speed: float = 460.0
var damage: int = 22
var max_range: float = 340.0
var traveled: float = 0.0
var pierce_left: int = 1
var area_radius: float = 0.0
var slow_ratio: float = 0.0
var slow_duration: float = 0.0
var lifesteal_ratio: float = 0.0
var bleed_dps: float = 0.0
var knockback: float = 120.0
var hit_ids: Dictionary = {}
var alive: bool = false

var _mi: MeshInstance3D = null
var _spin: float = 0.0


func _ready() -> void:
	if _shared_quad == null:
		_shared_quad = PlaneMesh.new()
		_shared_quad.size = Vector2(0.72, 0.72)
	_mi = MeshInstance3D.new()
	_mi.mesh = _shared_quad
	add_child(_mi)


func setup(stats: Dictionary, start_pos: Vector2, dir: Vector2) -> void:
	gu_id = str(stats.get("gu_id", "lunar_blade_gu"))
	logic_pos = start_pos
	direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	speed = float(stats.get("speed", 460.0))
	damage = int(stats.get("damage", 22))
	max_range = float(stats.get("range", 340.0))
	traveled = 0.0
	pierce_left = int(stats.get("pierce", 0))
	area_radius = float(stats.get("area_radius", 0.0))
	slow_ratio = float(stats.get("slow_ratio", 0.0))
	slow_duration = float(stats.get("slow_duration", 0.0))
	lifesteal_ratio = float(stats.get("lifesteal_ratio", 0.0))
	bleed_dps = float(stats.get("bleed_dps", 0.0))
	knockback = float(stats.get("knockback", 120.0))
	hit_ids.clear()
	_spin = 0.0
	alive = true

	if _mi != null:
		_mi.material_override = _get_mat(gu_id)
		var sc: float = 1.25 if gu_id == "crimson_blood_moon" else (0.95 if gu_id == "frost_needle" else 1.48)
		_mi.scale = Vector3(sc, 1.0, sc)
	position = Render3DCoord.to_world(logic_pos, Render3DCoord.LAYER_PROJECTILE)
	rotation.y = atan2(direction.x, direction.y)


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	hit_ids.clear()


func step(dt: float) -> bool:
	var move_d: float = speed * dt
	logic_pos += direction * move_d
	traveled += move_d
	position = Render3DCoord.to_world(logic_pos, Render3DCoord.LAYER_PROJECTILE)
	if gu_id == "crimson_blood_moon":
		_spin += dt * 14.0
		rotation.y = atan2(direction.x, direction.y) + _spin
	return traveled >= max_range


func get_hit_radius() -> float:
	if gu_id == "crimson_blood_moon":
		return 20.0
	if gu_id == "frost_needle":
		return 11.0
	return 20.0


static func _get_mat(p_gu_id: String) -> StandardMaterial3D:
	if _shared_mats.has(p_gu_id):
		return _shared_mats[p_gu_id] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if p_gu_id == "lunar_blade_gu":
		mat.albedo_texture = SurvivorAssetLoader.get_moonblade_fx_texture()
		if SurvivorAssetLoader.is_moonblade_additive():
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		mat.albedo_texture = BattleTextureFactory.get_projectile_texture(p_gu_id)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 5
	_shared_mats[p_gu_id] = mat
	return mat
