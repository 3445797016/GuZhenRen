extends "res://scenes/village/brow_duel.gd"
## 扬眉吐气
const POSTS := [Vector2(872,508),Vector2(507,474),Vector2(303,552)]
func enter(s: Variant) -> void:
	s.foot = Vector2(637,549)

func goal(_s: Variant) -> Vector2:
	return POSTS[phase]

func hint(_s: Variant) -> String:
	match phase:
		0:
			if elapsed<2.6: return "至亲血虫直指一代 · 天鹤以师兄两子心血炼成此蛊"
			return "昔日双鹤因血海真传反目 · 到东侧按 E 看一代迎战"
		1:
			if elapsed<1.6: return "一代振翅扑杀 · 天鹤以玄光破血影，光圈御血雾"
			if elapsed<3.2: return "扬眉吐气 · 白眉连通两窍，血鬼尸无法自复真元"
			return "移到西侧按 E 观察刀翅血蝠斩眉"
		_:
			if elapsed<1.8: return "断丝旋即续上 · 血滴子与刀翅血蝠转攻天鹤"
			return "白光将破，天鹤俯视山寨 · 退至西南按 E"

func use(s: Variant) -> void:
	if elapsed<[2.6,3.2,1.8][phase] or s.foot.distance_to(goal(s))>48:
		return
	if phase==2:
		s.complete()
	else:
		advance()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	move(s,shift)

func paint(s: Variant) -> void:
	yard(s)
	var t := elapsed if phase==1 else (4.0 if phase==2 else 0.0)
	var dash := smoothstep(0,0.8,t)-smoothstep(1.8,3,t)
	var a := Vector2(510+347*dash,348-69*smoothstep(0,0.7,t))
	var b := Vector2(1010+87*smoothstep(0.76,1.25,t),294)
	var reach := smoothstep(1.45,1.82,t)
	var assault := phase==2 and elapsed>=0.85
	duel(s,a,b,reach,94,73+ (7*sin(s.clock*27) if assault else 0))
	if phase==0:
		var bug := b-Vector2(58,71)
		s.draw_line(bug,a-Vector2(0,72),Color("ff616785"),2,true)
		s.draw_circle(bug,10+3*sin(s.clock*6),BLOOD)
		s.caption(bug-Vector2(60,22),"至亲血虫",17)
	elif t<1.45:
		for i in range(6):
			var p := a+Vector2(-33*i,37*sin(i+t*6))
			s.actor(p,Vector2.RIGHT,0,Color(1,0.1,0.15,0.32),125)
			s.draw_line(b-Vector2(0,105),p-Vector2(0,73),ICE,2,true)
			s.draw_circle(b-Vector2(80,51+i*6),36+i*4,Color("f2344320"))
	else:
		var hit := thread(a,b,0.48,1)
		swarm(s,a-Vector2(0,75),b-Vector2(71,70) if assault else hit)
		if not assault:
			var cut := fmod(s.clock*2,1)
			for side in [-1,1]:
				s.draw_line(hit,hit+Vector2(34*side,57)*cut,Color(Color.WHITE,1-cut),3,true)
		var drain := minf(0.74,(t-1.45)*0.2+(elapsed*0.09 if phase==2 else 0))
		for p in [a,b]:
			s.draw_rect(Rect2(p.x-52,p.y+11,104,7),Color("241625"))
			s.draw_rect(Rect2(p.x-52,p.y+11,104*(1-drain*(1.0 if p==a else 0.65)),7),ICE)
	hero(s)
	ring(s,goal(s))
