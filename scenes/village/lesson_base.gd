extends RefCounted
## 学堂外景的绘制和移动边界。各课自行处理交互与结算。
var phase: int = 0

func move(s: Variant, shift: Vector2) -> void:
	s.foot = (s.foot+shift).clamp(Vector2(124,236),Vector2(1150,591))

func floor_tiles(s: Variant, tone: Color) -> void:
	var setting := "院"
	match s.chapter:
		25,26,31,32,37,38,49,53,55,58: setting = "堂"
		29,40,41,42,43,44,45,56: setting = "店"
		24,28,30,39,48,52,54: setting = "武"
		33,34,35,46,47,50,57,59: setting = "竹径"
		197,198: setting = "劫"
		199: setting = "冻土"
	surface(s,tone,setting)

const PAVING = preload("res://assets/art/village/hd/terrain.png")

func layer(s: Variant, index: int, dest: Rect2, tint: Color) -> void:
	var unit := PAVING.get_size()*0.5
	var origin := Vector2(index%2,index>>1)*unit
	s.draw_texture_rect_region(PAVING,dest,Rect2(origin+Vector2.ONE*3,unit-Vector2.ONE*6),tint)


func surface(s: Variant, tone: Color, kind: String) -> void:
	var paved := kind in ["院","街","堂","店","炉","武","竹径","劫","冻土"]
	var cold := kind in ["雪","冰"]
	var stone := kind in ["洞","血","河","雷"] or cold
	var base := 1 if paved else (3 if stone else 0)
	var wash := Color.WHITE.lerp(tone,0.56)
	if cold:
		wash = Color("bdd5ef")
	if kind=="河":
		wash = Color("599baf")
	if paved:
		if kind in ["竹径","街"]:
			layer(s,0,Rect2(0,0,1280,720),wash)
			s.paving(Rect2(0,281,1280,265),wash)
			for x in [148,1049]:
				s.prop(0,Vector2(x,264),330,false,wash)
				s.prop(6,Vector2(x+60,277),71)
		elif kind in ["店","炉"]:
			layer(s,2,Rect2(0,0,1280,720),tone.lightened(0.27))
			s.paving(Rect2(197,152,887,568),wash)
			for x in [149,1131]:
				s.prop(11 if kind=="店" else 7,Vector2(x,390),133)
		elif kind in ["劫","冻土"]:
			layer(s,3,Rect2(0,0,1280,720),wash)
			s.draw_rect(Rect2(0,0,1280,720),Color("bcecff6e") if kind=="冻土" else Color("680f183a"))
		else:
			s.paving(Rect2(0,0,1280,720),wash.lightened(0.16))
			if kind=="武":
				for radius in [197,202]:
					s.draw_arc(Vector2(640,410),radius,0,TAU,120,Color("f1ce8e83"),2,true)
				for x in [192,1088]:
					s.prop(10,Vector2(x,251),132)
			elif kind=="堂":
				s.draw_rect(Rect2(518,161,244,559),Color("79131593"))
				for x in [526,754]:
					s.draw_line(Vector2(x,160),Vector2(x,720),Color("efbf718d"),3)
	else:
		layer(s,base,Rect2(0,0,1280,720),wash)
	if not paved and kind!="河":
		# Fit a continuous trail to the chapter's actual interaction points.
		var line := Curve2D.new()
		for x in range(0,1281,160):
			var weight := 0.42
			var total := 390.0*weight
			for beat_data: Array in s.page.beats:
				var pt: Vector2 = beat_data[1]
				var w := exp(-pow((pt.x-x)/195.0,2.0))
				weight += w
				total += w*pt.y
			line.add_point(Vector2(x,clampf(total/weight,248,524)))
		for i in range(80):
			var p := line.samplef(i/10.0)
			var q := line.samplef((i+1)/10.0)
			var radius := 83+8*sin(i*0.24)+4*sin(i*1.54)
			for j in range(3):
				var thick := radius+18*(2-j)
				var poly := PackedVector2Array([p-Vector2(0,thick),q-Vector2(0,thick),q+Vector2(0,thick),p+Vector2(0,thick)])
				var uv := PackedVector2Array()
				for v in poly:
					uv.append(Vector2(0.002+v.x*0.000386,0.502+v.y*0.00068))
				var color := Color("ceebfc") if cold else wash
				color.a = [0.11,0.18,0.44][j]
				s.draw_colored_polygon(poly,color,uv,PAVING)
	if cold:
		s.draw_rect(Rect2(0,0,1280,720),Color("cce9ff69"))
	if kind=="血":
		s.draw_rect(Rect2(0,0,1280,720),Color("6f102853"))
	var shade := Color("111e25") if cold else Color("10171a")
	for i in range(24):
		shade.a = 0.038
		s.draw_rect(Rect2(0,0,1280,235-i*9),shade)
	if paved:
		for x in range(0,1280,80):
			s.draw_rect(Rect2(x,171,79,16),Color("242629ac"))
			s.draw_line(Vector2(x,171),Vector2(x+78,171),Color("f2d49977"),2)
		if kind in ["店","炉","堂"]:
			for x in range(0,1280,80):
				s.draw_rect(Rect2(x,0,79,166),Color("381e16c4"))
				for y in range(20,136,18):
					s.draw_line(Vector2(x+7,y),Vector2(x+72,y),Color("ebb87444"),2)
				s.draw_line(Vector2(x,0),Vector2(x,171),Color("221815"),7)
			for x in [61,1219]:
				s.prop(8,Vector2(x,210),177)
				s.prop(9 if kind!="堂" else 5,Vector2(x,268),86)
		else:
			for x in [48,1232]:
				s.prop(0,Vector2(x,189),303)
				s.prop(5,Vector2(x,212),81)
				s.prop(8,Vector2(x,266),152)
	else:
		for x in range(12,1380,131):
			var y := 142+27*sin(x*0.017+s.chapter)
			var id := 3 if stone else (1 if kind=="林" and x%4==0 else 0)
			s.prop(id,Vector2(x,y),y+80+68*sin(x),false,wash)
			if not stone:
				s.prop(5 if x%3==0 else 4,Vector2(x,y+22),57+19*cos(x))
	for edge in [-1,1]:
		for i in range(4):
			var point := Vector2(640+edge*(477+43*i),687+24*sin(i+s.chapter))
			s.prop(3 if stone else (6 if i==2 else 4),point,86+22*i,false,wash.darkened(0.22))


func hero(s: Variant) -> void:
	s.actor(s.foot,s.face,s.walk)

func ring(s: Variant, p: Vector2) -> void:
	s.draw_arc(p,29+3*sin(s.clock*5),0,TAU,48,Color("ffe2a2"),3)


func house(s: Variant, x: float, y: float) -> void:
	s.prop(2 if s.chapter in [34,40,41,42,43,44,45,46,47,48,49,50,51] else 1,Vector2(x,y),305,true)


func tree(s: Variant, x: float, y: float) -> void:
	s.prop(1 if x>640 else 0,Vector2(x,y),303)


func person(s: Variant, p: Vector2, label: String) -> void:
	s.actor(p,p.direction_to(s.foot),0,Color("e1b69b"),129)
	s.caption(p+Vector2.UP*144,label,18)
