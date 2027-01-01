extends "res://scenes/village/blood_veil.gd"
## 第一条时间线，白凝冰的冰川吞没一代，方源被困在最后的空隙。
const LOTUS := Vector2(501,478)
const EVADE := Vector2(290,346)
const BLOCK := Vector2(402,361)
const REFUGE := Vector2(210,518)
const CLASH := Vector2(577,367)
const DODGE_TIME := 2.4
const FREEZE_TIME := 3.4
var locked := LOTUS
var retries := 0
var retreat := false

func enter(s: Variant) -> void:
	s.foot = REST

func goal(_s: Variant) -> Vector2:
	return [LOTUS,EVADE,Vector2(337,403),REFUGE,Vector2(183,539)][phase]

func hint(_s: Variant) -> String:
	match phase:
		0:
			if elapsed<1.9:
				return "正道双鹤反目 · 一代自陈夺走血海真传的缘由"
			return "一代索要天元宝莲 · 按 E 以毁莲相逼"
		1: return "鬼爪锁定！向西北退避，切出扑击路线"
		2:
			if elapsed<1.25:
				return "冰手拦下鬼爪 · 冰霜正重新凝结"
			return "白凝冰愿护你活下去 · 靠近按 E 接下托付"
		3: return "避开血蝠与冰锋，退入西南空隙" if not retreat else "冰川吞没一代 · 血幕即将破裂"
		_: return "冰隙正在收缩 · 按 E 寻找破冰之法" if elapsed>=1.55 else "天鹤上人升空，冰川已覆盖青茅山"

func use(s: Variant) -> void:
	if s.foot.distance_to(goal(s))>54:
		return
	if phase==0 and elapsed>=2.2:
		locked = s.foot
		advance()
	elif phase==2 and elapsed>=1.45:
		advance()
	elif phase==4 and elapsed>=1.55:
		s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	elapsed += dt
	inside(s,shift)
	if phase==1:
		if elapsed>=0.85 and s.foot.distance_to(EVADE)<55:
			advance()
		elif elapsed>=DODGE_TIME:
			# The lotus stays with Fang Yuan. Retry only the locked strike.
			retries += 1
			elapsed = 0
			s.foot = locked
			s.aim = Vector2.INF
	elif phase==3:
		if not retreat and s.foot.distance_to(REFUGE)<56:
			retreat = true
			elapsed = 0
		if retreat:
			s.foot = REFUGE+(s.foot-REFUGE).limit_length(57)
			if elapsed>=FREEZE_TIME:
				advance()
	elif phase==4:
		s.foot = REFUGE+(s.foot-REFUGE).limit_length(maxf(41,75-elapsed*13))

func paint(s: Variant) -> void:
	yard(s)
	var freeze := 1.0 if phase==4 else (clampf(elapsed/FREEZE_TIME,0,1) if retreat else 0.0)
	var burst := smoothstep(0.64,0.86,freeze)
	var elder := CRANE-Vector2(0,burst*304)
	s.actor(elder,Vector2.LEFT,0,Color("eadabb"),129)
	if burst<0.5:
		s.caption(elder-Vector2(0,144),"天鹤上人",18)
	var foe := ANCESTOR
	var bai := BAI
	if phase==0:
		s.caption(Vector2(640,121),"血海真传 · 师兄弟反目" if elapsed<1.9 else "天元宝莲 · 以毁莲相逼",20)
		foe = ANCESTOR.lerp(Vector2(615,416),smoothstep(0.8,2.2,elapsed))
		skull(s,foe-Vector2(0,178),1.0)
		for i in range(8):
			var petal: Vector2 = s.foot-Vector2(0,83)+Vector2.from_angle(i*PI/4)*16
			s.draw_circle(petal,9,Color("e5ede1"))
		s.draw_circle(s.foot-Vector2(0,83),10,s.GOLD)
	elif phase==1:
		var leap := smoothstep(0.34,0.85,elapsed)
		foe = Vector2(615,416).lerp(locked,leap)
		bai = BAI.lerp(BLOCK,leap)
		s.draw_line(Vector2(615,416),locked,Color("ff5b415e"),62)
		s.draw_arc(locked,46,0,TAU*(1-elapsed/DODGE_TIME),48,BLOOD,5,true)
		for side in [-1,1]:
			var root := foe-Vector2(0,77)
			var wing := root+Vector2(side*90,-51+23*sin(elapsed*28))
			s.draw_colored_polygon(PackedVector2Array([root,wing,root+Vector2(54*side,25)]),Color("921935"))
		if retries>0:
			s.caption(Vector2(640,136),"沿金圈方向退避",18)
	elif phase==2:
		bai = BLOCK
		foe = locked.lerp(Vector2(607,385),smoothstep(0,0.68,elapsed))
		_parry(s,bai,foe)
	else:
		var t := 1.0 if retreat else smoothstep(0,0.85,elapsed)
		var charge := absf(sin(elapsed*5)) if not retreat else 0.0
		bai = BLOCK.lerp(CLASH,t)+Vector2(charge*32,0)
		foe = Vector2(607,385).lerp(Vector2(767,365),t)-Vector2(charge*83,0)
		_swarm(s,bai,foe,freeze)
	if freeze<0.55:
		s.actor(foe,foe.direction_to(s.foot),elapsed*122 if phase>0 else 0,Color("ff9276"),140)
		s.caption(foe-Vector2(0,149),"古月一代",18)
	if freeze<0.4:
		s.actor(bai,Vector2.RIGHT,elapsed*90 if phase==3 and not retreat else 0,ICE,128)
		s.caption(bai-Vector2(0,142),"白凝冰",18)
	veil(s,1-burst,burst)
	if freeze>0:
		_glacier(s,freeze,burst)
	if not retreat or phase==4:
		ring(s,goal(s))
	hero(s)

func _parry(s: Variant, bai: Vector2, foe: Vector2) -> void:
	var wrist := bai+Vector2(16,-73)
	var hit := wrist+Vector2(51,-5)
	var regrow := smoothstep(0.35,1.23,elapsed)
	for i in range(3):
		var claw := foe+Vector2(-18,-72+i*6)
		s.draw_line(claw,claw.lerp(hit,1-smoothstep(0,0.6,elapsed)),BLOOD,4,true)
	s.draw_line(wrist,wrist.lerp(hit,regrow),ICE,15,true)
	if elapsed<1:
		for i in range(19):
			var d := Vector2.from_angle(i*2.4)
			var p := hit+d*elapsed*(68+i*4)+Vector2(0,elapsed*elapsed*95)
			s.draw_line(p,p+d*12,Color(ICE,1-elapsed),4,true)

func _swarm(s: Variant, bai: Vector2, foe: Vector2, freeze: float) -> void:
	if freeze>0.54:
		return
	for i in range(17):
		var t := fmod(i*0.19+s.clock*1.7,1.0)
		var p := foe.lerp(bai,t)+Vector2(0,-60+sin(i*7+t*5)*76)
		if i%3==0:
			s.draw_circle(p,5,BLOOD)
		else:
			var flap := sin(s.clock*32+i)*12
			s.draw_polyline(PackedVector2Array([p+Vector2(-13,flap),p,p+Vector2(13,flap)]),Color("8d1237"),4,true)
	for i in range(6):
		var dir := Vector2.from_angle(i*TAU/6+s.clock*4)
		s.draw_line(bai+dir*37,bai+dir*75,ICE,4,true)

func _glacier(s: Variant, t: float, burst: float) -> void:
	# The ice advances from Bai's feet, leaving one pocket southwest.
	for i in range(27):
		var x := i*51.0
		var growth := smoothstep(0.0,0.34,t-absf(x-CLASH.x)/1140.0)
		if growth<0.002:
			continue
		var base := Vector2(x,361+growth*372)
		var tip := Vector2(x+47*sin(i),361-growth*(367+84*sin(i*7)))
		s.draw_colored_polygon(PackedVector2Array([base-Vector2(89,0),tip,base+Vector2(80,0)]),Color("8fcae5e9"))
		s.draw_line(base,tip,Color("ddffffa2"),3,true)
	if burst>0 and burst<1:
		for j in range(28):
			var d := Vector2.from_angle(j*TAU/28)
			var p := CENTER+d*(RADII+Vector2.ONE*burst*153)
			s.draw_line(p,p+d*33,Color(BLOOD,1-burst),5,true)
	var radius := maxf(69,121-elapsed*15) if phase==4 else 121.0
	s.draw_circle(REFUGE,radius,Color("284455"))
	s.draw_arc(REFUGE,radius,0,TAU,72,Color("deffff"),6,true)
