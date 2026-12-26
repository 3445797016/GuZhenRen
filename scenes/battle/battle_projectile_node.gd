class_name BattleProjectileNode
extends Node2D
## 对象池投射物节点：大号高亮月光蛊弯月弧刃（支持 fx_moonblade.png 黑底自动 Add 发光）、霜针冰棱与血月猩红月轮。

var gu_id: String = "lunar_blade_gu"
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
var _spin: float = 0.0
var _fx_sprite: Sprite2D = null
var _use_ext_moonblade: bool = false


func _ready() -> void:
	_fx_sprite = Sprite2D.new()
	_fx_sprite.centered = true
	_fx_sprite.visible = false
	add_child(_fx_sprite)


func setup(stats: Dictionary, start_pos: Vector2, dir: Vector2) -> void:
	gu_id = str(stats.get("gu_id", "lunar_blade_gu"))
	position = start_pos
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
	rotation = direction.angle()
	_spin = 0.0
	alive = true

	_use_ext_moonblade = (gu_id == "lunar_blade_gu" and SurvivorAssetLoader.has_external_texture(SurvivorAssetLoader.FILE_FX_MOONBLADE))
	if _fx_sprite != null:
		_fx_sprite.visible = _use_ext_moonblade
		if _use_ext_moonblade:
			var tex: Texture2D = SurvivorAssetLoader.get_moonblade_fx_texture()
			_fx_sprite.texture = tex
			var s: float = 64.0 / maxf(1.0, float(tex.get_height()))
			_fx_sprite.scale = Vector2(s, s)
			if SurvivorAssetLoader.is_moonblade_additive():
				var mat: CanvasItemMaterial = CanvasItemMaterial.new()
				mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				_fx_sprite.material = mat
			else:
				_fx_sprite.material = null
	queue_redraw()


func on_pool_acquire() -> void:
	alive = true


func on_pool_release() -> void:
	alive = false
	hit_ids.clear()


func step(dt: float) -> bool:
	var move_d: float = speed * dt
	position += direction * move_d
	traveled += move_d
	if gu_id == "crimson_blood_moon":
		_spin += dt * 14.0
		rotation = direction.angle() + _spin
		queue_redraw()
	return traveled >= max_range


func get_hit_radius() -> float:
	if gu_id == "crimson_blood_moon":
		return 20.0
	if gu_id == "frost_needle":
		return 11.0
	return 20.0


func _draw() -> void:
	if _use_ext_moonblade:
		return
	match gu_id:
		"frost_needle":
			# 霜针冰棱 + 淡蓝拖尾
			draw_line(Vector2(-36, 0), Vector2(4, 0), Color(0.50, 0.90, 1.0, 0.42), 6.0, true)
			var dart: PackedVector2Array = PackedVector2Array([
				Vector2(18, 0),
				Vector2(-5, -7.0),
				Vector2(-12, 0),
				Vector2(-5, 7.0),
			])
			draw_colored_polygon(dart, Color(0.80, 0.97, 1.0, 1.0))
			draw_polyline(PackedVector2Array([Vector2(18, 0), Vector2(-5, -7.0), Vector2(-12, 0), Vector2(-5, 7.0), Vector2(18, 0)]), Color(0.28, 0.72, 1.0, 1.0), 1.8, true)
		"crimson_blood_moon":
			# 血月猩红旋转月轮
			draw_circle(Vector2.ZERO, 22.0, Color(0.75, 0.08, 0.12, 0.34))
			draw_arc(Vector2.ZERO, 19.0, -PI * 0.65, PI * 0.65, 24, Color(1.0, 0.24, 0.24, 1.0), 6.5, true)
			draw_arc(Vector2.ZERO, 19.0, PI * 0.35, PI * 1.15, 20, Color(0.68, 0.06, 0.10, 0.88), 3.6, true)
			draw_arc(Vector2.ZERO, 16.0, -PI * 0.55, PI * 0.55, 20, Color(1.0, 0.78, 0.70, 0.95), 2.5, true)
		_:
			# 月光蛊：加大加亮弯月弧刃 + 青白灵气拖尾光晕
			draw_arc(Vector2(-24, 0), 28.0, -PI * 0.42, PI * 0.42, 24, Color(0.36, 0.88, 1.0, 0.22), 14.0, true)
			draw_arc(Vector2(-14, 0), 26.0, -PI * 0.46, PI * 0.46, 26, Color(0.56, 0.95, 1.0, 0.42), 10.0, true)
			draw_arc(Vector2(-6, 0), 25.0, -PI * 0.50, PI * 0.50, 28, Color(0.78, 0.98, 1.0, 0.98), 7.5, true)
			draw_arc(Vector2(-4, 0), 25.5, -PI * 0.40, PI * 0.40, 24, Color(1.0, 1.0, 1.0, 1.0), 3.2, true)
