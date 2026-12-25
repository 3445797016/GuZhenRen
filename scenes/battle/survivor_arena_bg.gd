class_name SurvivorArenaBg
extends Node2D
## 暗绿国风石板/林地战场背景：随镜头位置绘制参考网格与苔石点缀，提供清晰移动速度感。

const TILE_SIZE: float = 128.0
const BG_TEX_PATH: String = "res://assets/art/combat_bg.png"

var focus_pos: Vector2 = Vector2.ZERO
var _bg_tex: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists(BG_TEX_PATH):
		_bg_tex = load(BG_TEX_PATH) as Texture2D
	z_index = -10


func update_focus(pos: Vector2) -> void:
	focus_pos = pos
	queue_redraw()


func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280, 720)
	var half: Vector2 = vp * 0.5 + Vector2(TILE_SIZE, TILE_SIZE)
	var top_left: Vector2 = focus_pos - half
	var bottom_right: Vector2 = focus_pos + half

	# 暗绿石板底色
	draw_rect(Rect2(top_left, bottom_right - top_left), Color(0.055, 0.105, 0.092, 1.0), true)

	# 若存在手绘战斗背景，低不透明度居中铺垫提升国风氛围
	if _bg_tex != null:
		var bg_rect: Rect2 = Rect2(focus_pos - vp * 0.5, vp)
		draw_texture_rect(_bg_tex, bg_rect, false, Color(0.45, 0.58, 0.52, 0.24))

	# 滚动石板网格线（随世界坐标对齐）
	var start_x: float = floor(top_left.x / TILE_SIZE) * TILE_SIZE
	var start_y: float = floor(top_left.y / TILE_SIZE) * TILE_SIZE
	var line_col: Color = Color(0.20, 0.34, 0.28, 0.30)
	var accent_col: Color = Color(0.54, 0.50, 0.31, 0.16)

	var x: float = start_x
	while x <= bottom_right.x:
		var is_major: bool = int(abs(round(x / TILE_SIZE))) % 4 == 0
		draw_line(Vector2(x, top_left.y), Vector2(x, bottom_right.y), accent_col if is_major else line_col, 1.5 if is_major else 1.0)
		x += TILE_SIZE

	var y: float = start_y
	while y <= bottom_right.y:
		var is_major_y: bool = int(abs(round(y / TILE_SIZE))) % 4 == 0
		draw_line(Vector2(top_left.x, y), Vector2(bottom_right.x, y), accent_col if is_major_y else line_col, 1.5 if is_major_y else 1.0)
		y += TILE_SIZE

	# 确定性石纹与竹叶点缀（基于网格哈希，不占用 RNG）
	var ix0: int = int(floor(top_left.x / TILE_SIZE))
	var ix1: int = int(ceil(bottom_right.x / TILE_SIZE))
	var iy0: int = int(floor(top_left.y / TILE_SIZE))
	var iy1: int = int(ceil(bottom_right.y / TILE_SIZE))
	for gx: int in range(ix0, ix1):
		for gy: int in range(iy0, iy1):
			var h: int = absi((gx * 73856093) ^ (gy * 19349663))
			if h % 3 == 0:
				var px: float = float(gx) * TILE_SIZE + float((h >> 3) % 96) + 16.0
				var py: float = float(gy) * TILE_SIZE + float((h >> 7) % 96) + 16.0
				draw_circle(Vector2(px, py), 4.0 + float(h % 5), Color(0.11, 0.20, 0.16, 0.45))
			elif h % 5 == 0:
				var lx: float = float(gx) * TILE_SIZE + float((h >> 4) % 92) + 18.0
				var ly: float = float(gy) * TILE_SIZE + float((h >> 8) % 92) + 18.0
				draw_line(Vector2(lx - 7, ly + 3), Vector2(lx + 7, ly - 3), Color(0.27, 0.48, 0.34, 0.42), 2.0)
