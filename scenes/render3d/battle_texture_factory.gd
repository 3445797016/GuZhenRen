class_name BattleTextureFactory
extends RefCounted
## 3D 战斗专用程序化纸片人与特效纹理工厂（全局缓存，零外部依赖，适配 gl_compatibility）。

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


## 暗绿荒原石板/草地战斗地面（无缝平铺，适合 UV 滚动）。
static func get_battle_ground_texture() -> ImageTexture:
	var key: String = "battle_ground"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 256
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y: int in range(s):
		for x: int in range(s):
			var n: float = _hash2(x, y)
			var tile_x: int = x % 64
			var tile_y: int = y % 64
			var tile_id: float = _hash2((x / 64) * 19 + 5, (y / 64) * 31 + 11)
			var seam: bool = tile_x == 0 or tile_y == 0
			var grass: bool = _hash2(x / 4, y / 4) > 0.72 and (tile_x < 10 or tile_y < 10)
			var r: float = 0.082 + (tile_id - 0.5) * 0.022 + (n - 0.5) * 0.018
			var g: float = 0.145 + (tile_id - 0.5) * 0.030 + (n - 0.5) * 0.024
			var b: float = 0.118 + (tile_id - 0.5) * 0.022 + (n - 0.5) * 0.018
			if seam:
				r -= 0.030
				g -= 0.042
				b -= 0.035
			elif grass:
				g += 0.045
				r -= 0.008
			img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 敌人纸片人剪影纹理（按 ID / 品阶区分造型，配高对比墨线与亮眼）。
static func get_enemy_texture(enemy_id: String, tier: String, base_color: Color) -> ImageTexture:
	var key: String = "enemy_%s_%s" % [enemy_id, tier]
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 96
	var h: int = 96
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var dark: Color = base_color.darkened(0.55)
	var light: Color = base_color.lightened(0.28)
	var eye_col: Color = Color(1.0, 0.88, 0.34, 1.0) if tier == "boss" else (Color(0.55, 0.94, 1.0, 1.0) if enemy_id == "enemy_frost_wolf_elite" else Color(1.0, 0.32, 0.24, 1.0))

	if tier == "dummy":
		_paint_dummy(img, w, h)
	elif enemy_id.contains("wolf"):
		_paint_wolf(img, w, h, base_color, dark, light, eye_col, tier == "boss")
	elif enemy_id.contains("boar"):
		_paint_boar(img, w, h, base_color, dark, light, eye_col)
	elif enemy_id.contains("bat"):
		_paint_bat(img, w, h, base_color, dark, light, eye_col)
	elif enemy_id.contains("spider"):
		_paint_spider(img, w, h, base_color, dark, light)
	else:
		_paint_puppet(img, w, h, base_color, dark, light, eye_col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 浮空投射物无光照贴图（月光蛊 / 霜针虫 / 血月蛊）。
static func get_projectile_texture(gu_id: String) -> ImageTexture:
	var key: String = "proj_" + gu_id
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 96
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	for y: int in range(s):
		for x: int in range(s):
			var nx: float = (float(x) - c) / c
			var ny: float = (float(y) - c) / c
			var col: Color = Color(0, 0, 0, 0)
			if gu_id == "frost_needle":
				# 指向 +Y（或随 Quad 旋转对齐飞行方向）的锐利冰晶箭矢
				var tip_w: float = maxf(0.0, (0.90 - absf(ny)) * 0.34)
				if ny > -0.78 and ny < 0.88 and absf(nx) < (0.26 * (1.0 - maxf(0.0, ny) / 0.88) if ny >= 0.0 else tip_w):
					var core: float = 1.0 - absf(nx) / 0.24
					col = Color(0.32, 0.78, 1.0, 0.92).lerp(Color(0.95, 1.0, 1.0, 1.0), clampf(core, 0.0, 1.0))
				elif absf(nx) < 0.07 and ny < -0.15 and ny > -0.96:
					col = Color(0.55, 0.90, 1.0, clampf(1.0 + ny, 0.0, 0.65))
			elif gu_id == "crimson_blood_moon":
				# 猩红旋转血月双刃环
				var r: float = sqrt(nx * nx + ny * ny)
				var ang: float = atan2(ny, nx)
				if r > 0.42 and r < 0.88:
					var blade: float = smoothstep(0.42, 0.60, r) * (1.0 - smoothstep(0.74, 0.88, r))
					var cut: float = 0.5 + 0.5 * sin(ang * 2.0 + 0.6)
					if cut > 0.18:
						col = Color(0.72, 0.08, 0.12, blade * 0.92).lerp(Color(1.0, 0.56, 0.48, blade), clampf((r - 0.58) * 3.0, 0.0, 0.85))
				elif r <= 0.42:
					col = Color(0.78, 0.10, 0.14, (0.42 - r) * 0.85)
			else:
				# 月光蛊青白新月刃（前凸指向 +Y）
				var d_out: float = Vector2(nx, ny - 0.12).length()
				var d_in: float = Vector2(nx, ny + 0.18).length()
				if d_out < 0.82 and d_in > 0.54 and ny > -0.15:
					var edge: float = clampf((d_in - 0.54) / 0.24, 0.0, 1.0)
					col = Color(0.56, 0.94, 1.0, 0.96).lerp(Color(1.0, 1.0, 1.0, 1.0), edge * 0.78)
				elif d_out < 0.92 and d_in > 0.48 and ny > -0.22:
					col = Color(0.48, 0.92, 0.98, 0.32)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 精英/首领脚底强化光环贴图。
static func get_tier_aura_texture(tier: String) -> ImageTexture:
	var key: String = "tier_aura_" + tier
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 128
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	var base: Color = Color(0.98, 0.30, 0.22, 1.0) if tier == "boss" else Color(0.96, 0.82, 0.34, 1.0)
	for y: int in range(s):
		for x: int in range(s):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var a: float = 0.0
			if absf(r - 0.84) < 0.07:
				a = (1.0 - absf(r - 0.84) / 0.07) * 0.88
			elif tier == "boss" and r > 0.58 and r < 0.72 and sin(ang * 8.0) > 0.35:
				a = 0.65
			if a > 0.0:
				img.set_pixel(x, y, Color(base.r, base.g, base.b, a))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## AoE 爆环/升级涟漪通用圆环纹理。
static func get_aoe_ring_texture() -> ImageTexture:
	var key: String = "aoe_ring"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 128
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	for y: int in range(s):
		for x: int in range(s):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var r: float = sqrt(dx * dx + dy * dy)
			var a: float = 0.0
			if r > 0.68 and r < 0.96:
				a = 1.0 - absf(r - 0.82) / 0.14
			elif r <= 0.68:
				a = (r / 0.68) * 0.18
			if a > 0.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 战场地面参照物剪影（0 = 青石碎岩，1 = 枯竹草丛）。
static func get_ground_prop_texture(variant: int) -> ImageTexture:
	var key: String = "ground_prop_%d" % variant
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 64
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y: int in range(s):
		var vy: float = float(y) / float(s - 1)
		for x: int in range(s):
			var vx: float = (float(x) / float(s - 1)) * 2.0 - 1.0
			var col: Color = Color(0, 0, 0, 0)
			if variant % 2 == 0:
				# 碎青石块
				var d1: float = Vector2((vx + 0.16) * 1.35, (vy - 0.66) * 2.1).length()
				var d2: float = Vector2((vx - 0.34) * 2.1, (vy - 0.74) * 2.7).length()
				if d1 < 0.56 or d2 < 0.42:
					col = Color(0.16, 0.24, 0.21, 1.0) if vy < 0.62 else Color(0.09, 0.14, 0.12, 1.0)
			else:
				# 墨绿草簇
				if vy > 0.25 and vy < 0.92:
					for blade: float in [-0.45, -0.15, 0.18, 0.42]:
						var bx: float = blade + (0.92 - vy) * blade * 0.6
						if absf(vx - bx) < 0.075 * vy:
							col = Color(0.14, 0.28, 0.20, 1.0) if vy < 0.65 else Color(0.07, 0.16, 0.12, 1.0)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _paint_wolf(img: Image, w: int, h: int, base: Color, dark: Color, light: Color, eye: Color, boss: bool) -> void:
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			# 狼躯体与前爪
			if Vector2(vx * 1.15, (vy - 0.62) * 1.35).length() < 0.44:
				col = base.lerp(dark, clampf((vy - 0.50) * 1.8, 0.0, 0.85))
			# 头部与尖耳
			if Vector2(vx * 1.25, (vy - 0.34) * 1.45).length() < 0.32:
				col = light if vy < 0.32 else base
			if vy > 0.10 and vy < 0.30 and ax > 0.12 and ax < 0.36 and (0.30 - vy) > (ax - 0.24) * 0.9:
				col = dark
			if boss and vy > 0.06 and vy < 0.18 and ax < 0.22:
				col = Color(0.95, 0.78, 0.32, 1.0)
			# 双爪
			if vy >= 0.74 and vy <= 0.95 and ax > 0.10 and ax < 0.32:
				col = dark
			# 凶眸
			if Vector2((ax - 0.11) * 1.6, (vy - 0.32) * 2.4).length() < 0.065:
				col = eye
			if col.a > 0.0:
				img.set_pixel(x, y, col)


static func _paint_boar(img: Image, w: int, h: int, base: Color, dark: Color, light: Color, eye: Color) -> void:
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			if Vector2(vx * 0.92, (vy - 0.58) * 1.25).length() < 0.52:
				col = base.lerp(dark, clampf((vy - 0.45) * 1.6, 0.0, 0.85))
				if vy < 0.34 and ax < 0.28:
					col = light
			if vy >= 0.80 and vy <= 0.95 and ax > 0.16 and ax < 0.42:
				col = dark
			# 獠牙
			if vy > 0.48 and vy < 0.68 and absf(ax - 0.30 - (0.68 - vy) * 0.45) < 0.055:
				col = Color(0.96, 0.92, 0.80, 1.0)
			if Vector2((ax - 0.15) * 1.8, (vy - 0.45) * 2.5).length() < 0.06:
				col = eye
			if col.a > 0.0:
				img.set_pixel(x, y, col)


static func _paint_bat(img: Image, w: int, h: int, base: Color, dark: Color, _light: Color, eye: Color) -> void:
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			var wing_top: float = 0.26 + ax * 0.12
			var wing_bot: float = 0.56 + sin(ax * 12.0) * 0.08
			if ax > 0.12 and ax < 0.94 and vy > wing_top and vy < wing_bot:
				col = dark if vy > wing_top + 0.08 else base
			if Vector2(vx * 1.6, (vy - 0.48) * 1.6).length() < 0.30:
				col = base
			if Vector2((ax - 0.08) * 2.0, (vy - 0.43) * 2.5).length() < 0.055:
				col = eye
			if col.a > 0.0:
				img.set_pixel(x, y, col)


static func _paint_spider(img: Image, w: int, h: int, base: Color, dark: Color, light: Color) -> void:
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			# 四对步足
			if ax > 0.22 and ax < 0.86:
				for ly: float in [0.38, 0.50, 0.62, 0.74]:
					if absf(vy - ly - (ax - 0.38) * 0.28) < 0.045:
						col = dark
			if Vector2(vx * 1.15, (vy - 0.54) * 1.35).length() < 0.38:
				col = base
				if absf(vx) < 0.09 and vy > 0.40 and vy < 0.68:
					col = Color(0.56, 0.98, 0.48, 1.0) if int(y / 6) % 2 == 0 else light
			if col.a > 0.0:
				img.set_pixel(x, y, col)


static func _paint_puppet(img: Image, w: int, h: int, base: Color, dark: Color, light: Color, eye: Color) -> void:
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			if vy >= 0.38 and vy <= 0.92 and ax < 0.34:
				col = dark if int(y / 8) % 2 == 0 else base
			if Vector2(vx * 1.3, (vy - 0.28) * 1.45).length() < 0.28:
				col = light
			if Vector2((ax - 0.10) * 1.9, (vy - 0.28) * 2.2).length() < 0.065:
				col = eye
			if col.a > 0.0:
				img.set_pixel(x, y, col)


static func _paint_dummy(img: Image, w: int, h: int) -> void:
	var wood: Color = Color(0.56, 0.40, 0.22, 1.0)
	var wood_dk: Color = Color(0.32, 0.22, 0.12, 1.0)
	var straw: Color = Color(0.84, 0.72, 0.44, 1.0)
	var red: Color = Color(0.88, 0.26, 0.22, 1.0)
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			if vy >= 0.12 and vy <= 0.95 and ax < 0.13:
				col = wood_dk if vx > 0.02 else wood
			if vy >= 0.34 and vy <= 0.44 and ax < 0.62:
				col = wood
			if vy >= 0.84 and vy <= 0.95 and ax < 0.40:
				col = wood_dk
			var td: float = Vector2(vx, (vy - 0.38) * 1.05).length()
			if td < 0.32:
				col = red if (td < 0.10 or (td > 0.20 and td < 0.27)) else straw
			if col.a > 0.0:
				img.set_pixel(x, y, col)


static func _hash2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(abs(n) % 10000) / 10000.0
