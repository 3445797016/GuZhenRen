extends Control
## 共用投影、人物图集和输入。地形、胜负与演出由各章独立处理。
signal finished
signal leave
const PaintedStage = preload("res://scenes/village/volume_stage.gd")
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
		7: page = preload("res://scenes/village/volume/chapter_7.gd").new()
		8: page = preload("res://scenes/village/volume/chapter_8.gd").new()
		9: page = preload("res://scenes/village/volume/chapter_9.gd").new()
		10: page = preload("res://scenes/village/volume/chapter_10.gd").new()
		11: page = preload("res://scenes/village/volume/chapter_11.gd").new()
		12: page = preload("res://scenes/village/volume/chapter_12.gd").new()
		13: page = preload("res://scenes/village/volume/chapter_13.gd").new()
		14: page = preload("res://scenes/village/volume/chapter_14.gd").new()
		15: page = preload("res://scenes/village/volume/chapter_15.gd").new()
		16: page = preload("res://scenes/village/volume/chapter_16.gd").new()
		17: page = preload("res://scenes/village/volume/chapter_17.gd").new()
		18: page = preload("res://scenes/village/volume/chapter_18.gd").new()
		19: page = preload("res://scenes/village/volume/chapter_19.gd").new()
		20: page = preload("res://scenes/village/volume/chapter_20.gd").new()
		21: page = preload("res://scenes/village/volume/chapter_21.gd").new()
		22: page = preload("res://scenes/village/volume/chapter_22.gd").new()
		23: page = preload("res://scenes/village/volume/chapter_23.gd").new()
		60: page = preload("res://scenes/village/volume/chapter_60.gd").new()
		61: page = preload("res://scenes/village/volume/chapter_61.gd").new()
		62: page = preload("res://scenes/village/volume/chapter_62.gd").new()
		63: page = preload("res://scenes/village/volume/chapter_63.gd").new()
		64: page = preload("res://scenes/village/volume/chapter_64.gd").new()
		65: page = preload("res://scenes/village/volume/chapter_65.gd").new()
		66: page = preload("res://scenes/village/volume/chapter_66.gd").new()
		67: page = preload("res://scenes/village/volume/chapter_67.gd").new()
		68: page = preload("res://scenes/village/volume/chapter_68.gd").new()
		69: page = preload("res://scenes/village/volume/chapter_69.gd").new()
		70: page = preload("res://scenes/village/volume/chapter_70.gd").new()
		71: page = preload("res://scenes/village/volume/chapter_71.gd").new()
		72: page = preload("res://scenes/village/volume/chapter_72.gd").new()
		73: page = preload("res://scenes/village/volume/chapter_73.gd").new()
		74: page = preload("res://scenes/village/volume/chapter_74.gd").new()
		75: page = preload("res://scenes/village/volume/chapter_75.gd").new()
		76: page = preload("res://scenes/village/volume/chapter_76.gd").new()
		77: page = preload("res://scenes/village/volume/chapter_77.gd").new()
		78: page = preload("res://scenes/village/volume/chapter_78.gd").new()
		79: page = preload("res://scenes/village/volume/chapter_79.gd").new()
		80: page = preload("res://scenes/village/volume/chapter_80.gd").new()
		81: page = preload("res://scenes/village/volume/chapter_81.gd").new()
		82: page = preload("res://scenes/village/volume/chapter_82.gd").new()
		83: page = preload("res://scenes/village/volume/chapter_83.gd").new()
		84: page = preload("res://scenes/village/volume/chapter_84.gd").new()
		85: page = preload("res://scenes/village/volume/chapter_85.gd").new()
		86: page = preload("res://scenes/village/volume/chapter_86.gd").new()
		87: page = preload("res://scenes/village/volume/chapter_87.gd").new()
		88: page = preload("res://scenes/village/volume/chapter_88.gd").new()
		89: page = preload("res://scenes/village/volume/chapter_89.gd").new()
		90: page = preload("res://scenes/village/volume/chapter_90.gd").new()
		91: page = preload("res://scenes/village/volume/chapter_91.gd").new()
		92: page = preload("res://scenes/village/volume/chapter_92.gd").new()
		93: page = preload("res://scenes/village/volume/chapter_93.gd").new()
		94: page = preload("res://scenes/village/volume/chapter_94.gd").new()
		95: page = preload("res://scenes/village/volume/chapter_95.gd").new()
		96: page = preload("res://scenes/village/volume/chapter_96.gd").new()
		97: page = preload("res://scenes/village/volume/chapter_97.gd").new()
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
		98: page = preload("res://scenes/village/volume/chapter_98.gd").new()
		99: page = preload("res://scenes/village/volume/chapter_99.gd").new()
		100: page = preload("res://scenes/village/volume/chapter_100.gd").new()
		101: page = preload("res://scenes/village/volume/chapter_101.gd").new()
		102: page = preload("res://scenes/village/volume/chapter_102.gd").new()
		103: page = preload("res://scenes/village/volume/chapter_103.gd").new()
		104: page = preload("res://scenes/village/volume/chapter_104.gd").new()
		105: page = preload("res://scenes/village/volume/chapter_105.gd").new()
		106: page = preload("res://scenes/village/volume/chapter_106.gd").new()
		107: page = preload("res://scenes/village/volume/chapter_107.gd").new()
		108: page = preload("res://scenes/village/volume/chapter_108.gd").new()
		109: page = preload("res://scenes/village/volume/chapter_109.gd").new()
		110: page = preload("res://scenes/village/volume/chapter_110.gd").new()
		111: page = preload("res://scenes/village/volume/chapter_111.gd").new()
		112: page = preload("res://scenes/village/volume/chapter_112.gd").new()
		113: page = preload("res://scenes/village/volume/chapter_113.gd").new()
		114: page = preload("res://scenes/village/volume/chapter_114.gd").new()
		115: page = preload("res://scenes/village/volume/chapter_115.gd").new()
		116: page = preload("res://scenes/village/volume/chapter_116.gd").new()
		117: page = preload("res://scenes/village/volume/chapter_117.gd").new()
		118: page = preload("res://scenes/village/volume/chapter_118.gd").new()
		119: page = preload("res://scenes/village/volume/chapter_119.gd").new()
		120: page = preload("res://scenes/village/volume/chapter_120.gd").new()
		121: page = preload("res://scenes/village/volume/chapter_121.gd").new()
		122: page = preload("res://scenes/village/volume/chapter_122.gd").new()
		123: page = preload("res://scenes/village/volume/chapter_123.gd").new()
		124: page = preload("res://scenes/village/volume/chapter_124.gd").new()
		125: page = preload("res://scenes/village/volume/chapter_125.gd").new()
		126: page = preload("res://scenes/village/volume/chapter_126.gd").new()
		127: page = preload("res://scenes/village/volume/chapter_127.gd").new()
		128: page = preload("res://scenes/village/volume/chapter_128.gd").new()
		129: page = preload("res://scenes/village/volume/chapter_129.gd").new()
		130: page = preload("res://scenes/village/volume/chapter_130.gd").new()
		131: page = preload("res://scenes/village/volume/chapter_131.gd").new()
		132: page = preload("res://scenes/village/volume/chapter_132.gd").new()
		133: page = preload("res://scenes/village/volume/chapter_133.gd").new()
		134: page = preload("res://scenes/village/volume/chapter_134.gd").new()
		135: page = preload("res://scenes/village/volume/chapter_135.gd").new()
		136: page = preload("res://scenes/village/volume/chapter_136.gd").new()
		137: page = preload("res://scenes/village/volume/chapter_137.gd").new()
		138: page = preload("res://scenes/village/volume/chapter_138.gd").new()
		139: page = preload("res://scenes/village/volume/chapter_139.gd").new()
		140: page = preload("res://scenes/village/volume/chapter_140.gd").new()
		141: page = preload("res://scenes/village/volume/chapter_141.gd").new()
		142: page = preload("res://scenes/village/volume/chapter_142.gd").new()
		143: page = preload("res://scenes/village/volume/chapter_143.gd").new()
		144: page = preload("res://scenes/village/volume/chapter_144.gd").new()
		145: page = preload("res://scenes/village/volume/chapter_145.gd").new()
		146: page = preload("res://scenes/village/volume/chapter_146.gd").new()
		147: page = preload("res://scenes/village/volume/chapter_147.gd").new()
		148: page = preload("res://scenes/village/volume/chapter_148.gd").new()
		149: page = preload("res://scenes/village/volume/chapter_149.gd").new()
		150: page = preload("res://scenes/village/volume/chapter_150.gd").new()
		151: page = preload("res://scenes/village/volume/chapter_151.gd").new()
		152: page = preload("res://scenes/village/volume/chapter_152.gd").new()
		153: page = preload("res://scenes/village/volume/chapter_153.gd").new()
		154: page = preload("res://scenes/village/volume/chapter_154.gd").new()
		155: page = preload("res://scenes/village/volume/chapter_155.gd").new()
		156: page = preload("res://scenes/village/volume/chapter_156.gd").new()
		157: page = preload("res://scenes/village/volume/chapter_157.gd").new()
		158: page = preload("res://scenes/village/volume/chapter_158.gd").new()
		159: page = preload("res://scenes/village/volume/chapter_159.gd").new()
		160: page = preload("res://scenes/village/volume/chapter_160.gd").new()
		161: page = preload("res://scenes/village/volume/chapter_161.gd").new()
		162: page = preload("res://scenes/village/volume/chapter_162.gd").new()
		163: page = preload("res://scenes/village/volume/chapter_163.gd").new()
		164: page = preload("res://scenes/village/volume/chapter_164.gd").new()
		165: page = preload("res://scenes/village/volume/chapter_165.gd").new()
		166: page = preload("res://scenes/village/volume/chapter_166.gd").new()
		167: page = preload("res://scenes/village/volume/chapter_167.gd").new()
		168: page = preload("res://scenes/village/volume/chapter_168.gd").new()
		169: page = preload("res://scenes/village/volume/chapter_169.gd").new()
		170: page = preload("res://scenes/village/volume/chapter_170.gd").new()
		171: page = preload("res://scenes/village/volume/chapter_171.gd").new()
		172: page = preload("res://scenes/village/volume/chapter_172.gd").new()
		173: page = preload("res://scenes/village/volume/chapter_173.gd").new()
		174: page = preload("res://scenes/village/volume/chapter_174.gd").new()
		175: page = preload("res://scenes/village/volume/chapter_175.gd").new()
		176: page = preload("res://scenes/village/volume/chapter_176.gd").new()
		177: page = preload("res://scenes/village/volume/chapter_177.gd").new()
		178: page = preload("res://scenes/village/volume/chapter_178.gd").new()
		179: page = preload("res://scenes/village/volume/chapter_179.gd").new()
		180: page = preload("res://scenes/village/volume/chapter_180.gd").new()
		181: page = preload("res://scenes/village/volume/chapter_181.gd").new()
		182: page = preload("res://scenes/village/volume/chapter_182.gd").new()
		183: page = preload("res://scenes/village/volume/chapter_183.gd").new()
		184: page = preload("res://scenes/village/volume/chapter_184.gd").new()
		185: page = preload("res://scenes/village/volume/chapter_185.gd").new()
		186: page = preload("res://scenes/village/volume/chapter_186.gd").new()
		187: page = preload("res://scenes/village/volume/chapter_187.gd").new()
		188: page = preload("res://scenes/village/volume/chapter_188.gd").new()
		189: page = preload("res://scenes/village/volume/chapter_189.gd").new()
		190: page = preload("res://scenes/village/volume/chapter_190.gd").new()
		191: page = preload("res://scenes/village/volume/chapter_191.gd").new()
		192: page = preload("res://scenes/village/volume/chapter_192.gd").new()
		193: page = preload("res://scenes/village/volume/chapter_193.gd").new()
		194: page = preload("res://scenes/village/volume/chapter_194.gd").new()
		195: page = preload("res://scenes/village/volume/chapter_195.gd").new()
		196: page = preload("res://scenes/village/volume/chapter_196.gd").new()
		197: page = preload("res://scenes/village/volume/chapter_197.gd").new()
		198: page = preload("res://scenes/village/volume/chapter_198.gd").new()
		199: page = preload("res://scenes/village/volume/chapter_199.gd").new()
	if index>=7:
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


const SCENERY = preload("res://assets/art/village/hd/terrain.png")

func paving(area: Rect2, tint: Color, cell: int = 1) -> void:
	var unit := SCENERY.get_size()*0.5
	var region := Rect2(Vector2(cell%2,cell>>1)*unit+Vector2(3,3),unit-Vector2(6,6))
	for row in range(2):
		for col in range(3):
			var tile_size := area.size/Vector2(3,2)
			draw_texture_rect_region(SCENERY,Rect2(area.position+Vector2(col,row)*tile_size,tile_size+Vector2.ONE),region,tint)


func prop(id: int, p: Vector2, height: float, town: bool = false, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = art._piece(id,town)
	var w: float = height*tex.get_width()/tex.get_height()
	draw_set_transform(margin_ui+p*scale_ui,0,Vector2(1,0.24)*scale_ui)
	draw_circle(Vector2.ZERO,w*0.39,Color(0.02,0.06,0.06,0.32*tint.a))
	reset_view()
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
	var pose := p
	var lean := 0.0
	if stride>0:
		pose.y -= 4*absf(sin(stride*PI/30))
		lean = facing.x*0.045
	if p==foot and page is PaintedStage:
		if page.impact>0 and page.last_action in ["射","斩","护"]:
			var thrust := sin(PI*float(page.impact)/0.38)
			var sign_x: float = page.side
			lean = sign_x*thrust*0.18
			pose += Vector2(sign_x*thrust*12,thrust*6)
			row = 1
			facing = Vector2(sign_x,0)
			img = VillageArt.WALK
			pivot = VillageArt.WALK_FEET[row]
	draw_set_transform(margin_ui+pose*scale_ui,lean,Vector2(-k if row==1 and facing.x<0 else k,k)*scale_ui)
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
