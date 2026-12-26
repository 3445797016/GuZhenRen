class_name SurvivorAssetLoader
extends RefCounted
## 割草模式外部真实 PNG 素材直插加载器（assets/art/survivors/）。
## 优先加载用户放入的 PNG（兼容已导入资源与未导入散落文件），缺失时自动回退至干净水墨剪影（绝不使用圆圈套汉字）。

const ART_DIR: String = "res://assets/art/survivors/"

const FILE_GROUND_GRASS: String = "ground_grass.png"
const FILE_HERO_FANGYUAN: String = "hero_fangyuan.png"
const KEEPER_SIZE: Vector2 = Vector2(1122, 1402)
const FILE_KEEPER_IDLE: String = "hero_keeper_idle.png"
const FILE_KEEPER_WALK: String = "hero_keeper_walk.png"
const HERO_WALK_PREFIX: String = "hero_fangyuan_walk_"
const HERO_WALK_MAX_FRAMES: int = 8
const HERO_WALK_FPS: float = 7.5
const FILE_PORTRAIT_FANGYUAN: String = "portrait_fangyuan.png"
const FILE_ENEMY_WOLF: String = "enemy_wolf.png"
const FILE_ENEMY_BOAR: String = "enemy_boar.png"
const FILE_ENEMY_SKELETON: String = "enemy_skeleton.png"
const FILE_NPC_ELDER: String = "npc_elder.png"
const FILE_FX_MOONBLADE: String = "fx_moonblade.png"

static var _cache: Dictionary = {}
static var _external_flags: Dictionary = {}
static var _moonblade_black_bg: bool = false


## 清空缓存（热更换 PNG 素材或测试时调用）。
static func clear_cache() -> void:
	_cache.clear()
	_external_flags.clear()
	_moonblade_black_bg = false


## 返回某槽位是否成功加载了外部真实 PNG 文件。
static func has_external_texture(filename: String) -> bool:
	if _external_flags.has(filename):
		return bool(_external_flags[filename])
	return _try_load_external(filename) != null


## 获取俯视无缝暗绿草地贴图（优先 ground_grass.png）。
static func get_ground_texture() -> Texture2D:
	var ext: Texture2D = _try_load_external(FILE_GROUND_GRASS)
	if ext != null:
		return ext
	var key: String = "__fallback_ground_grass"
	if _cache.has(key):
		return _cache[key] as Texture2D
	var tex: ImageTexture = _build_clean_grass_texture()
	_cache[key] = tex
	return tex


## 获取主角「方源」精灵图（优先 hero_fangyuan.png，默认朝右，脚底留白少）。
static func get_hero_texture() -> Texture2D:
	var ext: Texture2D = _try_load_external(FILE_HERO_FANGYUAN)
	if ext != null:
		return ext
	var idle: Texture2D = _try_load_external(FILE_KEEPER_IDLE)
	return idle if idle != null else BillboardTextureFactory.get_player_billboard_texture()


## 自定义单图始终优先，避免走动时突然换成另一套人物。
static func get_hero_walk_texture() -> Texture2D:
	if has_external_texture(FILE_HERO_FANGYUAN) or not has_external_texture(FILE_KEEPER_IDLE):
		return null
	return _try_load_external(FILE_KEEPER_WALK)


## 识别内置守蛊人图，外部单图继续使用通用脚底与半身裁切。
static func is_keeper_idle(tex: Texture2D) -> bool:
	return tex != null and tex.get_size() == KEEPER_SIZE and tex == _try_load_external(FILE_KEEPER_IDLE)


## 获取主角「方源」行走序列帧（优先加载连续的 hero_fangyuan_walk_0..N.png，缺失时自动回退单帧 hero_fangyuan.png）。
static func get_hero_walk_frames() -> Array[Texture2D]:
	var key: String = "__hero_walk_frames"
	if _cache.has(key):
		var cached: Array[Texture2D] = _cache[key] as Array[Texture2D]
		return cached.duplicate()
	var frames: Array[Texture2D] = []
	for i: int in range(HERO_WALK_MAX_FRAMES):
		var ext: Texture2D = _try_load_external("%s%d.png" % [HERO_WALK_PREFIX, i])
		if ext == null:
			break
		frames.append(ext)
	if frames.is_empty():
		frames.append(get_hero_texture())
	_cache[key] = frames
	return frames.duplicate()


## 判断主角是否已放入多帧行走序列图。
static func has_external_hero_walk() -> bool:
	return get_hero_walk_frames().size() > 1


## 获取传功长老 NPC 精灵图（优先 npc_elder.png，缺失时回退端正白衣长老水墨剪影）。
static func get_elder_texture() -> Texture2D:
	var ext: Texture2D = _try_load_external(FILE_NPC_ELDER)
	if ext != null:
		return ext
	return BillboardTextureFactory.get_elder_billboard_texture()


## 获取左上角 HUD 主角头像（优先 portrait_fangyuan.png，否则裁切方源半身立绘）。
static func get_hero_portrait_texture() -> Texture2D:
	var ext: Texture2D = _try_load_external(FILE_PORTRAIT_FANGYUAN)
	if ext != null:
		return ext
	var key: String = "__fallback_portrait_fangyuan"
	if _cache.has(key):
		return _cache[key] as Texture2D
	var hero_tex: Texture2D = get_hero_texture()
	if is_keeper_idle(hero_tex):
		var portrait: AtlasTexture = AtlasTexture.new()
		portrait.atlas = hero_tex
		portrait.region = Rect2(398, 25, 362, 362)
		_cache[key] = portrait
		return portrait
	var img: Image = hero_tex.get_image()
	if img != null and not img.is_empty():
		var w: int = img.get_width()
		var h: int = img.get_height()
		var crop_h: int = maxi(16, int(round(float(h) * 0.52)))
		var crop_w: int = mini(w, crop_h)
		var sx: int = maxi(0, (w - crop_w) / 2)
		var sy: int = maxi(0, int(round(float(h) * 0.04)))
		var sub: Image = img.get_region(Rect2i(sx, sy, crop_w, mini(crop_h, h - sy)))
		var out_tex: ImageTexture = ImageTexture.create_from_image(sub)
		_cache[key] = out_tex
		return out_tex
	return hero_tex


## 获取敌人精灵图（按敌人 ID 优先匹配 enemy_wolf / enemy_boar / enemy_skeleton.png，缺失时回退水墨剪影）。
static func get_enemy_texture(enemy_id: String, tier: String, base_color: Color) -> Texture2D:
	var slot: String = _resolve_enemy_slot(enemy_id, tier)
	if not slot.is_empty():
		var ext: Texture2D = _try_load_external(slot)
		if ext != null:
			return ext
	return BattleTextureFactory.get_enemy_texture(enemy_id, tier, base_color)


## 获取月光蛊刀光特效贴图（优先 fx_moonblade.png）。
static func get_moonblade_fx_texture() -> Texture2D:
	var ext: Texture2D = _try_load_external(FILE_FX_MOONBLADE)
	if ext != null:
		return ext
	return BattleTextureFactory.get_projectile_texture("lunar_blade_gu")


## 判定外部 fx_moonblade.png 是否为纯黑底（AI 生图黑底图自动开启 Add 叠加混合）。
static func is_moonblade_additive() -> bool:
	if _try_load_external(FILE_FX_MOONBLADE) == null:
		return false
	return _moonblade_black_bg


static func _resolve_enemy_slot(enemy_id: String, tier: String) -> String:
	if tier == "dummy":
		return ""
	if enemy_id.contains("boar"):
		return FILE_ENEMY_BOAR
	if enemy_id.contains("wolf"):
		return FILE_ENEMY_WOLF
	if enemy_id.contains("bone") or enemy_id.contains("puppet") or enemy_id.contains("skeleton"):
		return FILE_ENEMY_SKELETON
	return ""


static func _try_load_external(filename: String) -> Texture2D:
	var cache_key: String = "__ext_" + filename
	if _cache.has(cache_key):
		return _cache[cache_key] as Texture2D
	if _external_flags.has(filename) and not bool(_external_flags[filename]):
		return null

	var res_path: String = ART_DIR + filename
	var loaded_tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		loaded_tex = load(res_path) as Texture2D
	if loaded_tex == null:
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				loaded_tex = ImageTexture.create_from_image(img)

	_external_flags[filename] = loaded_tex != null
	if loaded_tex != null:
		_cache[cache_key] = loaded_tex
		if filename == FILE_FX_MOONBLADE:
			_moonblade_black_bg = _detect_black_bg(loaded_tex)
	return loaded_tex


static func _detect_black_bg(tex: Texture2D) -> bool:
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return false
	var w: int = img.get_width()
	var h: int = img.get_height()
	var corners: Array[Vector2i] = [
		Vector2i(1, 1),
		Vector2i(maxi(0, w - 2), 1),
		Vector2i(1, maxi(0, h - 2)),
		Vector2i(maxi(0, w - 2), maxi(0, h - 2)),
	]
	for p: Vector2i in corners:
		var c: Color = img.get_pixel(p.x, p.y)
		if c.a < 0.85:
			return false
		if maxf(c.r, maxf(c.g, c.b)) > 0.14:
			return false
	return true


## 干净柔和的无缝俯视暗绿苔原草地（无网格线、无地平线、低噪点高对比，让人物与月刃一眼醒目）。
static func _build_clean_grass_texture() -> ImageTexture:
	var s: int = 256
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y: int in range(s):
		var v: float = float(y) / float(s) * TAU
		for x: int in range(s):
			var u: float = float(x) / float(s) * TAU
			# 周期无缝平滑斑驳（sin/cos 周期保证四边零接缝）
			var wave: float = (
				sin(u) * cos(v) * 0.35
				+ sin(u * 2.0 + 0.9) * sin(v * 2.0 - 0.5) * 0.25
				+ cos(u * 3.0 - v * 2.0) * 0.18
			)
			var grain: float = (_hash2(x, y) - 0.5) * 0.032
			var moss: float = clampf(0.5 + wave * 0.5, 0.0, 1.0)
			var r: float = lerpf(0.056, 0.088, moss) + grain * 0.65
			var g: float = lerpf(0.112, 0.168, moss) + grain
			var b: float = lerpf(0.086, 0.122, moss) + grain * 0.72
			# 极浅细碎草叶点缀
			var tuft_h: int = absi(((x / 3) * 73856093) ^ ((y / 7) * 19349663))
			if tuft_h % 29 == 0 and (x % 3 == 1):
				r += 0.022
				g += 0.044
				b += 0.020
			img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
	return ImageTexture.create_from_image(img)


static func _hash2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(abs(n) % 10000) / 10000.0
