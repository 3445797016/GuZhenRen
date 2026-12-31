extends Control
## 共用投影、人物图集和输入。地形、胜负与演出由各章独立处理。
signal finished
signal leave
const Siege = preload("res://scenes/village/siege.gd")
const Chamber = preload("res://scenes/village/rain_room.gd")
const Brothers = preload("res://scenes/village/brothers.gd")
const Assembly = preload("res://scenes/village/assembly.gd")
const Crossing = preload("res://scenes/village/hope_crossing.gd")
const Aptitude = preload("res://scenes/village/aptitude.gd")
const GOLD: Color = Color("f4d695")
const INK: Color = Color("0c1a1af2")
var chapter: int
var words: Dictionary
var rules: Dictionary
var page: Variant
var foot: Vector2
var face: Vector2 = Vector2.DOWN
var walk: float = 0
var clock: float = 0
var aim: Vector2 = Vector2.INF
var art: VillageArt
var font: SystemFont = SystemFont.new()
var closed: bool = false
var scale_ui: float = 1
var margin_ui: Vector2


func setup(index: int, village: VillageWalk, painter: VillageArt) -> void:
	chapter = index
	words = village.world.opening
	rules = village.rules.opening
	art = painter
	font.font_names = PackedStringArray(["KaiTi","STKaiti","SimSun","Noto Serif CJK SC"])
	match chapter:
		1: page = Siege.new()
		2: page = Chamber.new()
		3: page = Brothers.new()
		4: page = Assembly.new()
		5: page = Crossing.new()
		6: page = Aptitude.new()
		24: page = preload("res://scenes/village/boxing.gd").new()
		25: page = preload("res://scenes/village/stipend.gd").new()
		26: page = preload("res://scenes/village/elder_watch.gd").new()
		27: page = preload("res://scenes/village/school_gate.gd").new()
		28: page = preload("res://scenes/village/clan_rush.gd").new()
		29: page = preload("res://scenes/village/wine_mist.gd").new()
		30: page = preload("res://scenes/village/second_levy.gd").new()
		31: page = preload("res://scenes/village/portrait.gd").new()
		32: page = preload("res://scenes/village/wrong_twin.gd").new()
		33: page = preload("res://scenes/village/night_watch.gd").new()
		34: page = preload("res://scenes/village/cold_dawn.gd").new()
		35: page = preload("res://scenes/village/moon_chase.gd").new()
		36: page = preload("res://scenes/village/dawn_box.gd").new()
		37: page = preload("res://scenes/village/mo_council.gd").new()
		38: page = preload("res://scenes/village/rule_light.gd").new()
		39: page = preload("res://scenes/village/toad_train.gd").new()
		40: page = preload("res://scenes/village/purple_stall.gd").new()
		41: page = preload("res://scenes/village/grind_shell.gd").new()
		42: page = preload("res://scenes/village/toad_bid.gd").new()
		43: page = preload("res://scenes/village/last_fossil.gd").new()
		44: page = preload("res://scenes/village/monkey_cup.gd").new()
		45: page = preload("res://scenes/village/shadow_bargain.gd").new()
		46: page = preload("res://scenes/village/wall_ambush.gd").new()
		47: page = preload("res://scenes/village/storm_departure.gd").new()
		48: page = preload("res://scenes/village/ring_exit.gd").new()
		49: page = preload("res://scenes/village/class_balance.gd").new()
		50: page = preload("res://scenes/village/water_wall.gd").new()
		51: page = preload("res://scenes/village/guard_threshold.gd").new()
		52: page = preload("res://scenes/village/prove_rank.gd").new()
		53: page = preload("res://scenes/village/refuse_badge.gd").new()
		54: page = preload("res://scenes/village/levy_monitor.gd").new()
		55: page = preload("res://scenes/village/jia_charge.gd").new()
		56: page = preload("res://scenes/village/stone_witness.gd").new()
		57: page = preload("res://scenes/village/bamboo_oath.gd").new()
		58: page = preload("res://scenes/village/private_counsel.gd").new()
		59: page = preload("res://scenes/village/moon_return.gd").new()
	if index>=24:
		words = words.duplicate(true)
		words.exit = "退出重试 Esc"
		words.titles = []
		for row: Dictionary in village.world.volume.rows:
			words.titles.append("第%d章 · %s" % [row.n,row.title])
	page.enter(self)


func objective() -> Vector2:
	return page.goal(self)


func act() -> void:
	if not closed:
		page.use(self)


func complete() -> void:
	if closed:
		return
	closed = true
	finished.emit()


func _input(event: InputEvent) -> void:
	if closed:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]:
			act()
		elif event.keycode==KEY_ESCAPE:
			leave.emit()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		_point((event.position-margin_ui)/scale_ui)
	elif event is InputEventScreenTouch and event.pressed:
		_point((event.position-margin_ui)/scale_ui)
	get_viewport().set_input_as_handled()


func _point(p: Vector2) -> void:
	if p.y<68 and p.x>1100:
		leave.emit()
	elif p.y>630 or p.distance_to(foot)<28:
		act()
	else:
		aim = p


func _process(dt: float) -> void:
	var axis: Vector2 = Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if not axis.is_zero_approx():
		aim = Vector2.INF
	elif aim.is_finite():
		if foot.distance_to(aim)<10:
			aim = Vector2.INF
			act()
		else:
			axis = foot.direction_to(aim)
	tick(axis,minf(dt,0.05))


func tick(axis: Vector2, dt: float) -> void:
	if closed:
		return
	clock += dt
	var before: Vector2 = foot
	var shift: Vector2 = axis.limit_length()*float(rules.speed)*dt
	shift.y *= 0.75
	page.step(self,shift,dt)
	if foot.distance_to(before)>0.01:
		face = before.direction_to(foot)
		walk += foot.distance_to(before)
	else:
		walk = 0
	queue_redraw()


func caption(p: Vector2, value: String, px: int = 22, tint: Color = GOLD) -> void:
	var left: Vector2 = p-Vector2(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5,0)
	draw_string_outline(font,left,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,INK)
	draw_string(font,left,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)


func prop(id: int, p: Vector2, height: float, town: bool = false, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = art._piece(id,town)
	var w: float = height*tex.get_width()/tex.get_height()
	draw_texture_rect(tex,Rect2(p-Vector2(w*0.5,height),Vector2(w,height)),false,tint)


func actor(p: Vector2, facing: Vector2, stride: float, tint: Color = Color.WHITE, h: float = 125) -> void:
	var row: int = (2 if facing.y<0 else 0) if absf(facing.y)>absf(facing.x) else 1
	var moving: bool = int(stride/15)%2==1
	var img: Texture2D = VillageArt.WALK if moving else VillageArt.HERO
	var pivot: Vector2 = VillageArt.WALK_FEET[row] if moving else VillageArt.STILL_FEET[row]
	var tile: Vector2 = img.get_size()*0.5
	var k: float = h/600.0*clampf(0.86+p.y/3300.0,0.9,1.06)
	draw_set_transform(margin_ui+p*scale_ui,0,Vector2(1,0.28)*scale_ui)
	draw_circle(Vector2.ZERO,h*0.23,Color("05121680"))
	draw_set_transform(margin_ui+p*scale_ui,0,Vector2(-k if row==1 and facing.x<0 else k,k)*scale_ui)
	draw_texture_rect_region(img,Rect2(-pivot,tile),Rect2(Vector2(row%2,row>>1)*tile,tile),tint)
	reset_view()


func reset_view() -> void:
	draw_set_transform(margin_ui,0,Vector2.ONE*scale_ui)


func _draw() -> void:
	if page==null:
		return
	scale_ui = maxf(0.001,minf(size.x/1280.0,size.y/720.0))
	margin_ui = (size-Vector2(1280,720)*scale_ui)*0.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("060f10"))
	reset_view()
	page.paint(self)
	reset_view()
	draw_rect(Rect2(30,22,344,52),INK)
	draw_rect(Rect2(30,22,344,52),GOLD,false,1)
	caption(Vector2(202,57),words.titles[chapter-1],26)
	caption(Vector2(1180,49),words.exit,18)
	draw_rect(Rect2(189,631,902,70),INK)
	draw_rect(Rect2(189,631,902,70),GOLD,false,1)
	caption(Vector2(640,661),page.hint(self),22)
	caption(Vector2(640,687),words.keys,16,Color("a4dacb"))
