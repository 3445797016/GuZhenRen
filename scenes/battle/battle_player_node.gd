class_name BattlePlayerNode
extends Node2D
## 主角「方源」精灵渲染节点：优先加载 assets/art/survivors/hero_fangyuan.png，缺失时回退水墨剪影（绝不用圆圈写字）。

const FOOT_LINE_Y: float = 8.0
const FOOT_MARGIN_RATIO: float = 6.0 / 256.0

var aim_dir: Vector2 = Vector2.RIGHT
var invuln_timer: float = 0.0
var lifesteal_flash: float = 0.0
var level_up_flash: float = 0.0
var is_moving: bool = false
var radius: float = 17.0
var facing_x: float = 1.0
var _blink_clock: float = 0.0
var _walk_anim_t: float = 0.0
var _frame_idx: int = 0
var _base_scale: float = 1.0
var _foot_half_h: float = 32.0
var _hero_frames: Array[Texture2D] = []
var _hero_tex: Texture2D = null
var _sprite: Sprite2D = null


func _ready() -> void:
	_hero_frames = SurvivorAssetLoader.get_hero_walk_frames()
	_hero_tex = _hero_frames[0]
	_sprite = Sprite2D.new()
	_sprite.texture = _hero_tex
	_sprite.centered = true
	_fit_sprite_scale()
	add_child(_sprite)


func update_visual(p_aim_dir: Vector2, p_invuln: float, dt: float, p_moving: bool = false) -> void:
	if p_aim_dir.length_squared() > 0.0001:
		aim_dir = p_aim_dir.normalized()
		if absf(aim_dir.x) > 0.12:
			facing_x = 1.0 if aim_dir.x >= 0.0 else -1.0
	invuln_timer = p_invuln
	is_moving = p_moving
	if lifesteal_flash > 0.0:
		lifesteal_flash = maxf(0.0, lifesteal_flash - dt)
	if level_up_flash > 0.0:
		level_up_flash = maxf(0.0, level_up_flash - dt)
	_blink_clock += dt
	if _sprite != null and not _hero_frames.is_empty():
		var has_walk: bool = _hero_frames.size() > 1
		if is_moving and has_walk:
			_walk_anim_t += dt * SurvivorAssetLoader.HERO_WALK_FPS
			var next_idx: int = int(floor(_walk_anim_t)) % _hero_frames.size()
			if next_idx != _frame_idx:
				_frame_idx = next_idx
				_sprite.texture = _hero_frames[_frame_idx]
			_sprite.scale = Vector2(_base_scale, _base_scale)
			_sprite.position = Vector2(0.0, FOOT_LINE_Y - _foot_half_h)
		elif is_moving:
			var bob_y: float = -absf(sin(_blink_clock * 10.0)) * 3.5
			_sprite.scale = Vector2(_base_scale, _base_scale)
			_sprite.position = Vector2(0.0, FOOT_LINE_Y - _foot_half_h + bob_y)
		else:
			_walk_anim_t = 0.0
			if _frame_idx != 0:
				_frame_idx = 0
				_sprite.texture = _hero_frames[0]
			var breath: float = 1.0 + sin(_blink_clock * 2.4) * 0.015
			_sprite.scale = Vector2(_base_scale, _base_scale * breath)
			_sprite.position = Vector2(0.0, FOOT_LINE_Y - _foot_half_h * breath)
		_sprite.flip_h = facing_x < 0.0
		var blink_alpha: float = 0.42 if (invuln_timer > 0.0 and int(floor(_blink_clock * 16.0)) % 2 == 0) else 1.0
		_sprite.modulate = Color(1.0, 1.0, 1.0, blink_alpha)
	queue_redraw()


func trigger_lifesteal_pulse() -> void:
	lifesteal_flash = 0.25


func trigger_level_up_pulse() -> void:
	level_up_flash = 0.55


func _fit_sprite_scale() -> void:
	if _sprite == null or _hero_tex == null:
		return
	var h: float = maxf(1.0, float(_hero_tex.get_height()))
	var target_h: float = 76.0 if _hero_frames.size() > 1 else 68.0
	_base_scale = target_h / h
	var foot_margin_px: float = h * FOOT_MARGIN_RATIO if SurvivorAssetLoader.has_external_texture(SurvivorAssetLoader.FILE_HERO_FANGYUAN) else 0.0
	_foot_half_h = (h * 0.5 - foot_margin_px) * _base_scale
	_sprite.scale = Vector2(_base_scale, _base_scale)
	_sprite.position = Vector2(0.0, FOOT_LINE_Y - _foot_half_h)


func _draw() -> void:
	# 脚底椭圆接触投影
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(20):
		var a: float = float(i) * TAU / 20.0
		sh_pts.append(Vector2(cos(a) * (radius + 6.0), 8.0 + sin(a) * 8.5))
	draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.48))

	# 升级金色涟漪
	if level_up_flash > 0.0:
		var lt: float = 1.0 - level_up_flash / 0.55
		draw_arc(Vector2(0, -10), radius + 18.0 + lt * 54.0, 0.0, TAU, 40, Color(0.96, 0.84, 0.40, (1.0 - lt) * 0.92), 3.6 * (1.0 - lt * 0.5), true)

	# 嗜血回复脉冲
	if lifesteal_flash > 0.0:
		var a: float = lifesteal_flash / 0.25
		draw_arc(Vector2(0, -8), radius + 14.0 * (1.0 - a * 0.4), 0.0, TAU, 32, Color(0.32, 0.90, 0.56, a * 0.85), 2.8, true)

	# 地面朝向金印（清晰显示瞄准方向，不遮挡人物立绘）
	var base_c: Vector2 = Vector2(0.0, 6.0)
	var tip: Vector2 = base_c + aim_dir * (radius + 19.0)
	var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x)
	var tri: PackedVector2Array = PackedVector2Array([
		tip,
		base_c + aim_dir * (radius + 8.0) + perp * 6.0,
		base_c + aim_dir * (radius + 8.0) - perp * 6.0,
	])
	draw_colored_polygon(tri, Color(0.95, 0.85, 0.52, 0.92))
