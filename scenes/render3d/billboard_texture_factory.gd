class_name BillboardTextureFactory
extends RefCounted
## 程序化 3D/Billboard 纹理工厂与全局缓存（适配 gl_compatibility，零外部新增资源依赖）。

static var _cache: Dictionary = {}


## 清空缓存（测试或热重载时使用）。
static func clear_cache() -> void:
	_cache.clear()


## 青茅山墨绿青石地砖（无缝平铺）。
static func get_stone_paver_texture() -> ImageTexture:
	var key: String = "stone_paver"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var tile_w: int = 64
	var tile_h: int = 64
	for y: int in range(h):
		for x: int in range(w):
			var row: int = y / tile_h
			var ox: int = (x + (row % 2) * (tile_w / 2)) % w
			var lx: int = ox % tile_w
			var ly: int = y % tile_h
			var col_i: int = ox / tile_w
			var mortar: bool = lx < 2 or ly < 2 or lx >= tile_w - 1 or ly >= tile_h - 1
			var bevel_hi: bool = not mortar and (lx == 2 or ly == 2)
			var bevel_lo: bool = not mortar and (lx == tile_w - 2 or ly == tile_h - 2)
			var hash_v: float = _hash2(x, y)
			var tile_hash: float = _hash2(col_i * 13 + 7, row * 29 + 3)
			if mortar:
				img.set_pixel(x, y, Color(0.045, 0.082, 0.072, 1.0))
			else:
				var base_r: float = 0.115 + (tile_hash - 0.5) * 0.032 + (hash_v - 0.5) * 0.018
				var base_g: float = 0.185 + (tile_hash - 0.5) * 0.042 + (hash_v - 0.5) * 0.022
				var base_b: float = 0.155 + (tile_hash - 0.5) * 0.034 + (hash_v - 0.5) * 0.020
				if bevel_hi:
					base_r += 0.055
					base_g += 0.070
					base_b += 0.055
				elif bevel_lo:
					base_r -= 0.035
					base_g -= 0.040
					base_b -= 0.035
				# 砖缝苔痕
				if (lx <= 5 or ly <= 5) and hash_v > 0.72:
					base_g += 0.065
					base_r -= 0.015
				img.set_pixel(x, y, Color(clampf(base_r, 0.0, 1.0), clampf(base_g, 0.0, 1.0), clampf(base_b, 0.0, 1.0), 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 抬高石台立面岩壁纹理（水平层理 + 青苔）。
static func get_cliff_wall_texture() -> ImageTexture:
	var key: String = "cliff_wall"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 128
	var h: int = 128
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in range(h):
		var vy: float = float(y) / float(h)
		var band: int = y / 22
		for x: int in range(w):
			var seam_h: bool = (y % 22) < 2
			var ox: int = (x + (band % 2) * 20) % w
			var seam_v: bool = (ox % 40) < 2
			var n: float = _hash2(x, y)
			var grad: float = 1.0 - vy * 0.42
			var col: Color
			if seam_h or seam_v:
				col = Color(0.03, 0.055, 0.05, 1.0)
			else:
				var moss: float = maxf(0.0, 1.0 - vy * 4.0) * (0.35 if n > 0.55 else 0.0)
				col = Color(
					clampf((0.10 + (n - 0.5) * 0.035) * grad, 0.0, 1.0),
					clampf((0.16 + (n - 0.5) * 0.045) * grad + moss * 0.14, 0.0, 1.0),
					clampf((0.14 + (n - 0.5) * 0.040) * grad, 0.0, 1.0),
					1.0
				)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 脚底柔和椭圆接触投影。
static func get_shadow_ellipse_texture() -> ImageTexture:
	var key: String = "shadow_ellipse"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 64
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	for y: int in range(s):
		for x: int in range(s):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var r: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf((1.0 - r) * 1.45, 0.0, 1.0)
			a = a * a * 0.58
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 暖色石灯地面光晕。
static func get_lamp_glow_texture() -> ImageTexture:
	var key: String = "lamp_glow"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 96
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	for y: int in range(s):
		for x: int in range(s):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var r: float = sqrt(dx * dx + dy * dy)
			var a: float = pow(clampf(1.0 - r, 0.0, 1.0), 2.1) * 0.42
			img.set_pixel(x, y, Color(0.98, 0.74, 0.34, a))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 中央青铜八角阵纹贴花。
static func get_rune_ring_texture() -> ImageTexture:
	var key: String = "rune_ring"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 256
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	var bronze: Color = Color(0.76, 0.64, 0.36, 0.62)
	var jade: Color = Color(0.32, 0.76, 0.60, 0.50)
	for y: int in range(s):
		for x: int in range(s):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var col: Color = Color(0, 0, 0, 0)
			if absf(r - 0.90) < 0.025 or absf(r - 0.76) < 0.015:
				col = bronze
			elif absf(r - 0.56) < 0.018:
				col = jade
			elif absf(r - 0.24) < 0.016:
				col = bronze
			elif r < 0.90 and r > 0.76 and absf(sin(ang * 8.0)) < 0.08:
				col = bronze
			elif r < 0.56 and r > 0.24 and absf(cos(ang * 4.0)) < 0.06:
				col = jade
			# 八角菱形符框
			var oct_r: float = maxf(absf(dx), absf(dy))
			var diag_r: float = (absf(dx) + absf(dy)) * 0.7071
			if absf(maxf(oct_r, diag_r) - 0.66) < 0.014:
				col = Color(0.84, 0.72, 0.42, 0.52)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 地面交互提示金环。
static func get_interact_ring_texture() -> ImageTexture:
	var key: String = "interact_ring"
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
			var ang: float = atan2(dy, dx)
			var ring: float = 0.0
			if absf(r - 0.88) < 0.05:
				ring = 1.0 - absf(r - 0.88) / 0.05
			elif r < 0.82 and r > 0.68 and sin(ang * 12.0) > 0.2:
				ring = 0.42
			if ring > 0.0:
				img.set_pixel(x, y, Color(0.96, 0.82, 0.42, ring * 0.85))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 试炼之门幽青灵涡纹理。
static func get_portal_vortex_texture() -> ImageTexture:
	var key: String = "portal_vortex"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var s: int = 192
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c: float = (s - 1) * 0.5
	for y: int in range(s):
		for x: int in range(s):
			var dx: float = (float(x) - c) / c
			var dy: float = (float(y) - c) / c
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var swirl: float = 0.5 + 0.5 * sin(ang * 4.0 + r * 12.0)
			var edge: float = clampf(1.0 - maxf(absf(dx), absf(dy)) * 0.92, 0.0, 1.0)
			var core: float = clampf(1.0 - r * 1.15, 0.0, 1.0)
			var cr: float = 0.10 + swirl * 0.26 + core * 0.72
			var cg: float = 0.34 + swirl * 0.50 + core * 0.55
			var cb: float = 0.30 + swirl * 0.42 + core * 0.32
			img.set_pixel(x, y, Color(clampf(cr, 0.0, 1.0), clampf(cg, 0.0, 1.0), clampf(cb, 0.0, 1.0), clampf(0.55 + edge * 0.45, 0.0, 0.96)))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 石碑碑面符文贴图（codex / heart）。
static func get_stele_rune_texture(glyph_kind: String) -> ImageTexture:
	var key: String = "stele_rune_" + glyph_kind
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 96
	var h: int = 160
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var accent: Color = Color(0.45, 0.90, 0.96, 0.95) if glyph_kind == "codex" else Color(0.96, 0.80, 0.38, 0.95)
	for y: int in range(h):
		for x: int in range(w):
			var nx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ny: float = (float(y) / float(h - 1)) * 2.0 - 1.0
			var col: Color = Color(0, 0, 0, 0)
			# 外框铭线
			if (absf(nx) > 0.76 and absf(nx) < 0.84 and absf(ny) < 0.86) or (absf(ny) > 0.80 and absf(ny) < 0.86 and absf(nx) < 0.84):
				col = Color(accent.r, accent.g, accent.b, 0.72)
			if glyph_kind == "codex":
				# 图鉴之目 + 卷轴横纹
				var eye_d: float = absf(ny + 0.18) + (nx * nx) * 0.85
				if absf(eye_d - 0.24) < 0.055 and absf(nx) < 0.56:
					col = accent
				if Vector2(nx, ny + 0.18).length() < 0.11:
					col = Color(0.92, 0.99, 1.0, 0.98)
				if ny > 0.18 and ny < 0.62 and absf(nx) < 0.48 and (int(y / 14) % 2 == 0):
					col = Color(accent.r, accent.g, accent.b, 0.62)
			else:
				# 道心棱印
				var d: float = absf(nx) * 0.9 + absf(ny + 0.10) * 0.75
				if absf(d - 0.44) < 0.06 or absf(d - 0.22) < 0.05:
					col = accent
				if d < 0.10:
					col = Color(1.0, 0.95, 0.75, 0.98)
				if absf(nx) < 0.045 and ny > -0.68 and ny < 0.66:
					col = Color(accent.r, accent.g, accent.b, 0.70)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 纸片人主角「方源」Billboard 立绘（国风墨绿玄袍 + 金边腰封 + 黑发束冠）。
static func get_player_billboard_texture() -> ImageTexture:
	var key: String = "player_billboard"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 128
	var h: int = 160
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var robe_dark: Color = Color(0.08, 0.18, 0.15, 1.0)
	var robe_mid: Color = Color(0.12, 0.29, 0.23, 1.0)
	var robe_hi: Color = Color(0.24, 0.48, 0.39, 1.0)
	var gold: Color = Color(0.92, 0.78, 0.42, 1.0)
	var skin: Color = Color(0.90, 0.81, 0.69, 1.0)
	var hair: Color = Color(0.07, 0.09, 0.10, 1.0)
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1) # 0 顶 -> 1 底
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			# 长袍主体（下摆略阔，衣袂飘逸）
			if vy >= 0.34 and vy <= 0.96:
				var hem_w: float = 0.24 + (vy - 0.34) * 0.42
				if vy > 0.38 and vy < 0.66:
					hem_w = maxf(hem_w, 0.38 + sin((vy - 0.38) * 10.0) * 0.12) # 广袖
				if ax <= hem_w:
					var shade: float = clampf(1.0 - ax / maxf(0.1, hem_w), 0.0, 1.0)
					col = robe_dark.lerp(robe_mid, shade)
					if ax > hem_w - 0.055:
						col = gold if (vy > 0.88 or vy < 0.40) else robe_hi
					# 交领与金腰带
					if vy > 0.34 and vy < 0.56 and absf(ax - (0.56 - vy) * 0.55) < 0.038:
						col = gold
					if vy > 0.57 and vy < 0.63:
						col = gold
					elif vy >= 0.63 and ax < 0.06:
						col = Color(0.76, 0.60, 0.28, 1.0)
					# 中线深褶
					if vy > 0.63 and absf(vx - sin(vy * 9.0) * 0.05) < 0.025:
						col = robe_dark
			# 颈部与头部
			var head_d: float = Vector2(vx * 1.15, (vy - 0.24) * 1.25).length()
			if head_d <= 0.145:
				col = skin
				# 刘海/发鬓
				if vy < 0.22 or ax > 0.105:
					col = hair
			# 长发披肩
			if vy >= 0.16 and vy <= 0.48 and ax <= 0.21 - (vy - 0.16) * 0.10 and col.a == 0.0:
				col = hair
			# 发冠
			if vy >= 0.08 and vy <= 0.145 and ax <= 0.075:
				col = hair
			if vy >= 0.105 and vy <= 0.13 and ax <= 0.15:
				col = gold
			if col.a > 0.0:
				# 柔和纸片描边亮色
				img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 传功长老纸片人 Billboard 立绘。
static func get_elder_billboard_texture() -> ImageTexture:
	var key: String = "elder_billboard"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 128
	var h: int = 160
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var robe: Color = Color(0.18, 0.28, 0.26, 1.0)
	var robe_hi: Color = Color(0.32, 0.46, 0.42, 1.0)
	var trim: Color = Color(0.84, 0.72, 0.42, 1.0)
	var hair: Color = Color(0.76, 0.78, 0.75, 1.0)
	var skin: Color = Color(0.86, 0.77, 0.65, 1.0)
	var staff: Color = Color(0.46, 0.34, 0.20, 1.0)
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)
			if vy >= 0.35 and vy <= 0.96:
				var hw: float = 0.26 + (vy - 0.35) * 0.38
				if ax <= hw:
					col = robe.lerp(robe_hi, clampf(1.0 - ax / hw, 0.0, 1.0) * 0.7)
					if ax > hw - 0.05 or (vy > 0.56 and vy < 0.62):
						col = trim
			# 长须
			if vy >= 0.28 and vy <= 0.48 and ax <= 0.10 * (1.0 - (vy - 0.28) * 2.2):
				col = hair
			# 头部与冠
			var hd: float = Vector2(vx * 1.15, (vy - 0.23) * 1.25).length()
			if hd <= 0.14:
				col = hair if vy < 0.20 else skin
			if vy >= 0.09 and vy <= 0.15 and ax <= 0.085:
				col = Color(0.16, 0.24, 0.22, 1.0)
			if vy >= 0.12 and vy <= 0.145 and ax <= 0.13:
				col = trim
			# 右侧青玉拐杖
			if vy >= 0.18 and vy <= 0.96 and absf(vx - 0.48) < 0.032:
				col = staff
			if Vector2(vx - 0.48, (vy - 0.17) * 1.1).length() < 0.065:
				col = Color(0.42, 0.88, 0.72, 1.0)
			if col.a > 0.0:
				img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 简化国风松柏剪影纸片（悬崖外围景深）。
static func get_pine_silhouette_texture(variant: int = 0) -> ImageTexture:
	var key: String = "pine_%d" % variant
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 160
	var h: int = 224
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var trunk_col: Color = Color(0.06, 0.09, 0.08, 1.0)
	var leaf_dark: Color = Color(0.05, 0.13, 0.10, 1.0) if variant % 2 == 0 else Color(0.06, 0.15, 0.12, 1.0)
	var leaf_hi: Color = Color(0.11, 0.24, 0.19, 1.0)
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		var sway: float = sin(vy * 5.0 + float(variant) * 1.7) * 0.08
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var col: Color = Color(0, 0, 0, 0)
			if vy >= 0.45 and absf(vx - sway * 0.5) < 0.065:
				col = trunk_col
			for tier: int in range(4):
				var ty: float = 0.16 + float(tier) * 0.17
				var tw: float = 0.28 + float(tier) * 0.16
				var cx: float = sway * (0.6 if tier % 2 == 0 else -0.5)
				var dy: float = (vy - ty) / 0.13
				var dx: float = (vx - cx) / tw
				if dy >= -0.6 and dy <= 1.0 and absf(dx) <= (0.62 + dy * 0.55):
					var n: float = _hash2(x + tier * 17, y)
					if n > 0.18 or absf(dx) < 0.72:
						col = leaf_dark.lerp(leaf_hi, clampf(0.45 - dy * 0.55, 0.0, 1.0))
			if col.a > 0.0:
				img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 远山墨绿喀斯特峰峦剪影（下沿渐隐入雾）。
static func get_mountain_ridge_texture(variant: int = 0) -> ImageTexture:
	var key: String = "mountain_ridge_%d" % variant
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 512
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var f0: float = float(variant) * 1.4
	for x: int in range(w):
		var u: float = float(x) / float(w - 1)
		var peak: float = 0.58
		peak -= exp(-pow((u - 0.24) * 5.2, 2.0)) * (0.42 + 0.06 * sin(f0))
		peak -= exp(-pow((u - 0.52) * 3.8, 2.0)) * (0.50 - 0.05 * cos(f0))
		peak -= exp(-pow((u - 0.78) * 5.5, 2.0)) * 0.36
		peak += sin(u * 26.0 + f0) * 0.025 + sin(u * 53.0) * 0.012
		var edge_fade: float = clampf(minf(u, 1.0 - u) * 5.0, 0.0, 1.0)
		for y: int in range(h):
			var v: float = float(y) / float(h - 1)
			if v < peak:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				var depth: float = clampf((v - peak) / maxf(0.1, 1.0 - peak), 0.0, 1.0)
				var base_col: Color = Color(0.055, 0.125, 0.108, 1.0)
				var mist_col: Color = Color(0.075, 0.145, 0.125, 0.0)
				var col: Color = base_col.lerp(mist_col, pow(depth, 1.25))
				col.a = (1.0 - pow(depth, 1.6)) * edge_fade * 0.88
				img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _hash2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(abs(n) % 10000) / 10000.0
