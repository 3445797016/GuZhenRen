class_name BattleArena3D
extends Node3D
## 3D 割草战场地面与参照物：随玩家 XZ 平滑滚动 UV、循环回绕碎石/枯草剪影及地面波纹 VFX。

const GROUND_SIZE: float = 48.0
const UV_REPEAT: float = 16.0
const PROP_COUNT: int = 20
const WRAP_HALF_W: float = 12.5
const WRAP_HALF_D: float = 9.5

var _ground_mi: MeshInstance3D = null
var _ground_mat: StandardMaterial3D = null
var _props: Array[Sprite3D] = []
var _prop_base_offsets: Array[Vector2] = []
var _rings: Array[Dictionary] = [] # {mi: MeshInstance3D, mat: StandardMaterial3D, elapsed: float, dur: float, max_r: float, col: Color}
var _ring_mesh: PlaneMesh = null
var _ring_tex: ImageTexture = null


func _ready() -> void:
	_ring_tex = BattleTextureFactory.get_aoe_ring_texture()
	_ring_mesh = PlaneMesh.new()
	_ring_mesh.size = Vector2(2.0, 2.0)
	_build_ground()
	_build_props()


func update_focus(player_logic_pos: Vector2) -> void:
	var wp: Vector3 = Render3DCoord.to_world(player_logic_pos, Render3DCoord.LAYER_GROUND)
	if _ground_mi != null:
		_ground_mi.position = wp
	if _ground_mat != null:
		var uv_per_m: float = UV_REPEAT / GROUND_SIZE
		_ground_mat.uv1_offset = Vector3(wp.x * uv_per_m, wp.z * uv_per_m, 0.0)
	for i: int in range(_props.size()):
		var sp: Sprite3D = _props[i]
		var bo: Vector2 = _prop_base_offsets[i]
		var dx: float = fposmod(bo.x - wp.x + WRAP_HALF_W, WRAP_HALF_W * 2.0) - WRAP_HALF_W
		var dz: float = fposmod(bo.y - wp.z + WRAP_HALF_D, WRAP_HALF_D * 2.0) - WRAP_HALF_D
		sp.position = Vector3(wp.x + dx, 0.24, wp.z + dz)


func spawn_ring(logic_pos: Vector2, radius_px: float, color: Color, duration: float = 0.36) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = _ring_mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = _ring_tex
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.render_priority = 4
	mi.material_override = mat
	mi.position = Render3DCoord.to_world(logic_pos, Render3DCoord.LAYER_INTERACT)
	var start_r: float = maxf(0.15, radius_px * Render3DCoord.PX_TO_M * 0.25)
	mi.scale = Vector3(start_r, 1.0, start_r)
	add_child(mi)
	_rings.append({
		"mi": mi,
		"mat": mat,
		"elapsed": 0.0,
		"dur": maxf(0.12, duration),
		"max_r": maxf(0.25, radius_px * Render3DCoord.PX_TO_M),
		"col": color,
	})


func clear_rings() -> void:
	for r: Dictionary in _rings:
		var mi: MeshInstance3D = r["mi"] as MeshInstance3D
		if is_instance_valid(mi):
			mi.queue_free()
	_rings.clear()


func _process(delta: float) -> void:
	for i: int in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		var el: float = float(r["elapsed"]) + delta
		var dur: float = float(r["dur"])
		var mi: MeshInstance3D = r["mi"] as MeshInstance3D
		if el >= dur or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			_rings.remove_at(i)
			continue
		r["elapsed"] = el
		var t: float = el / dur
		var cur_r: float = lerpf(float(r["max_r"]) * 0.22, float(r["max_r"]), 1.0 - pow(1.0 - t, 2.0))
		mi.scale = Vector3(cur_r, 1.0, cur_r)
		var base_c: Color = r["col"] as Color
		var mat: StandardMaterial3D = r["mat"] as StandardMaterial3D
		mat.albedo_color = Color(base_c.r, base_c.g, base_c.b, base_c.a * (1.0 - t))


func _build_ground() -> void:
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_texture = BattleTextureFactory.get_battle_ground_texture()
	_ground_mat.uv1_scale = Vector3(UV_REPEAT, UV_REPEAT, 1.0)
	_ground_mat.roughness = 0.94
	_ground_mat.metallic = 0.02

	_ground_mi = MeshInstance3D.new()
	_ground_mi.name = "BattleGroundPlane"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	_ground_mi.mesh = pm
	_ground_mi.material_override = _ground_mat
	add_child(_ground_mi)


func _build_props() -> void:
	for i: int in range(PROP_COUNT):
		var ang: float = float(i) * 2.39996
		var frac: float = float((i * 37) % 100) / 100.0
		var ox: float = (frac * 2.0 - 1.0) * WRAP_HALF_W
		var oz: float = sin(ang * 1.7 + float(i)) * WRAP_HALF_D
		var sp: Sprite3D = Sprite3D.new()
		sp.texture = BattleTextureFactory.get_ground_prop_texture(i)
		sp.pixel_size = 0.0095 + float(i % 3) * 0.0018
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.shaded = false
		sp.centered = true
		sp.modulate = Color(0.85, 0.92, 0.88, 0.92)
		sp.position = Vector3(ox, 0.24, oz)
		add_child(sp)
		_props.append(sp)
		_prop_base_offsets.append(Vector2(ox, oz))
