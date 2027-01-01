extends "res://scenes/village/blood_cave.gd"
## 时间长河唯一条，春秋蝉做舟
const ENTRY := Vector2(313,423)
const PASS := Vector2(642,402)
const REAR := Vector2(344,394)
const HIT := Vector2(252,329)
var beats := [["守",ENTRY],["退",PASS],["杀",REAR]]
var pale := 0.72
var snow := 0.0
var guard := 0.0
var swing := 0.0
var retries := 0
var launch := Vector2.ZERO

func enter(s: Variant) -> void:
	s.foot = ENTRY

func goal(s: Variant) -> Vector2:
	return [s.foot,s.foot,PASS,REAR,s.foot][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "时间长河只有一条 · 蝉未复原，三转难以逆流，按 E 取石窍蛊"
		1:
			if elapsed<1.7: return "石粉附壁，暂承春秋蝉之压 · 三转初阶跃至巅峰"
			return "石窍耗尽潜力，难入四转 · 按 E 抽出金蜈迎战"
		2:
			if retries>0 and guard<=0: return "虚甲破碎 · 按 E 重举天蓬蛊，边退边挡"
			return "向右退到狭口 · 按 E 挥金蜈护身，宝莲自动补充雪银真元"
		3: return "雄蝠藏在后排 · 向左冲入蝠群，靠近金圈按 E 斩首"
		_: return "雄蝠已死，雌蝠失序 · 按 E 趁乱突围"

func use(s: Variant) -> void:
	match phase:
		0,1:
			if elapsed>=(1.6 if phase==0 else 2.45):
				advance()
				s.aim = Vector2.INF
		2:
			if swing<=0:
				swing = 0.46
				guard = 1.15
		3:
			if elapsed>=0.5 and s.foot.distance_to(REAR)<42:
				launch = s.foot
				advance()
				s.aim = Vector2.INF
		4:
			if elapsed>=1.32: s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==2:
		swing = maxf(0,swing-dt)
		guard = maxf(0,guard-dt)
		if guard>0:
			move(s,shift)
		s.foot.x = clampf(s.foot.x,ENTRY.x,PASS.x)
		var cost := dt*(0.23 if guard>0 else 0.65)
		snow += dt*0.10
		snow = clampf(snow-maxf(0,cost-pale),0,1)
		pale = maxf(0,pale-cost)
		if pale+snow<=0:
			retries += 1
			s.foot = ENTRY
			s.aim = Vector2.INF
			pale = 0.72
			guard = 0
			swing = 0
			elapsed = 0
		elif s.foot.distance_to(PASS)<40 and swing>0 and elapsed>=1.6:
			advance()
	elif phase==3:
		move(s,shift)
		s.foot.x = clampf(s.foot.x,REAR.x,PASS.x)
	elif phase==4:
		s.foot = launch.lerp(HIT+Vector2(0,65),smoothstep(0,0.37,elapsed))

func paint(s: Variant) -> void:
	surface(s,Color("483143"),"洞")
	if phase<2:
		var stone := smoothstep(0.48,1.75,elapsed) if phase==1 else 0.0
		aperture(s,stone)
		if phase==0:
			for i in range(34):
				var p := Vector2(fmod(46*i+s.clock*129,1280),572+13*sin(i+s.clock))
				s.draw_line(p,p+Vector2(33,-7),ICE,3,true)
			s.caption(Vector2(640,540),"意识逆流的推演",17)
		else:
			var source := CORE+Vector2(0,140-87*smoothstep(0,0.5,elapsed))
			s.draw_circle(source,13*(1-stone),Color("aca8ac"))
		return
	var scatter := smoothstep(0.32,1.32,elapsed) if phase==4 else 0.0
	for i in range(34):
		var d := Vector2.from_angle(i*2.4+s.clock*2)
		var p := Vector2(462,333)+d*(23+i*3+scatter*1050)
		if phase==3:
			p = (PASS+Vector2(-145,-65)+d*60).lerp(p,smoothstep(0,0.47,elapsed))
		if phase==2:
			p = s.foot+Vector2(-89-i%7*19,-70)+d*(37+54*swing)
		bat(s,p,0.82,i)
	if phase==3 or (phase==4 and elapsed<0.33):
		bat(s,HIT,1.37,4)
		ring(s,HIT)
	hero(s)
	var hand: Vector2 = s.foot-Vector2(0,65)
	var angle := PI+(0.46-swing)*4.1-0.93 if phase==2 else PI
	if phase==4:
		angle += (smoothstep(0,0.62,elapsed)-0.5)*2.7
	for i in range(17):
		var q := hand+Vector2.from_angle(angle)*7*i
		var tooth := Vector2.from_angle(angle+PI/2)*(9+4*sin(i+s.clock*41))
		s.draw_circle(q,7,s.GOLD)
		s.draw_line(q-tooth,q+tooth,Color.WHITE,2,true)
	if phase==2:
		if guard>0:
			s.draw_arc(hand,75,0,TAU,56,Color(ICE,minf(1,guard*2)),5,true)
		var bar := hand-Vector2(71,99)
		s.draw_rect(Rect2(bar,Vector2(142,8)),Color("1b1523"))
		s.draw_rect(Rect2(bar,Vector2(142*pale,8)),Color("9ea4bc"))
		s.draw_rect(Rect2(bar+Vector2(142*pale,0),Vector2(142*snow,8)),ICE)
		s.caption(bar+Vector2(70,-8),"淡银  /  雪银",16)
		for j in range(7):
			var petal := Vector2.from_angle(j*TAU/7+s.clock)
			s.draw_circle(bar+Vector2(-20,4)+petal*9,5,Color("97ffcf"))
		ring(s,PASS)
	if phase==3:
		ring(s,REAR)
