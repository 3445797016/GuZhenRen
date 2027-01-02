extends "res://scenes/village/blood_lake.gd"
## 古月一代，五大飞僵
const BREAK := Vector2(877,492)
const AIR := Vector2(642,536)
const MASK := Vector2(331,174)
const COFFIN := Vector2(620,404)
var breath := 1.0
var retries := 0
var climb := LIP

func enter(s: Variant) -> void:
	s.foot = SIGHT

func goal(s: Variant) -> Vector2:
	return [BREAK,AIR,LIP,s.foot,OPENING][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "向洞口游去 · 靠近后按 E 抵挡冲击"
		1:
			if elapsed<1.25: return "气浪震塌洞口 · 铁手按尾，血蟒挣脱"
			if elapsed<2.6: return "油龙被撕碎，黑油附鳞 · 向左游离火线"
			return "火龙点燃油层 · 到亮圈按 E 换气，等血蟒潜入湖底"
		2:
			if retries>0 and elapsed<1: return "气息耗尽 · 从换气点重新出发"
			if elapsed<1.45: return "山丘巨傀吸聚赤土 · 洞口重现，立即向右游"
			return "血蟒绞身，双龙合击 · 气息耗尽前抵达岸边按 E 攀岩"
		3:
			if elapsed<1.4: return "铁血冷咳嗽松手，血蟒暴起 · 攀上洞口"
			return "血狂蛊弥漫，火海熄灭 · 血湖中央出现漩涡"
		_:
			if elapsed<2.5: return "朱棺破浪 · 古月一代化为血鬼飞僵，自葬湖底"
			return "五大飞僵 · 血鬼、修罗、天魔、梦魇、病瘟 · 按 E 隐入洞中"

func use(s: Variant) -> void:
	if phase==3 or elapsed<[0.8,3.7,2.8,0,3.35][phase] or s.foot.distance_to(goal(s))>48:
		return
	if phase==4:
		s.complete()
		return
	if phase==2:
		climb = s.foot
	advance()
	s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase<=2:
		move(s,shift*0.83)
		s.foot.y = maxf(446 if phase==2 and elapsed>=1.25 and s.foot.x>903 else 488,s.foot.y)
		if phase==1 and elapsed<0.28:
			move(s,Vector2(435*dt,0))
		if phase==2:
			breath = maxf(0,1-elapsed/6.5)
			if breath<=0:
				s.foot = AIR
				s.aim = Vector2.INF
				breath = 1
				retries += 1
				elapsed = 0
	elif phase==3:
		s.foot = climb.lerp(OPENING,smoothstep(0,1.16,elapsed))
		if elapsed>=2.75:
			advance()

func paint(s: Variant) -> void:
	var build := smoothstep(0,1.4,elapsed) if phase==2 else (1.0 if phase>2 else 0.0)
	var fog := smoothstep(1.1,2.48,elapsed) if phase==3 else (1.0 if phase==4 else 0.0)
	var cover := 1.0 if phase==0 else (1-smoothstep(0,0.5,elapsed) if phase==1 else build)
	lake(s,cover)
	var fire := smoothstep(2.3,3.15,elapsed) if phase==1 else (1-fog if phase>=2 else 0.0)
	var rise := smoothstep(1.35,2.21,elapsed) if phase==2 else (1.0 if phase>2 else 0.0)
	var head := Vector2(530,300)
	if phase==1:
		head.y += 229*smoothstep(3,3.7,elapsed)
	elif phase>=2:
		head = Vector2(530,529).lerp(Vector2(440,236),rise)
		if phase==3: head.x -= 58*sin(PI*minf(elapsed,1))
	_giant(s,build)
	snake(s,head,rise,fire)
	if phase==1:
		steel(s,Vector2(341,440+116*smoothstep(0.75,1.3,elapsed)),1)
		for i in range(2):
			var age := elapsed-0.75-i*1.43
			if age>0 and age<1.6:
				_dragon(s,MASK,head,clampf(age,0,1),i==1)
	elif phase>=2:
		for side in [-1,1]:
			var end := MASK+Vector2(side*116,174)
			_dragon(s,end,end.lerp(head,rise),build,side==1 and fog<1)
			if rise>0:
				steel(s,end.lerp(head+Vector2(side*43,70),rise),rise)
	for i in range(28):
		var p := Vector2(54+i*27,447+32*sin(i))
		if fire>0:
			s.draw_line(p,p-Vector2(14,fire*(54+21*sin(i+s.clock*13))),Color(FLAME,fire),10,true)
		if fog>0:
			s.draw_circle(p-Vector2(0,89+54*cos(i+s.clock)),79,Color(0.8,0.04,0.1,0.13*fog))
	if phase==4:
		_reveal(s)
	if phase<=2:
		swimmer(s)
		ring(s,goal(s))
		if phase==2:
			s.draw_rect(Rect2(469,92,342,10),Color("1c1722"))
			s.draw_rect(Rect2(470,93,340*breath,8),ICE if breath>0.33 else BLOOD)
			s.caption(Vector2(429,105),"气息",17)
	else:
		hero(s)

func _giant(s: Variant, build: float) -> void:
	if build<1:
		s.actor(MASK+Vector2(0,102),Vector2.RIGHT,0,Color(1,1,1,1-build),128)
	if build>0:
		for i in range(54):
			var start := OPENING if i%2==0 else Vector2(64+i*19,65)
			var end := MASK+Vector2((i%9-4)*24,48+floori(i/9.0)*34)
			s.draw_circle(start.lerp(end,build),23*minf(1,build*5),Color("744339").lightened((i%5)*0.04))
		for side in [-1,1]:
			s.draw_line(MASK+Vector2(side*91,72),MASK+Vector2(side*116,174),Color("985944"),52*build,true)
	s.draw_circle(MASK,15+36*build,BRONZE)
	for side in [-1,1]:
		s.draw_line(MASK+Vector2(6*side,0),MASK+Vector2(26*side,-7)*build,Color("251c17"),6,true)

func _dragon(s: Variant, source: Vector2, dest: Vector2, u: float, hot: bool) -> void:
	for i in range(24):
		var f := u*i/23.0
		var p := source.lerp(dest,f)+Vector2(31*sin(12*f+s.clock*6),-68*sin(PI*f))
		s.draw_circle(p,8+f*9,FLAME if hot else Color("17182a"))
		if i==23:
			s.draw_circle(p+Vector2(7,-4),4,s.GOLD)

func _reveal(s: Variant) -> void:
	var rise := smoothstep(0.18,1.64,elapsed)
	var lid := smoothstep(1.65,2.12,elapsed)
	for i in range(12):
		var a: float = s.clock*4+i
		s.draw_arc(COFFIN,42+6*i,a,a+2,24,BLOOD,4,true)
	var p := COFFIN-Vector2(0,rise*56)
	s.draw_rect(Rect2(p.x-55,p.y-141*rise,110,186*rise),Color("71152a"))
	if lid>0:
		s.actor(p,Vector2.RIGHT,0,Color("ed967e"),140)
		s.caption(p-Vector2(0,160),"古月一代 · 血鬼尸",18)
	if rise>0 and lid<1:
		var corner := p+Vector2(333*lid-50,-138*rise-88*sin(lid*PI))
		s.draw_rect(Rect2(corner,Vector2(100,177*rise)),Color("c43930"))
		s.draw_rect(Rect2(corner,Vector2(100,177*rise)),s.GOLD,false,3)
