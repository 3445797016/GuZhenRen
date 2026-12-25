class_name LobbyCourtyardBg
extends Node2D
## 营地大厅 2.5D 国风暗绿石板庭院地面与围墙渲染器。

const COURTYARD_RECT: Rect2 = Rect2(-540, -320, 1080, 640)
const TILE_W: float = 90.0
const TILE_H: float = 64.0
const BG_TEX_PATH: String = "res://assets/art/combat_bg.png"

var _bg_tex: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists(BG_TEX_PATH):
		_bg_tex = load(BG_TEX_PATH) as Texture2D
	z_index = -10
	queue_redraw()


func _draw() -> void:
	# 外围深墨山雾底色
	draw_rect(Rect2(-1200, -900, 2400, 1800), Color(0.035, 0.068, 0.060, 1.0), true)
	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(-780, -480, 1560, 960), false, Color(0.45, 0.58, 0.52, 0.25))

	# 2.5D 庭院台基立面（下沿厚度）
	var r: Rect2 = COURTYARD_RECT
	draw_rect(Rect2(r.position.x - 14, r.end.y, r.size.x + 28, 30), Color(0.09, 0.14, 0.12, 1.0), true)
	draw_rect(Rect2(r.position.x - 14, r.end.y, r.size.x + 28, 6), Color(0.22, 0.30, 0.26, 1.0), true)

	# 庭院石板地面
	draw_rect(r, Color(0.08, 0.14, 0.12, 0.96), true)
	var x: float = r.position.x
	var col_i: int = 0
	while x < r.end.x - 0.1:
		var y: float = r.position.y
		var row_i: int = 0
		while y < r.end.y - 0.1:
			var tile_r: Rect2 = Rect2(x + 2, y + 2, TILE_W - 4, TILE_H - 4)
			var shade: float = 0.014 if (col_i + row_i) % 2 == 0 else -0.008
			draw_rect(tile_r, Color(0.11 + shade, 0.18 + shade, 0.15 + shade, 1.0), true)
			y += TILE_H
			row_i += 1
		x += TILE_W
		col_i += 1

	# 中央青铜八角阵纹引导玩家视线到试炼之门
	draw_arc(Vector2(0, -10), 108.0, 0.0, TAU, 48, Color(0.54, 0.50, 0.31, 0.38), 2.2, true)
	draw_arc(Vector2(0, -10), 82.0, 0.0, TAU, 36, Color(0.32, 0.58, 0.48, 0.32), 1.4, true)
	draw_line(Vector2(0, -240), Vector2(0, 120), Color(0.54, 0.50, 0.31, 0.22), 16.0)

	# 庭院石栏边墙（北墙立面 + 四边金边压顶）
	draw_rect(Rect2(r.position.x - 16, r.position.y - 42, r.size.x + 32, 42), Color(0.12, 0.19, 0.17, 1.0), true)
	draw_rect(Rect2(r.position.x - 16, r.position.y - 48, r.size.x + 32, 8), Color(0.24, 0.33, 0.28, 1.0), true)
	draw_rect(r, Color(0.56, 0.50, 0.32, 0.72), false, 3.0)

	# 四角竹丛与石灯点缀
	for corner: Vector2 in [
		Vector2(r.position.x + 38, r.position.y + 34),
		Vector2(r.end.x - 38, r.position.y + 34),
		Vector2(r.position.x + 38, r.end.y - 34),
		Vector2(r.end.x - 38, r.end.y - 34),
	]:
		draw_circle(corner, 26.0, Color(0.95, 0.76, 0.34, 0.14))
		draw_circle(corner, 9.0, Color(0.20, 0.30, 0.25, 1.0))
		draw_circle(corner + Vector2(0, -4), 4.5, Color(0.98, 0.80, 0.40, 0.90))
