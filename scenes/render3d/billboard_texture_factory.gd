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


## 脚边柔和细弧朝向指示纹（替代突兀的黄色尖三角）。
static func get_facing_arc_texture() -> ImageTexture:
	var key: String = "facing_arc"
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
			var ang: float = atan2(dx, dy) # 0 指向 +Z (平面下方)
			var a: float = 0.0
			# 细底环（极淡）
			if absf(r - 0.72) < 0.025:
				a = maxf(a, 0.22 * (1.0 - absf(r - 0.72) / 0.025))
			# 前方柔和月牙导向弧（±42°）
			if absf(ang) < 0.74 and absf(r - 0.76) < 0.055:
				var arc_fade: float = cos(ang / 0.74 * PI * 0.5)
				var rad_fade: float = 1.0 - absf(r - 0.76) / 0.055
				a = maxf(a, arc_fade * rad_fade * 0.92)
			# 前端微小菱点
			if Vector2(dx, dy - 0.90).length() < 0.065:
				a = maxf(a, 0.95)
			if a > 0.0:
				var col: Color = Color(0.56, 0.92, 0.78, a).lerp(Color(0.95, 0.84, 0.48, a), clampf(a, 0.0, 1.0))
				img.set_pixel(x, y, col)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 试炼之门幽青灵涡纹理（严格圆形径向 Alpha 遮罩，旋转绝不露出黑角）。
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
			if r >= 0.94:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var ang: float = atan2(dy, dx)
			var swirl: float = 0.5 + 0.5 * sin(ang * 4.0 - r * 11.5)
			var ring: float = clampf(1.0 - absf(r - 0.72) / 0.14, 0.0, 1.0)
			var core: float = pow(clampf(1.0 - r * 1.15, 0.0, 1.0), 1.4)
			var mask: float = clampf((0.92 - r) / 0.22, 0.0, 1.0)
			var cr: float = 0.08 + swirl * 0.24 + ring * 0.22 + core * 0.72
			var cg: float = 0.36 + swirl * 0.44 + ring * 0.32 + core * 0.58
			var cb: float = 0.34 + swirl * 0.40 + ring * 0.30 + core * 0.38
			var a: float = clampf((0.36 + swirl * 0.34 + ring * 0.26 + core * 0.40) * mask, 0.0, 0.96)
			img.set_pixel(x, y, Color(clampf(cr, 0.0, 1.0), clampf(cg, 0.0, 1.0), clampf(cb, 0.0, 1.0), a))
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


## 传功长老纸片人 Billboard 立绘（端正站立的白袍长须宿老，右手自然持青玉木杖）。
static func get_elder_billboard_texture() -> ImageTexture:
	var key: String = "elder_billboard"
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 128
	var h: int = 160
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var robe_light: Color = Color(0.84, 0.85, 0.80, 1.0)
	var robe_mid: Color = Color(0.68, 0.72, 0.68, 1.0)
	var robe_shade: Color = Color(0.42, 0.49, 0.46, 1.0)
	var sash: Color = Color(0.16, 0.30, 0.25, 1.0)
	var trim: Color = Color(0.82, 0.68, 0.36, 1.0)
	var hair: Color = Color(0.90, 0.91, 0.88, 1.0)
	var skin: Color = Color(0.88, 0.78, 0.66, 1.0)
	var outline: Color = Color(0.10, 0.14, 0.12, 1.0)
	var staff: Color = Color(0.42, 0.30, 0.18, 1.0)
	var jade: Color = Color(0.38, 0.82, 0.68, 1.0)
	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var ax: float = absf(vx)
			var col: Color = Color(0, 0, 0, 0)

			# 黑布靴
			if vy >= 0.89 and vy <= 0.96 and ax > 0.05 and ax < 0.24:
				col = outline

			# 端正长袍主体（略微外扩的垂坠下摆，无夸张梯形）
			if vy >= 0.32 and vy <= 0.91:
				var body_w: float = 0.24 + (vy - 0.32) * 0.14
				# 圆润双肩与自然下垂广袖
				if vy >= 0.33 and vy <= 0.60:
					var sh_curve: float = sin(clampf((vy - 0.32) / 0.28, 0.0, 1.0) * PI)
					body_w = maxf(body_w, 0.27 + sh_curve * 0.13)
				if ax <= body_w:
					var fold: float = clampf(1.0 - ax / maxf(0.1, body_w), 0.0, 1.0)
					col = robe_shade.lerp(robe_mid, fold * 0.85).lerp(robe_light, pow(fold, 1.8) * 0.85)
					# 墨线描边
					if ax > body_w - 0.032 or vy > 0.89:
						col = outline
					# 交领与金边
					if vy >= 0.33 and vy <= 0.50 and absf(ax - (0.50 - vy) * 0.62) < 0.036:
						col = sash
					if vy >= 0.33 and vy <= 0.50 and absf(ax - (0.50 - vy) * 0.62 - 0.035) < 0.018:
						col = trim
					# 墨绿腰封与佩带
					if vy >= 0.54 and vy <= 0.60:
						col = sash
						if absf(vy - 0.57) < 0.010:
							col = trim
					elif vy > 0.60 and vy < 0.82 and absf(vx) < 0.035:
						col = sash
					# 衣褶暗线
					if vy > 0.62 and (absf(vx - 0.14) < 0.016 or absf(vx + 0.14) < 0.016):
						col = robe_shade

			# 右手（与袖口衔接握住拐杖）
			var hand_d: float = Vector2((vx - 0.35) * 1.4, (vy - 0.53) * 1.6).length()
			if hand_d < 0.068:
				col = skin if hand_d < 0.05 else outline

			# 头部、白鬓与银发道冠
			var hd: float = Vector2(vx * 1.15, (vy - 0.22) * 1.32).length()
			if hd <= 0.145:
				col = outline if hd > 0.125 else (hair if vy < 0.18 else skin)
				if vy >= 0.20 and vy <= 0.225 and ax > 0.035 and ax < 0.085:
					col = outline # 慈眉目
			# 银白长须（贴合下巴垂落至胸前）
			if vy >= 0.26 and vy <= 0.44:
				var beard_w: float = 0.095 * (1.0 - (vy - 0.26) / 0.20)
				if ax <= beard_w:
					col = hair if (ax < beard_w - 0.016) else robe_shade
			# 道冠与玉簪
			if vy >= 0.08 and vy <= 0.15 and ax <= 0.085:
				col = sash if ax < 0.07 else outline
			if vy >= 0.115 and vy <= 0.135 and ax <= 0.14:
				col = trim

			# 右手所持青玉木杖（紧贴右手穿过，底端落地至 0.96）
			if vy >= 0.18 and vy <= 0.96 and absf(vx - 0.36) < 0.028:
				col = staff if absf(vx - 0.36) < 0.019 else outline
			# 杖头青玉弯环
			var orb_d: float = Vector2((vx - 0.36) * 1.2, (vy - 0.17) * 1.4).length()
			if orb_d < 0.068:
				col = outline if orb_d > 0.052 else jade

			if col.a > 0.0:
				img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 层次圆润的国风苍松剪影纸片（绝不使用生硬等腰三角形，3 种造型变体）。
static func get_pine_silhouette_texture(variant: int = 0) -> ImageTexture:
	var key: String = "pine_%d" % variant
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = 160
	var h: int = 200
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var trunk_col: Color = Color(0.08, 0.10, 0.09, 1.0)
	var trunk_hi: Color = Color(0.14, 0.17, 0.14, 1.0)
	var leaf_dark: Color = Color(0.045, 0.115, 0.090, 1.0) if variant % 3 == 0 else (Color(0.055, 0.135, 0.108, 1.0) if variant % 3 == 1 else Color(0.038, 0.098, 0.082, 1.0))
	var leaf_hi: Color = leaf_dark.lightened(0.24)
	var flip: float = -1.0 if variant % 2 == 1 else 1.0

	# 每棵树定义 5~6 簇错落云团状松针树冠 [cx, cy, rx, ry]
	var pads: Array[Array] = [
		[0.02 * flip, 0.19, 0.34, 0.12],
		[-0.24 * flip, 0.32, 0.33, 0.13],
		[0.24 * flip, 0.37, 0.32, 0.12],
		[-0.14 * flip, 0.50, 0.36, 0.13],
		[0.20 * flip, 0.56, 0.28, 0.11],
	]
	if variant % 3 == 2:
		pads.append([-0.02 * flip, 0.13, 0.24, 0.09])

	for y: int in range(h):
		var vy: float = float(y) / float(h - 1)
		var curve: float = sin(vy * 4.5 + float(variant) * 1.4) * 0.07 * flip
		for x: int in range(w):
			var vx: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var col: Color = Color(0, 0, 0, 0)

			# 苍劲微曲主干（下部渐粗）
			if vy >= 0.26 and vy <= 0.96:
				var tw: float = 0.045 + (vy - 0.26) * 0.055
				var dx_t: float = vx - curve
				if absf(dx_t) < tw:
					col = trunk_hi if dx_t < 0.0 else trunk_col

			# 横向枝杈连接树冠
			if vy >= 0.34 and vy <= 0.58:
				for p: Array in pads:
					var py: float = float(p[1]) + 0.05
					var px: float = float(p[0]) * 0.65
					if absf(vy - py) < 0.022 and ((px < curve and vx >= px and vx <= curve) or (px >= curve and vx <= px and vx >= curve)):
						col = trunk_col

			# 多层云朵状圆润松针冠
			for pi: int in range(pads.size()):
				var p: Array = pads[pi]
				var dx: float = (vx - float(p[0])) / float(p[2])
				var dy: float = (vy - float(p[1])) / float(p[3])
				# 顶部隆起圆润、底部微平带一点松针起伏
				var wobble: float = sin((vx + float(pi)) * 18.0) * 0.08 + (_hash2(x / 2, y / 2) - 0.5) * 0.14
				var d: float = sqrt(dx * dx + dy * dy)
				var edge_lim: float = 0.98 + wobble - (0.08 if dy > 0.35 else 0.0)
				if d <= edge_lim:
					var shade: float = clampf(0.55 - dy * 0.55 - d * 0.20, 0.0, 1.0)
					col = leaf_dark.lerp(leaf_hi, shade)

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
