extends "res://scenes/village/brow_duel.gd"
## 神捕后手
const START := Vector2(303,552)
const SAFE := Vector2(478,516)
const GRIP := Vector2(772,418)
const DROP := Vector2(508,287)

func enter(s: Variant) -> void:
	s.foot = START

func goal(s: Variant) -> Vector2:
	return [START,SAFE,GRIP,s.foot][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "箭雨转向山寨 · 按 E 抓人挡箭"
		1: return "铁喙飞鹤扑下 · 冲出红圈，向东翻滚避爪"
		2:
			if elapsed<1.4: return "血蝠回救族人 · 铁血冷遗下的镇魔铁索锁翅坠地"
			if elapsed<2.7: return "符底抽薪贴上眉心 · 低阶蛊师搭眉，空窍相继崩溃"
			return "天鹤不会放过活口 · 到一代身旁按 E 抓住白眉"
		_:
			if elapsed<1.7: return "白眉缠腕，雪银真元急降 · 白凝冰也来助战"
			if elapsed<3.4: return "符底抽薪亮起 · 第一团黄光落地"
			return "血颅蛊现形 · 按 E 继续观察黄符"

func use(s: Variant) -> void:
	if phase==0 or (phase==2 and elapsed>=2.7 and s.foot.distance_to(GRIP)<48):
		advance()
		s.aim = Vector2.INF
	elif phase==3 and elapsed>=3.4:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==1 and elapsed>=0.48:
		move(s,shift)
		if elapsed>=1.46:
			if s.foot.distance_to(START)<95:
				s.foot = START
				elapsed = 0.48
			else:
				advance()
	elif phase==2:
		move(s,shift)

func paint(s: Variant) -> void:
	yard(s)
	var t := elapsed if phase==2 else (4.0 if phase==3 else 0.0)
	var fall := smoothstep(0.86,1.23,t)
	var a := Vector2(510,279).lerp(ANCESTOR,fall)
	var b := Vector2(1097,294).lerp(CRANE,fall)
	duel(s,a,b,1,94-78*fall,74)
	swarm(s,a-Vector2(0,65),Vector2(431,408))
	if phase<2:
		_raid(s,b)
	else:
		_chains(s,a,t)
		_helpers(s,a,b,t)
		if phase==2:
			ring(s,GRIP)
	if phase==1 and s.foot.distance_to(START)>0 and s.foot.distance_to(START)<128:
		_roll(s)
	else:
		hero(s)
	if phase==3:
		_bind(s,a,b,s.foot,0.78)
		var lift := smoothstep(1.7,3.25,elapsed)
		if lift>0:
			var orb := (a-Vector2(0,110)).lerp(DROP,lift)-Vector2(0,96*sin(PI*lift))
			s.draw_circle(orb,32,Color(1,0.8,0.17,0.84-0.68*lift))
			if lift>0.8:
				skull(s,orb,0.16)
				s.caption(orb-Vector2(0,39),"血颅蛊",19)

func _raid(s: Variant, b: Vector2) -> void:
	var u := smoothstep(0,0.44,elapsed) if phase==1 else 0.0
	var victim := START+Vector2(58+93*u,-102*u)
	s.actor(victim,Vector2.RIGHT,23,Color("bc9986"),101)
	var hit := victim-Vector2(0,87)
	for i in range(11):
		var end := Vector2(152+i*88,475+52*sin(i))
		var f := fmod(s.clock*1.2+i*0.28,1)
		var p := b.lerp(end,f)
		s.draw_line(p,p+p.direction_to(b)*38,Color.WHITE,3,true)
	var arrow := (b-Vector2(0,63)).lerp(hit,u)
	s.draw_line(arrow,arrow+arrow.direction_to(b)*65,s.GOLD,5,true)
	if phase==0:
		return
	var dive := smoothstep(0.5,1.46,elapsed)
	var claw := Vector2(700,161).lerp(START,dive)
	s.draw_arc(START,95,0,TAU,52,BLOOD,4,true)
	for side in [-1,1]:
		var wing := claw+Vector2(side*66,-44+32*sin(s.clock*16))
		s.draw_line(claw,wing,Color.WHITE,11,true)
		s.draw_line(wing,wing+Vector2(side*28,-23),Color.WHITE,5,true)
		s.draw_line(claw,claw+Vector2(side*12,14),s.GOLD,4,true)
	ring(s,SAFE)

func _chains(s: Variant, a: Vector2, t: float) -> void:
	var lock := smoothstep(0.26,0.94,t)
	for i in range(int(58*lock)):
		var p := a+Vector2(cos(i*0.47)*(71-32*lock),-104+i*1.55)
		s.draw_arc(p,8,0,TAU,12,Color("151527"),5,true)
		s.draw_arc(p,8,PI,TAU,9,Color("88879b"),1,true)
	if lock==1:
		s.draw_rect(Rect2(a.x-8,a.y-124,16,41),s.GOLD)
		s.draw_polyline(PackedVector2Array([a+Vector2(-5,-115),a+Vector2(5,-110),a+Vector2(-4,-99),a+Vector2(4,-92)]),BLOOD,2)
	if t>1.22 and t<1.65:
		s.draw_arc(a,26+(t-1.22)*170,0,TAU,48,Color("ecdfb377"),4)

func _bind(s: Variant, a: Vector2, b: Vector2, p: Vector2, u: float) -> void:
	var wrist := p-Vector2(20,67)
	s.draw_line(thread(a,b,u,1),wrist,Color.WHITE,3,true)
	for i in range(3):
		s.draw_arc(wrist+Vector2(8*i,8*i),10+i*3,0,TAU,26,Color.WHITE,2,true)

func _helpers(s: Variant, a: Vector2, b: Vector2, t: float) -> void:
	for i in range(3):
		var age := t-1.13-i*0.32
		if age<0 or age>1.1:
			continue
		var p := Vector2(884+i*63,554-121*smoothstep(0,0.5,age)+94*smoothstep(0.72,1.1,age))
		s.actor(p,Vector2.UP,age*95,Color(1,0.8,0.7,1-smoothstep(0.72,1.1,age)),104)
		if age>0.5:
			_bind(s,a,b,p,0.54-i*0.14)
	if phase!=3:
		return
	var join := smoothstep(0.25,1.36,elapsed)
	var bai := Vector2(1054,568).lerp(Vector2(949,437),join)
	s.actor(bai,Vector2.UP,join*114,ICE,129)
	s.caption(bai+Vector2(0,26),"白凝冰",18)
	if join==1:
		_bind(s,a,b,bai,0.37)
	s.draw_rect(Rect2(s.foot+Vector2(-45,12),Vector2(90,6)),Color("272637"))
	s.draw_rect(Rect2(s.foot+Vector2(-45,12),Vector2(90-75*smoothstep(0,3,elapsed),6)),ICE)

func _roll(s: Variant) -> void:
	var u := smoothstep(0,128,s.foot.distance_to(START))
	var turn := 1.0 if s.foot.x>=START.x else -1.0
	var tuck := sin(PI*u)
	var center: Vector2 = s.foot-Vector2(0,61-14*tuck)
	var tile := VillageArt.WALK.get_size()*0.5
	s.draw_circle(s.foot,24,Color("05121680"))
	s.draw_set_transform(s.margin_ui+center*s.scale_ui,turn*TAU*u,Vector2(turn,1-0.43*tuck)*0.2*s.scale_ui)
	s.draw_texture_rect_region(VillageArt.WALK,Rect2(Vector2(0,300)-VillageArt.WALK_FEET[1],tile),Rect2(Vector2(tile.x,0),tile))
	s.reset_view()
