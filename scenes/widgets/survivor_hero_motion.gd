class_name SurvivorHeroMotion
extends RefCounted
## 按实际行进距离换帧。每个角色独立计步，贴图由 SurvivorAssetLoader 共享。

# 原画中身体中线投到地面的坐标，单位为单格像素，避免披风和发带带偏重心。
const IDLE_ROOT: Vector2 = Vector2(574, 1337)
const WALK_ROOTS: Array[Vector2] = [
	Vector2(311, 657), Vector2(282, 660),
	Vector2(311, 656), Vector2(283, 662),
]
const IDLE_HEIGHT: float = 1295.0
const WALK_HEIGHT: float = 622.0
# 两次落脚间约走过 0.68 个身高，中间有一帧抬膝。
const STEP_PER_FRAME: float = 0.34

var _idle: Texture2D = SurvivorAssetLoader.get_hero_texture()
var _walk: Texture2D = SurvivorAssetLoader.get_hero_walk_texture()
var _keeper: bool = SurvivorAssetLoader.is_keeper_idle(_idle)
var _phase: float = 0.0
var _left: bool = false
var _pose: int = -2
var _offset: Vector2
var _height: float


func _init() -> void:
	if _walk != null and (not _keeper or _walk.get_size() != SurvivorAssetLoader.KEEPER_SIZE):
		_walk = null


## 固定竖轴的纸片会在俯视投影中变矮。仅给内置立绘补偿宽度。
func prepare_3d(sprite: Sprite3D, pitch_deg: float, height_m: float) -> void:
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.48
	sprite.shaded = false
	if _keeper:
		sprite.scale.x = cos(deg_to_rad(pitch_deg))
	apply_3d(sprite, Vector2.ZERO, height_m)


## 重开时重新朝右，下一次绘制会强制刷新。
func reset() -> void:
	_left = false
	_phase = 0.0
	_pose = -2


## 2D 精灵以脚底阴影为原点，正 Y 向下。
func apply_2d(sprite: Sprite2D, travel_px: Vector2, height_px: float) -> void:
	if not _advance(travel_px, height_px):
		return
	var grid: int = 2 if _pose >= 0 else 1
	sprite.texture = _walk if _pose >= 0 else _idle
	sprite.hframes = grid
	sprite.vframes = grid
	sprite.frame = maxi(0, _pose)
	sprite.flip_h = _left
	sprite.scale = Vector2.ONE * (height_px / _height)
	sprite.offset = _offset


## 透视场景使用相同的逻辑像素距离，Sprite3D 的正 Y 向上。
func apply_3d(sprite: Sprite3D, travel_px: Vector2, height_m: float) -> void:
	if not _advance(travel_px, height_m / Render3DCoord.PX_TO_M):
		return
	var grid: int = 2 if _pose >= 0 else 1
	sprite.texture = _walk if _pose >= 0 else _idle
	sprite.hframes = grid
	sprite.vframes = grid
	sprite.frame = maxi(0, _pose)
	sprite.flip_h = _left
	sprite.pixel_size = height_m / _height
	sprite.offset = Vector2(_offset.x, -_offset.y)


func _advance(travel_px: Vector2, height_px: float) -> bool:
	var was_left: bool = _left
	var distance: float = travel_px.length()
	if absf(travel_px.x) > distance * 0.08:
		_left = travel_px.x < 0.0
	var pose: int = -1
	if distance > 0.0 and _walk != null:
		_phase = fposmod(_phase + distance / (height_px * STEP_PER_FRAME), float(WALK_ROOTS.size()))
		pose = int(_phase)
	else:
		_phase = 0.0
	if pose == _pose and was_left == _left:
		return false
	_pose = pose
	if pose >= 0:
		_height = WALK_HEIGHT
		_offset = _walk.get_size() * 0.25 - WALK_ROOTS[pose]
	elif _keeper:
		_height = IDLE_HEIGHT
		_offset = _idle.get_size() * 0.5 - IDLE_ROOT
	else:
		_height = float(_idle.get_height())
		_offset = Vector2(0.0, -_height * 0.5)
	if _left:
		_offset.x = -_offset.x
	return true
