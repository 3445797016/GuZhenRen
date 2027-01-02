extends "res://scenes/village/blood_lake.gd"
## 五转激战
const LEDGE := Vector2(803,341)
const DODGE := Vector2(1084,291)
const SPLASH := Vector2(1084,546)
var hit := false
var origin := LEDGE

func enter(s: Variant) -> void:
	s.foot = LEDGE

func goal(s: Variant) -> Vector2:
	return [LEDGE,DODGE,s.foot,SIGHT][phase]

func hint(_s: Variant) -> String:
	match phase:
		0:
			if elapsed<1.4: return "天地宏音震荡血湖 · 血河蟒转向洞顶来客"
			return "正气蛊压住蝠群，方源心无愧意 · 按 E 借雷翼离壁"
		1: return "落石击碎立足点，重新起飞" if hit and elapsed<0.6 else "血蟒撞顶 · 向右飞出红圈，避开落石"
		2: return "血狂蛊污染雷翼 · 按 E 催天蓬蛊护住空窍"
		_: return "五转交锋不可近身 · 游向左侧亮圈，按 E 寻找出路"

func use(s: Variant) -> void:
	if phase==0 and elapsed>=2.4:
		advance()
	elif phase==2 and elapsed>=1.25:
		advance()
	elif phase==3 and elapsed>=1.95 and s.foot.distance_to(SIGHT)<46:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==1:
		move(s,shift)
		s.foot.x = maxf(LEDGE.x,s.foot.x)
		s.foot.y = minf(383,s.foot.y)
		if elapsed>=1.8:
			if s.foot.distance_to(LEDGE)<174:
				hit = true
				s.foot = LEDGE
				elapsed = 0
			else:
				origin = s.foot
				s.aim = Vector2.INF
				advance()
	elif phase==2:
		s.foot = origin.lerp(SPLASH,smoothstep(0,1.25,elapsed))
	elif phase==3:
		move(s,shift*0.83)
		s.foot.y = maxf(484,s.foot.y)

func paint(s: Variant) -> void:
	lake(s,smoothstep(1,1.95,elapsed) if phase==3 else 0.0)
	var strike := smoothstep(0,0.64,elapsed) if phase==1 else 0.0
	var head := Vector2(384,337+26*sin(s.clock*3))
	if phase==0:
		head.y += 155*(1-smoothstep(0,1.4,elapsed))
		for i in range(16):
			bat(s,Vector2(541+i*18,278+57*sin(i+s.clock*4)+96*smoothstep(1.2,2.2,elapsed)),0.74,i)
	if phase==1:
		head = head.lerp(Vector2(594,113),strike)
	elif phase>=2:
		head = head.lerp(Vector2(594,113),1-smoothstep(0,1.1,elapsed) if phase==2 else 0.0)
		strike = 1-smoothstep(0,1.1,elapsed) if phase==2 else 0.0
	snake(s,head,0)
	var tie := Vector2(576-296*strike,237)
	s.actor(tie,Vector2.LEFT,28*strike,Color("cdd0c5"),127)
	s.draw_circle(tie-Vector2(0,101),14,BRONZE)
	s.caption(tie-Vector2(0,132),"铁血冷",18)
	if phase==0:
		for i in range(3):
			var u := clampf((elapsed-i*0.23)/1.34,0,1)
			s.draw_arc(tie,12+413*u,0,TAU,64,Color(s.GOLD,1-u),4,true)
	if phase==1:
		s.draw_arc(LEDGE,174,0,TAU,64,BLOOD,5,true)
		ring(s,DODGE)
		for i in range(28):
			var u := smoothstep(0.62+i*0.015,1.8,elapsed)
			s.draw_circle(Vector2(LEDGE.x+156*sin(i),85+u*u*263),6+i%10,Color("a96648"))
	if phase==3:
		swimmer(s)
		ring(s,SIGHT)
	else:
		hero(s)
		if phase>0:
			var back: Vector2 = s.foot-Vector2(0,72)
			for side in [-1,1]:
				var reach := 81.0 if phase==1 else 81*(1-smoothstep(0,1.2,elapsed))
				var tip := back+Vector2(side*reach,-reach*(0.8+0.4*sin(s.clock*21)))
				s.draw_line(back,tip,ICE if phase==1 else BLOOD,5,true)
