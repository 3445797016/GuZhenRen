class_name QingmaoStage
extends Control
## 使用两张四格画卷。图、光照、雨丝与月刃共用同一坐标系。

const SHEETS: Array[Texture2D] = [
	preload("res://assets/art/qingmao.png"), preload("res://assets/art/academy.png")
]
const FRAME: Rect2 = Rect2(0, 0, 1280, 720)
const GOLD: Color = Color("eaca8c")
const JADE: Color = Color("8af4e6")
const AIM_X: float = 900.0
var run: QingmaoRun
var clock: float = 0.0
var frozen: bool = false
var art: int = -1
var _blade_age: float = 1.0
var _blade_y: float = 0.0
var _fade: float = 0.0


## 场景改变时复位计时器。
func show_plate(id: int) -> void:
	if id != art:
		_fade = 0.28
	art = id
	clock = 0.0
	queue_redraw()


## 在当前瞄准高度画出月刃。
func slash(feint: bool = false) -> void:
	_blade_y = 18.0 if feint else run.aim_y(clock) * 720.0
	_blade_age = 0.0


func _process(delta: float) -> void:
	if frozen:
		return
	var was_fading: bool = _fade > 0.0
	clock += delta
	_blade_age += delta
	_fade = maxf(0.0, _fade - delta)
	if art in [0, 1, 2, 3, 7] or was_fading or _blade_age < 0.35:
		queue_redraw()


func _wash(rect: Rect2, start: Color, end: Color, vertical: bool = false) -> void:
	var a: Vector2 = rect.position
	var b: Vector2 = rect.end
	draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
		PackedColorArray([start, start if vertical else end, end, end if vertical else start]))


func _draw() -> void:
	if art < 0:
		return
	var sheet: Texture2D = SHEETS[art >> 2]
	var cell: Vector2 = sheet.get_size() * 0.5
	var origin: Vector2 = cell * Vector2(art % 2, (art >> 1) % 2)
	draw_texture_rect_region(sheet, FRAME, Rect2(origin, cell).grow(-2.0))
	if art == 0:
		for i: int in 74:
			var pos: Vector2 = Vector2(fposmod(i * 79.7 - clock * 32.0, 640.0), fmod(i * 117.7 + clock * 460.0, 570.0))
			draw_line(pos, pos + Vector2(-2, 19), Color(0.7, 0.85, 1, 0.21), 1.0, true)
	elif art in [1, 2, 3]:
		for i: int in 52:
			var pos: Vector2 = Vector2(420.0 + fmod(i * 221.5, 850.0) + 10.0 * sin(i + clock), 590.0 - fmod(i * 73.9 + clock * 17.0, 500.0))
			var shine: float = 0.35 + 0.3 * sin(i + clock * 2.2)
			draw_circle(pos, 4.5, Color(GOLD, shine * 0.18))
			draw_circle(pos, 1.5, Color(GOLD, shine))
	_wash(Rect2(0,0,500,720), Color("070f12fc"), Color("081316cd"))
	_wash(Rect2(500,0,335,720), Color("081316cd"), Color("08131600"))
	_wash(Rect2(0,0,1280,142), Color("040a0de5"), Color("040a0d00"), true)
	_wash(Rect2(0,517,1280,203), Color("040a0d00"), Color("040a0ddb"), true)
	draw_line(Vector2(54,86),Vector2(1226,86), Color(GOLD,0.30))
	draw_line(Vector2(54,650),Vector2(1226,650), Color(GOLD,0.30))
	if run.current().get("exam",false):
		_target()
	if _blade_age < 0.28:
		var t: float = _blade_age / 0.28
		var center: Vector2 = Vector2(630.0 + t * 444.0, _blade_y)
		draw_arc(center, 62.0, -1.0, 1.0, 26, Color(JADE, 0.38), 19.0, true)
		draw_arc(center, 62.0, -1.0, 1.0, 26, Color("edffff"), 5.0, true)
	if _fade > 0.0:
		draw_rect(FRAME, Color(0.02, 0.055, 0.06, _fade * 1.8))


func _target() -> void:
	var y: float = run.book.exam.neck * 720.0
	var band: float = run.book.exam.radius * 720.0
	var aim: float = run.aim_y(clock) * 720.0
	draw_rect(Rect2(AIM_X - 88, y - band, 176, 2 * band), Color("08303466"))
	for sign_y: float in [-1.0, 1.0]:
		var pos: Vector2 = Vector2(AIM_X, y + sign_y * band)
		draw_line(pos - Vector2(88,0), pos + Vector2(88,0), GOLD, 2.0)
	var center: Vector2 = Vector2(AIM_X, aim)
	draw_line(center - Vector2(121,0), center + Vector2(121,0), Color("062527bd"), 8.0)
	draw_line(center - Vector2(121,0), center + Vector2(121,0), JADE, 3.0)
	draw_circle(center, 6.0, Color.WHITE)
	if run.wounds > 0:
		var ratio: float = clampf(1.0 - (clock - run.last_hit) / run.book.exam.heal, 0.0, 1.0)
		draw_rect(Rect2(816,265,168 * ratio,6), GOLD)
