class_name BattleEnemy3D
extends Node3D
## 对象池 3D 敌人节点：2D Billboard 纸片人 + 贴地椭圆阴影 + 精英/首领光环 + 闪白/冰缓/流血着色。

static var _shared_shadow_mesh: PlaneMesh = null
static var _shared_shadow_mat: StandardMaterial3D = null
static var _shared_aura_mesh: PlaneMesh = null
static var _shared_elite_mat: StandardMaterial3D = null
static var _shared_boss_mat: StandardMaterial3D = null

var def: EnemyDef = null
var logic_pos: Vector2 = Vector2.ZERO
var max_hp: int = 30
var hp: int = 30
var move_speed: float = 90.0
var contact_damage: int = 6
var xp_drop: int = 10
var stone_drop: int = 1
var radius: float = 14.0
var knockback_resist: float = 0.0
var base_color: Color = Color(0.75, 0.25, 0.25, 1.0)
var tier: String = "normal"

var flash_timer: float = 0.0
var slow_timer: float = 0.0
var slow_ratio: float = 0.0
var bleed_timer: float = 0.0
var bleed_dps: float = 0.0
var bleed_tick_acc: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var facing_x: float = 1.0
var alive: bool = false

var _sprite: Sprite3D = null
var _shadow_mi: MeshInstance3D = null
var _aura_mi: MeshInstance3D = null
var _base_sprite_y: float = 0.50
var _bob_clock: float = 0.0


func _ready() -> void:
	_ensure_shared_resources()
	_shadow_mi = MeshInstance3D.new()
	_shadow_mi.mesh = _shared_shadow_mesh
	_shadow_mi.material_override = _shared_shadow_mat
	_shadow_mi.position = Vector3(0.0, Render3DCoord.LAYER_SHADOW, 0.02)
	add_child(_shadow_mi)

	_aura_mi = MeshInstance3D.new()
	_aura_mi.mesh = _shared_aura_mesh
	_aura_mi.position = Vector3(0.0, Render3DCoord.LAYER_RUNE, 0.0)
	_aura_mi.visible = false
	add_child(_aura_mi)

	_sprite = Sprite3D.new()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.shaded = false
	_sprite.centered = true
	add_child(_sprite)


func setup(p_def: EnemyDef, spawn_pos: Vector2, hp_scale: float = 1.0, speed_scale: float = 1.0) -> void:
	def = p_def
	logic_pos = spawn_pos
	max_hp = maxi(1, int(round(float(p_def.max_hp) * hp_scale)))
	hp = max_hp
	move_speed = p_def.move_speed * speed_scale
	contact_damage = p_def.contact_damage
	xp_drop = p_def.xp_drop
	stone_drop = p_def.stone_drop
	radius = p_def.radius
	knockback_resist = p_def.knockback_resist
	base_color = Color.html(p_def.color_hex) if Color.html_is_valid(p_def.color_hex) else Color(0.75, 0.25, 0.25, 1.0)
	tier = p_def.tier
	flash_timer = 0.0
	slow_timer = 0.0
	slow_ratio = 0.0
	bleed_timer = 0.0
	bleed_dps = 0.0
	bleed_tick_acc = 0.0
	knockback_vel = Vector2.ZERO
	facing_x = 1.0
	_bob_clock = fmod(absf(spawn_pos.x * 0.03 + spawn_pos.y * 0.07), TAU)
	alive = true

	var scale_m: float = clampf(radius / 14.0, 0.85, 2.35)
	if _sprite != null:
		var tex: Texture2D = SurvivorAssetLoader.get_enemy_texture(p_def.id, tier, base_color)
		_sprite.texture = tex
		var th: float = maxf(1.0, float(tex.get_height())) if tex != null else 96.0
		_sprite.pixel_size = (0.82 * scale_m) / th
		_base_sprite_y = 0.42 * scale_m
		_sprite.position.y = _base_sprite_y
		_sprite.modulate = Color.WHITE
		_sprite.flip_h = false
	if _shadow_mi != null:
		_shadow_mi.scale = Vector3(scale_m * 0.72, 1.0, scale_m * 0.46)
	if _aura_mi != null:
		if tier == "boss":
			_aura_mi.visible = true
			_aura_mi.material_override = _shared_boss_mat
			_aura_mi.scale = Vector3(scale_m * 1.15, 1.0, scale_m * 1.15)
		elif tier == "elite":
			_aura_mi.visible = true
			_aura_mi.material_override = _shared_elite_mat
			_aura_mi.scale = Vector3(scale_m * 0.96, 1.0, scale_m * 0.96)
		else:
			_aura_mi.visible = false
	sync_world_pos()


func set_logic_pos(pos: Vector2) -> void:
	logic_pos = pos
	sync_world_pos()


func sync_world_pos() -> void:
	position = Render3DCoord.to_world(logic_pos, 0.0)


func get_hp_bar_world_pos() -> Vector3:
	var h: float = _base_sprite_y * 2.05 + 0.16
	return position + Vector3(0.0, h, 0.0)


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	flash_timer = 0.0
	slow_timer = 0.0
	bleed_timer = 0.0
	knockback_vel = Vector2.ZERO
	if _aura_mi != null:
		_aura_mi.visible = false


func apply_hit(dmg: int, kb_impulse: Vector2, p_slow_ratio: float, p_slow_dur: float, p_bleed_dps: float) -> bool:
	hp = maxi(0, hp - dmg)
	flash_timer = 0.11
	knockback_vel += kb_impulse
	if p_slow_ratio > 0.0:
		slow_ratio = maxf(slow_ratio, p_slow_ratio)
		slow_timer = maxf(slow_timer, p_slow_dur)
	if p_bleed_dps > 0.0:
		bleed_dps = maxf(bleed_dps, p_bleed_dps)
		bleed_timer = maxf(bleed_timer, 3.0)
	_update_visual_tint()
	return hp <= 0


func tick_status(dt: float) -> int:
	if move_speed > 1.0:
		_bob_clock += dt * (4.2 if slow_timer > 0.0 else 9.0)
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - dt)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - dt)
		if slow_timer <= 0.0:
			slow_ratio = 0.0
	if knockback_vel.length_squared() > 1.0:
		knockback_vel = knockback_vel.lerp(Vector2.ZERO, minf(1.0, dt * 10.0))
	else:
		knockback_vel = Vector2.ZERO
	var bleed_dmg: int = 0
	if bleed_timer > 0.0:
		bleed_timer = maxf(0.0, bleed_timer - dt)
		bleed_tick_acc += dt
		if bleed_tick_acc >= 0.65:
			bleed_tick_acc -= 0.65
			bleed_dmg = maxi(1, int(round(bleed_dps * 0.65)))
			hp = maxi(0, hp - bleed_dmg)
			flash_timer = 0.05
	if _sprite != null:
		var bob: float = absf(sin(_bob_clock)) * (0.06 if (move_speed > 1.0 and tier != "dummy") else 0.0)
		_sprite.position.y = _base_sprite_y + bob
		_sprite.flip_h = facing_x < 0.0
	_update_visual_tint()
	if _aura_mi != null and _aura_mi.visible:
		_aura_mi.rotation.y += dt * 0.9
	return bleed_dmg


func get_effective_speed() -> float:
	return move_speed * (1.0 - slow_ratio if slow_timer > 0.0 else 1.0)


func _update_visual_tint() -> void:
	if _sprite == null:
		return
	if flash_timer > 0.0:
		_sprite.modulate = Color(2.6, 2.5, 2.4, 1.0)
	elif slow_timer > 0.0:
		_sprite.modulate = Color(0.62, 0.90, 1.25, 1.0)
	elif bleed_timer > 0.0:
		_sprite.modulate = Color(1.25, 0.72, 0.72, 1.0)
	else:
		_sprite.modulate = Color.WHITE


static func _ensure_shared_resources() -> void:
	if _shared_shadow_mesh == null:
		_shared_shadow_mesh = PlaneMesh.new()
		_shared_shadow_mesh.size = Vector2(0.85, 0.85)
	if _shared_shadow_mat == null:
		_shared_shadow_mat = StandardMaterial3D.new()
		_shared_shadow_mat.albedo_texture = BillboardTextureFactory.get_shadow_ellipse_texture()
		_shared_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_shadow_mat.render_priority = 1
	if _shared_aura_mesh == null:
		_shared_aura_mesh = PlaneMesh.new()
		_shared_aura_mesh.size = Vector2(1.15, 1.15)
	if _shared_elite_mat == null:
		_shared_elite_mat = StandardMaterial3D.new()
		_shared_elite_mat.albedo_texture = BattleTextureFactory.get_tier_aura_texture("elite")
		_shared_elite_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_elite_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_elite_mat.render_priority = 2
	if _shared_boss_mat == null:
		_shared_boss_mat = StandardMaterial3D.new()
		_shared_boss_mat.albedo_texture = BattleTextureFactory.get_tier_aura_texture("boss")
		_shared_boss_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_boss_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_boss_mat.render_priority = 2
