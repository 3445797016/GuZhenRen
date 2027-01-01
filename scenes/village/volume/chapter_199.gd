extends "res://scenes/village/lesson_base.gd"
## 冰雕复苏，同行下山。尾声切换至两日后的冰原。
var bai := Vector2(385,383)
var thaw: float = 0
var echo: float = 0
const WARNING := 1.25
const BURST := 1.65
const JADE_AT := WARNING+BURST*2
const SEALED := JADE_AT+1.4
var siege := 0.0
var warned := false
var stride := 0.0
const COFFIN := Vector2(869,365)
const BROTHER := Vector2(461,441)

func enter(s: Variant) -> void:
	s.foot = Vector2(313,390)

func goal(s: Variant) -> Vector2:
	if phase<2:
		return Vector2(313,390)
	if phase==2:
		return Vector2(532,304)
	if phase==3:
		return Vector2(754,494)
	return Vector2(1044,331)

func hint(_s: Variant) -> String:
	if phase==0 and siege<SEALED:
		if siege<WARNING:
			return "冰川震裂 · 天鹤上人正在突围"
		if not warned:
			return "冰层将破 · 留在白凝冰身旁，按 E 示警"
		if siege<WARNING+BURST:
			return "白凝冰引动第一道霜风，压回突围的天鹤上人"
		if siege<JADE_AT:
			return "冰川再裂 · 白凝冰再催霜风，封死退路"
		return "存息玉葬蛊 · 玉棺难破，冰峰再起"
	if phase==5:
		if echo<1.8:
			return "两日后 · 天鹤上人破开玉棺"
		if echo<4.0:
			return "月霓裳余光未散 · 冰下还有一人"
		return "方正获救 · 随天鹤上人前往中洲"
	return ["冰封青茅山 · 靠近白凝冰按 E 送入阴蛊","冰层消融，等待白凝冰醒来","留下阳蛊，按 E 相约前往白骨山","沿山腰绕过断冰","等同伴赶到山口，按 E 一同离山"][phase]

func use(s: Variant) -> void:
	if goal(s).distance_to(s.foot)>60:
		return
	if phase==0 and siege<SEALED:
		if siege>=WARNING:
			warned = true
			s.aim = Vector2.INF
		return
	if phase==0 or phase==2:
		phase += 1
	elif phase==4 and Vector2(1044,331).distance_to(s.foot)<60 and Vector2(1044,331).distance_to(bai)<162:
		phase = 5
		s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if phase==0 and siege<SEALED:
		if warned or siege<WARNING:
			siege = minf(SEALED if warned else WARNING,siege+dt)
		# Keep Fang Yuan beside the ice sculpture while Bai controls the glacier.
		s.foot = bai+(s.foot+shift-bai).limit_length(130)
		return
	if phase==5:
		echo += dt
		if echo>=6.0:
			s.complete()
		return
	if phase==1:
		thaw += dt
		if thaw>1.6:
			phase = 2
		return
	move(s,shift)
	if phase>=3:
		var gap: float = bai.distance_to(s.foot)
		if gap>84:
			var previous := bai
			bai = bai.move_toward(s.foot,minf(gap-84,dt*(390 if gap>205 else 276)))
			stride += previous.distance_to(bai)
		else:
			stride = 0.0
		if phase==3 and Vector2(754,494).distance_to(s.foot)<60:
			phase = 4

func paint(s: Variant) -> void:
	floor_tiles(s,Color("91aebb"))
	for i in range(6):
		s.prop(3,Vector2(90+215*i,227),290,false,Color("bdefff"))
	for i in range(50):
		var p := Vector2(i*127%1280,fmod(i*81+s.clock*39,720))
		s.draw_circle(p,2,Color("edffffad"))
	if phase==5:
		_aftermath(s)
		return
	_glacier(s)
	if phase>=3:
		s.draw_line(Vector2(754,494),Vector2(1095,311),Color("efffff77"),66)
	s.actor(bai,bai.direction_to(s.foot),stride,Color("c1f6ff"),128)
	if phase<2:
		var core := bai-Vector2(0,60)
		var t := clampf(thaw/1.6,0,1)
		for i in range(12):
			var ray := Vector2.from_angle(i*TAU/12)
			var drift := ray*maxf(t-0.65,0)*242
			var a := core+drift
			var b := a+ray*Vector2(61,92)
			var c := a+ray.rotated(TAU/12)*Vector2(61,92)
			s.draw_colored_polygon(PackedVector2Array([a,b,c]),Color(0.68,0.91,1.0,(1-t)*(0.66+0.2*sin(i))))
			s.draw_line(b,c,Color(0.9,1,1,1-t),3,true)
		if siege>=SEALED:
			var yin: Vector2 = (s.foot+Vector2(26,-71)).lerp(core,minf(1,t*3))
			s.draw_circle(yin,11,Color.BLACK)
		if phase==1:
			for i in range(6):
				var angle: float = i*TAU/6+s.clock*6
				s.draw_arc(core,28+66*(1-t),angle,angle+0.79,20,Color("211837db"),6,true)
	else:
		s.caption(bai+Vector2.UP*148,"白凝冰")
	if phase<3 and siege>=SEALED:
		s.draw_circle(s.foot+Vector2(47,-71),11,Color.WHITE)
	ring(s,goal(s))
	hero(s)


func _jade(s: Variant, opening: float) -> void:
	var center := COFFIN-Vector2(0,64)
	for side in [-1,1]:
		var p := center+Vector2(side*opening*95,-opening*53)
		var panel := PackedVector2Array([p+Vector2(0,-94),p+Vector2(side*42,-72),p+Vector2(side*35,68),p+Vector2(0,86)])
		s.draw_colored_polygon(panel,Color(0.19,0.8,0.64,0.66*(1-opening)))
		s.draw_polyline(panel,Color(0.6,1,0.9,1-opening),3,true)


func _aftermath(s: Variant) -> void:
	var release := clampf((echo-0.6)/1.0,0,1)
	var rescue := clampf((echo-1.8)/2.2,0,1)
	var flight := clampf((echo-4.0)/2.0,0,1)
	var elder := COFFIN.lerp(BROTHER+Vector2(107,-22),rescue)
	var travel := Vector2(385,-202)*flight
	s.actor(elder+travel,Vector2.LEFT,0,Color("d6e3ce"),131)
	_jade(s,release)
	if release>=1:
		s.caption(elder+travel-Vector2(0,135),"天鹤上人",18)
	if echo<1.8:
		return
	s.actor(BROTHER+travel,Vector2.RIGHT,0,Color("bce4ff"),121)
	if rescue<1:
		var p := BROTHER-Vector2(0,60)
		s.draw_circle(p,72,Color(0.51,0.83,1,0.57*(1-rescue)))
		s.draw_arc(p,64,0.2,4.9,52,Color("ceffff"),4,true)
		s.caption(p-Vector2(0,85),"月霓裳",18)
	else:
		s.caption(BROTHER+travel-Vector2(0,132),"方正",18)
		var body := BROTHER+travel+Vector2(52,7)
		s.draw_line(body+Vector2(-87,3),body+Vector2(95,-4),Color("e5ebea"),21,true)
		for k in [-1,1]:
			for i in range(6):
				var tip := body+Vector2(k*(116+i*8),36*sin(echo*6)-45+i*8)
				s.draw_line(body,tip,Color("d3e4ee"),8,true)


func _glacier(s: Variant) -> void:
	var age := maxf(0,siege-WARNING)
	var progress := fmod(age,BURST)/BURST
	var layers := clampi(int(age/BURST),0,2)
	var pressure := smoothstep(0.0,WARNING,siege)
	if warned:
		pressure = 1.0-smoothstep(0.03,0.37,progress)+smoothstep(0.53,1.0,progress)
	if siege>=JADE_AT:
		pressure = 1.0-smoothstep(JADE_AT,JADE_AT+0.45,siege)
	var center := COFFIN-Vector2(0,64)
	var elder := COFFIN+Vector2(-69,-41)*pressure
	s.actor(elder,Vector2.LEFT,0,Color("d9f5ff"),131)
	if siege>=JADE_AT:
		_jade(s,1.0-smoothstep(JADE_AT,JADE_AT+0.72,siege))
	for i in range(11):
		var x := (i-5)*37.0
		var base := center+Vector2(x,102+23*cos(i*2.1))
		var peak := base+Vector2(-42+26*sin(i),-147-58*layers-82*sin(i*3.9))
		var left := base-Vector2(46,0)
		var right := base+Vector2(39,0)
		s.draw_colored_polygon(PackedVector2Array([left,peak,base]),Color("5bb8e748"))
		s.draw_colored_polygon(PackedVector2Array([base,peak,right]),Color("d7f9ff47"))
		s.draw_line(left,peak,Color("d7faffab"),2,true)
	if pressure>0.01:
		var source := elder-Vector2(0,65)
		for i in range(8):
			var ray := Vector2.from_angle(i*TAU/8+0.3)
			var crack := PackedVector2Array([source])
			for j in range(1,7):
				crack.append(source+pressure*(ray*j*21+ray.orthogonal()*sin(i*4+j*5)*13))
			s.draw_polyline(crack,Color(1,1,1,pressure),3,true)
	if warned and siege<JADE_AT:
		for i in range(15):
			var t := clampf(progress*2.15-i*0.035,0,1)
			var gust := (bai-Vector2(0,65)).lerp(center,t)
			gust.y += (i-7)*11+36*sin(t*PI*2+i*0.28)
			s.draw_line(gust-Vector2(85,8),gust,Color(0.81,0.98,1,sin(t*PI)),4,true)
	if phase<2:
		s.caption(Vector2(858,121),"存息玉葬蛊" if siege>=JADE_AT else "天鹤上人",20)
