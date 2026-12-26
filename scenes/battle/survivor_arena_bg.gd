class_name SurvivorArenaBg
extends Node2D
## 俯视暗绿无缝草地战场背景（彻底移除 combat_bg.png 与调试十字网格，优先加载 ground_grass.png）。

const TILE_SIZE: float = 256.0
const PROP_CELL: float = 160.0

var focus_pos: Vector2 = Vector2.ZERO
var _ground_tex: Texture2D = null
var _mist_clock: float = 0.0


func _ready() -> void:
	_ground_tex = SurvivorAssetLoader.get_ground_texture()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -10


func update_focus(pos: Vector2, dt: float = 0.0) -> void:
	focus_pos = pos
	_mist_clock += dt
	queue_redraw()


func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280, 720)
	var half: Vector2 = vp * 0.5 + Vector2(TILE_SIZE, TILE_SIZE)
	var top_left: Vector2 = focus_pos - half
	var bottom_right: Vector2 = focus_pos + half

	# 无缝俯视草地平铺（按世界坐标对齐，镜头移动顺滑无滑步）
	if _ground_tex != null:
		var sx: float = floor(top_left.x / TILE_SIZE) * TILE_SIZE
		var sy: float = floor(top_left.y / TILE_SIZE) * TILE_SIZE
		var tx: float = sx
		while tx < bottom_right.x:
			var ty: float = sy
			while ty < bottom_right.y:
				draw_texture_rect(_ground_tex, Rect2(tx, ty, TILE_SIZE, TILE_SIZE), false)
				ty += TILE_SIZE
			tx += TILE_SIZE
	else:
		draw_rect(Rect2(top_left, bottom_right - top_left), Color(0.065, 0.132, 0.098, 1.0), true)

	# 稀疏俯视碎石、草簇与枯竹叶（无网格线、低对比不抢视觉焦点）
	var ix0: int = int(floor(top_left.x / PROP_CELL))
	var ix1: int = int(ceil(bottom_right.x / PROP_CELL))
	var iy0: int = int(floor(top_left.y / PROP_CELL))
	var iy1: int = int(ceil(bottom_right.y / PROP_CELL))
	for gx: int in range(ix0, ix1):
		for gy: int in range(iy0, iy1):
			var h: int = absi((gx * 73856093) ^ (gy * 19349663))
			var px: float = float(gx) * PROP_CELL + float((h >> 3) % 120) + 20.0
			var py: float = float(gy) * PROP_CELL + float((h >> 7) % 120) + 20.0
			var kind: int = h % 7
			if kind == 0:
				# 俯视小碎石簇
				draw_circle(Vector2(px + 2, py + 2), 6.0, Color(0.02, 0.05, 0.04, 0.36))
				draw_circle(Vector2(px, py), 5.2, Color(0.16, 0.23, 0.20, 0.72))
				draw_circle(Vector2(px + 7, py + 3), 3.1, Color(0.13, 0.20, 0.17, 0.68))
			elif kind == 2 or kind == 4:
				# 细小三叶草簇
				draw_line(Vector2(px, py + 4), Vector2(px - 4, py - 5), Color(0.16, 0.31, 0.21, 0.56), 1.8, true)
				draw_line(Vector2(px, py + 4), Vector2(px + 1, py - 6), Color(0.19, 0.35, 0.23, 0.58), 1.8, true)
				draw_line(Vector2(px, py + 4), Vector2(px + 5, py - 4), Color(0.15, 0.29, 0.20, 0.54), 1.8, true)
			elif kind == 5:
				# 细长竹落叶
				draw_line(Vector2(px - 6, py + 2), Vector2(px + 6, py - 2), Color(0.28, 0.36, 0.22, 0.42), 2.0, true)

	# 轻微飘动的水墨微尘
	for i: int in range(8):
		var fi: float = float(i)
		var mx: float = focus_pos.x + fmod(fi * 241.0 + _mist_clock * (18.0 + fi * 2.8), vp.x + 220.0) - vp.x * 0.5 - 110.0
		var my: float = focus_pos.y + sin(_mist_clock * 0.45 + fi * 1.9) * vp.y * 0.36
		var mr: float = 2.4 if i % 2 == 0 else 44.0
		var col: Color = Color(0.84, 0.94, 0.86, 0.18) if mr < 10.0 else Color(0.68, 0.84, 0.76, 0.028)
		draw_circle(Vector2(mx, my), mr, col)
