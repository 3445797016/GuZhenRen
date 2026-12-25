class_name BattleXpOrb3D
extends Node3D
## 对象池 3D 经验珠晶石（共享低多边形 Mesh + 无光照玉绿/鎏金材质，带起伏与磁吸拉伸）。

static var _shared_mesh: SphereMesh = null
static var _mat_jade: StandardMaterial3D = null
static var _mat_gold: StandardMaterial3D = null

var logic_pos: Vector2 = Vector2.ZERO
var xp_value: int = 10
var alive: bool = false
var _bob_clock: float = 0.0
var _mi: MeshInstance3D = null


func _ready() -> void:
	_ensure_shared()
	_mi = MeshInstance3D.new()
	_mi.mesh = _shared_mesh
	_mi.material_override = _mat_jade
	add_child(_mi)


func setup(pos: Vector2, p_xp: int) -> void:
	logic_pos = pos
	xp_value = p_xp
	alive = true
	_bob_clock = fmod(absf(pos.x * 0.05 + pos.y * 0.09), TAU)
	var sc: float = 1.35 if p_xp >= 40 else 1.0
	if _mi != null:
		_mi.material_override = _mat_gold if p_xp >= 40 else _mat_jade
		_mi.scale = Vector3(sc, sc, sc)
	position = Render3DCoord.to_world(logic_pos, Render3DCoord.LAYER_ORB)


func set_logic_pos(pos: Vector2, magnet_dir: Vector2) -> void:
	logic_pos = pos
	_bob_clock += 0.14
	var bob: float = sin(_bob_clock) * 0.045
	position = Render3DCoord.to_world(logic_pos, Render3DCoord.LAYER_ORB + bob)
	if _mi != null:
		var base_s: float = 1.35 if xp_value >= 40 else 1.0
		if magnet_dir.length_squared() > 0.01:
			rotation.y = atan2(magnet_dir.x, magnet_dir.y)
			_mi.scale = Vector3(base_s * 0.78, base_s * 0.78, base_s * 1.45)
		else:
			_mi.scale = Vector3(base_s, base_s, base_s)


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false


static func _ensure_shared() -> void:
	if _shared_mesh == null:
		_shared_mesh = SphereMesh.new()
		_shared_mesh.radius = 0.095
		_shared_mesh.height = 0.19
		_shared_mesh.radial_segments = 6
		_shared_mesh.rings = 4
	if _mat_jade == null:
		_mat_jade = StandardMaterial3D.new()
		_mat_jade.albedo_color = Color(0.45, 0.96, 0.74, 1.0)
		_mat_jade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _mat_gold == null:
		_mat_gold = StandardMaterial3D.new()
		_mat_gold.albedo_color = Color(0.98, 0.84, 0.34, 1.0)
		_mat_gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
