extends "res://scenes/village/wolf_spider.gd"
## 前人开道后人跑路
const TURN := Vector2(430,486)
const WALL := Vector2(684,406)
const MOUTH := Vector2(1104,270)
var beats := [["撤",TURN],["听",WALL],["钻",MOUTH]]
var reserve := 1.0
var resting := false
var cast_from := Vector2.ZERO

func enter(s: Variant) -> void:
	s.foot = Vector2(252,394)

func goal(s: Variant) -> Vector2:
	return [s.foot,TURN,WALL,WALL,MOUTH][phase]

func hint(_s: Variant) -> String:
	match phase:
		0: return "雄蝠已死，蝠群失序 · 按 E 挥金蜈突围，舍去失控雷翼"
		1: return "血蝠扑向雷翼 · 退到弯道，按 E 回身斩杀追兵"
		2: return "余蝠溃逃 · 靠近石壁，按 E 用地听肉耳草探查"
		3:
			if elapsed<1.1: return "石后有心跳 · 金蜈磨开石茧"
			return "花酒行者留下的千里地狼蛛 · 按 E 注入雪银真元炼化"
		_:
			if resting: return "真元将尽 · 停骑催动天元宝莲，汲取元石恢复"
			return "沿花酒行者的旧道向右上钻行 · 抵达出口按 E"

func use(s: Variant) -> void:
	if s.foot.distance_to(goal(s))>46:
		return
	if phase==0:
		cast_from = s.foot-Vector2(0,65)
	if phase==1 and elapsed<1.25 or phase==3 and elapsed<2.15:
		return
	if phase==4:
		if not resting:
			s.complete()
		return
	advance()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	if phase==1 or phase==2:
		move(s,shift)
		s.foot.x = minf(s.foot.x,500 if phase==1 else WALL.x)
	elif phase==4:
		if resting:
			reserve = minf(1,reserve+dt*0.86)
			resting = reserve<1
			return
		var before: Vector2 = s.foot
		move(s,shift)
		reserve = maxf(0,reserve-before.distance_to(s.foot)/248)
		resting = reserve<=0

func paint(s: Variant) -> void:
	surface(s,Color("473344"),"洞")
	if phase<4:
		_cocoon(s)
	else:
		_spider(s,s.foot+Vector2(0,37))
		var base: Vector2 = s.foot-Vector2(62,146)
		s.draw_rect(Rect2(base,Vector2(124,8)),Color("201929"))
		s.draw_rect(Rect2(base,Vector2(124*reserve,8)),ICE)
		if resting:
			for i in range(9):
				var d := Vector2.from_angle(i*TAU/9+s.clock)
				s.draw_circle(s.foot-Vector2(0,56)+d*33,12,Color("96f5d2ad"))
	hero(s)
	if phase<3:
		_chase(s)
	if phase==0 or (phase==2 and elapsed<0.65) or (phase==3 and elapsed<1.45):
		var hand: Vector2 = s.foot-Vector2(0,65)
		var dir := Vector2.from_angle(PI+sin(s.clock*9)) if phase<3 else Vector2.RIGHT
		for i in range(18):
			var p := hand+dir*i*6
			var tooth := dir.orthogonal()*(9+4*sin(s.clock*51+i))
			s.draw_circle(p,7,Color("a46b25"))
			s.draw_line(p-tooth,p+tooth,s.GOLD,3,true)
	if phase!=0:
		ring(s,goal(s))

func _chase(s: Variant) -> void:
	var wing: Vector2 = s.foot-Vector2(0,66)
	var center := wing-Vector2(89,0)
	if phase==1:
		wing = cast_from.lerp(Vector2(158,327),smoothstep(0,0.58,elapsed))
		center = wing.lerp(center,smoothstep(0.77,1.25,elapsed))
	if phase==0 or (phase==1 and elapsed<0.77):
		for side in [-1,1]:
			var tip := wing+Vector2(69*side,-56+24*sin(s.clock*24))
			s.draw_polyline(PackedVector2Array([wing,tip,tip+Vector2(-12*side,32)]),ICE,5,true)
	var scatter := smoothstep(0,0.74,elapsed) if phase==2 else 0.0
	for i in range(21):
		var d := Vector2.from_angle(i*2.4+s.clock)
		var p := center+d*(41+i*2+scatter*1400)
		var flap := 10*sin(s.clock*28+i)
		s.draw_polyline(PackedVector2Array([p+Vector2(-12,flap),p,p+Vector2(12,flap)]),BLOOD,4,true)

func _cocoon(s: Variant) -> void:
	var c := WALL+Vector2(128,-38)
	var split := smoothstep(0.69,1.88,elapsed) if phase==3 else 0.0
	if split>0:
		_spider(s,c)
	for i in range(24):
		var d := Vector2.from_angle(i*2.4)
		var p := c+d*(sqrt(i)*22+split*151)
		s.draw_circle(p,51*(1-split),Color("655863").lightened(0.07*(i%4)))
	if phase==3:
		var u := fmod(elapsed*1.8,1)
		s.draw_arc(c,30+u*105,0,TAU,48,Color(ICE,1-u),3,true)
		if elapsed>1.7:
			s.draw_line(s.foot-Vector2(0,60),c,ICE,3,true)
