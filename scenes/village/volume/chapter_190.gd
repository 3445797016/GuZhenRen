extends "res://scenes/village/mist_field.gd"
## 三战白凝冰
const BACK := Vector2(464,392)
const FLANK := Vector2(472,538)
const STRIKE := Vector2(583,302)

var beats := [["战",BACK],["避",FLANK],["退",EXIT]]

func enter(s: Variant) -> void:
	s.foot = BACK

func goal(_s: Variant) -> Vector2:
	return [BACK,BACK,FLANK,EXIT][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "方正的月霓裳溃散 · 按 E 举锯齿金蜈格开冰刃"
		1:
			if elapsed<1.3: return "金蜈绞碎冰刃 · 白相仙蛇迎击千里地狼蛛"
			return "按 E 催天蓬蛊挡冰锥，以血刃反击"
		2:
			if elapsed<1.2: return "北冥冰魄体伤口自愈 · 仙蛇负伤吐雾遁走"
			return "地听肉耳草听见冰锥破空 · 赶往蛛侧避开冰锥"
		_: return "狼蛛身中血狂蛊 · 弃蛛循声向东，按 E 脱离冰刃风暴"

func use(s: Variant) -> void:
	if phase==0 or (phase==1 and elapsed>=1.3):
		advance()
	elif phase==3 and elapsed>1.3 and s.foot.distance_to(EXIT)<52:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==2 and elapsed>=1.2:
		move(s,shift)
		if elapsed>=2.65:
			if s.foot.distance_to(FLANK)<62:
				advance()
			else:
				elapsed = 1.2
				s.foot = BACK
	elif phase==3:
		move(s,shift)

func paint(s: Variant) -> void:
	surface(s,Color("58697b"),"雪")
	var t := elapsed if phase==1 else (2.0 if phase>1 else 0.0)
	var retreat := smoothstep(0.42,1.17,t)
	var fog := smoothstep(0.76,1.58,elapsed) if phase==2 else (1.0 if phase==3 else 0.0)
	var rush := smoothstep(0,0.69,elapsed)-smoothstep(0.73,1.3,elapsed) if phase==3 else 0.0
	var bai := Vector2(693+86*retreat,362-56*sin(retreat*PI))
	var fang := Vector2(274,419)
	s.actor(fang,Vector2.RIGHT,0,ICE,110)
	s.caption(fang-Vector2(0,128),"方正",18)
	if t<0.5:
		s.draw_circle(fang-Vector2(0,57),83+t*81,Color(0.4,0.8,1,0.35-0.7*t))
	_spider(s,BACK+Vector2(178*rush,37))
	if fog<1:
		_serpent(s,bai+Vector2(530*fog,17-120*fog))
	s.actor(bai,Vector2.LEFT,retreat*87,ICE,128)
	s.caption(bai-Vector2(0,148),"白凝冰",18)
	hero(s)
	if phase<=1:
		_blades(s,bai,retreat)
	elif phase==2:
		var hit := smoothstep(0,0.52,elapsed)
		var chest := bai-Vector2(0,68)
		var armor := BACK-Vector2(0,61)
		s.draw_arc(armor,68,0,TAU,48,Color.WHITE,4,true)
		s.draw_arc(armor.lerp(chest,hit),28,-1.3,1.3,18,BLOOD,6,true)
		s.draw_line(chest.lerp(armor,hit),chest.lerp(armor,hit)+Vector2(38,0),ICE,7,true)
		if elapsed>0.52:
			s.draw_line(chest,chest+Vector2(0,36*(1-smoothstep(0.52,1.13,elapsed))),BLOOD,5,true)
		if elapsed>1.2:
			var shot := chest.lerp(BACK,smoothstep(1.28,2.65,elapsed))
			s.draw_line(shot,shot+Vector2(52,-14),ICE,9,true)
			s.draw_arc(BACK,93,0,TAU,42,BLOOD,3)
	else:
		for i in range(34):
			var angle: float = s.clock*6+i*2.4
			var p := bai+Vector2(cos(angle)*(85+i*2),sin(angle)*30-i*6)
			s.draw_line(p,p+Vector2(-sin(angle)*54,cos(angle)*14),ICE,5,true)
	if fog>0:
		mist(s,Vector2(637,332),fog)
		mist(s,s.foot-Vector2(0,64),fog)
		pulse(s,goal(s))

func _blades(s: Variant, bai: Vector2, retreat: float) -> void:
	var hand := BACK+Vector2(22,-59)
	var tip := STRIKE+Vector2(33,-52)*retreat
	for i in range(21):
		var p := hand.lerp(tip,i/20.0)
		s.draw_circle(p,9,Color("83551c"))
		var tooth := Vector2(7,11+5*sin(i-s.clock*44))
		s.draw_line(p-tooth,p+tooth,s.GOLD,3,true)
	var h := bai-Vector2(24,72)
	if retreat<1:
		s.draw_colored_polygon(PackedVector2Array([h,h+Vector2(0,20),STRIKE.lerp(h,retreat)]),ICE)
	if phase==1:
		for i in range(23):
			var dir := Vector2.from_angle(i*2.4)
			var chip := STRIKE+dir*elapsed*132+Vector2(0,elapsed*elapsed*128)
			s.draw_line(chip,chip+dir*14,Color(ICE,1-minf(elapsed,1)),4,true)

func _spider(s: Variant, p: Vector2) -> void:
	for side in [-1,1]:
		for i in range(3):
			var knee := p+Vector2(side*(84+i*21),-44+i*23+9*sin(i+s.clock*9))
			s.draw_polyline(PackedVector2Array([p,knee,knee+Vector2(side*32,77)]),Color("281e34"),9,true)
	s.draw_circle(p,55,Color("372039"))
	for i in range(5):
		s.draw_circle(p+Vector2(i*13-26,8),4,BLOOD)

func _serpent(s: Variant, p: Vector2) -> void:
	for i in range(38,-1,-1):
		var q := p+Vector2(i*7-116,44*sin(i*0.18+s.clock*2)+22)
		s.draw_circle(q,32-i*0.57,ICE)
		s.draw_circle(q-Vector2(0,5),25-i*0.53,Color("f1ffff"))
		if i==0:
			s.draw_circle(q-Vector2(9,6),5,Color("316482"))
