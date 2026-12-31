extends "res://scenes/village/lesson_base.gd"
## 章内坐标按横九纵五编排。场景自己指定出发点、布景和分段动作。
const TONES = {
	"炉":"614236","林":"35553d","洞":"303d45","街":"726652","堂":"725244",
	"店":"885f42","河":"337174","雪":"899faa","坡":"666b42","雷":"303e54",
	"冰":"506f84","血":"552637"
}
const HELP = {
	"取":"抵近按 E 拾取","证":"按 E 查验两处印记","听":"圈内静止听声","追":"跟上移动目标按 E",
	"炼":"环转金时按 E","斩":"诱敌抬手后按 E 反击","射":"在金圈按 E 发射月刃",
	"潜":"等巡光熄灭再入圈按 E","护":"按 E 起盾，留在盾内","躲":"诱出红线后纵向闪避",
	"退":"退到标记处","冲":"穿过标记，超时重来","引":"引敌靠近后撤到第二圈",
	"飞":"起跳点按 E 展翼","封":"按 E 布印，再按 E 合拢"
}
var terrain: String
var spawn_at: Vector2
var props: Array = []
var beats: Array = []
var origin: Vector2
var anchor: Vector2
var mode: String
var clocked: float = 0
var meter: float = 0
var active: bool = false
var wind: float = 0
var elapsed: float = 0
var marker: Vector2
var impact: float = 0
var retry: float = 0
var source: Vector2
var end_at: Vector2
var side: float
var last_action: String


func tile(cell: int) -> Vector2:
	return Vector2(95+110*floori(cell/10.0),169+79*(cell%10))


func place(kind: String, cell: int) -> void:
	props.append([kind,tile(cell)])


func beat(kind: String, cell: int, title: String) -> void:
	beats.append([kind,tile(cell),title])


func enter(s: Variant) -> void:
	s.foot = spawn_at
	begin(s)


func begin(s: Variant) -> void:
	origin = s.foot
	mode = beats[phase][0]
	anchor = beats[phase][1]
	side = 1.0 if anchor.x<640 else -1.0
	active = false
	clocked = 0
	meter = 0
	wind = 0
	elapsed = 0
	marker = anchor


func goal(_s: Variant) -> Vector2:
	if mode=="追":
		return anchor+Vector2(67*sin(elapsed*1.7),34*cos(elapsed*2))
	if mode=="潜" and not quiet():
		if origin.distance_to(anchor)>93:
			return origin
		return anchor+Vector2(side*118,0)
	if active:
		match mode:
			"证": return anchor+Vector2(side*121,0)
			"引": return anchor+Vector2(side*202,82 if anchor.y<400 else -82)
			"躲": return marker+Vector2(0,122 if marker.y<410 else -122)
	return anchor


func quiet() -> bool:
	return fmod(elapsed,3.6)>=1.35


func hint(_s: Variant) -> String:
	var tip: String = HELP[mode]
	if retry>0:
		tip = "失手 · 重试这一段"
	elif mode=="引" and active:
		tip = "保持移动，别被追上"
	elif mode=="潜":
		tip = "巡光消失，入圈按 E" if quiet() else "退到光圈之外等待"
	return "%d/%d  %s  ·  %s" % [phase+1,beats.size(),beats[phase][2],tip]


func miss(s: Variant) -> void:
	s.foot = origin
	s.aim = Vector2.INF
	retry = 0.65
	begin(s)


func resolve(s: Variant) -> void:
	last_action = mode
	source = s.foot
	end_at = anchor+Vector2(side*142,0)
	impact = 0.38 if mode in ["斩","射","飞","封","炼","护"] else 0.12
	if mode=="飞":
		end_at = anchor+Vector2(side*181,-44 if anchor.y>400 else 44)
	s.aim = Vector2.INF


func use(s: Variant) -> void:
	if impact>0 or retry>0 or goal(s).distance_to(s.foot)>50:
		return
	match mode:
		"取","追","射","飞":
			resolve(s)
		"潜":
			if quiet():
				resolve(s)
		"证":
			if active:
				resolve(s)
			else:
				active = true
		"封":
			if not active:
				active = true
			elif wind>=0.48:
				resolve(s)
		"炼":
			if meter>=0.68:
				resolve(s)
		"斩":
			if active and wind>=0.66:
				resolve(s)
		"护":
			active = true


func step(s: Variant, shift: Vector2, dt: float) -> void:
	if impact>0:
		impact = maxf(0,impact-dt)
		if last_action=="飞":
			s.foot = source.lerp(end_at,1-impact/0.38)
		if impact<=0:
			if phase+1==beats.size():
				s.complete()
			else:
				phase += 1
				begin(s)
		return
	retry = maxf(0,retry-dt)
	if retry>0:
		return
	elapsed += dt
	move(s,shift)
	var dist: float = anchor.distance_to(s.foot)
	if active:
		wind += dt
	match mode:
		"退","冲":
			if dist<45:
				resolve(s)
			elif mode=="冲" and elapsed>6.4:
				miss(s)
		"听":
			meter = meter+dt if dist<54 and shift.is_zero_approx() else 0.0
			if meter>=1.25:
				resolve(s)
		"潜":
			if not quiet() and dist<65 and elapsed>0.85:
				miss(s)
		"炼":
			if dist<54:
				clocked += dt
				meter = fmod(clocked,1.35)/1.35
			else:
				clocked = 0
				meter = 0
		"封","护":
			if active and (dist>70 or (mode=="封" and wind>1.5)):
				miss(s)
			elif mode=="护" and active and wind>1.15:
				resolve(s)
		"斩","引","躲":
			if not active and dist<68:
				active = true
				marker = s.foot
			elif active and mode=="躲" and wind>=0.87:
				if absf(s.foot.y-marker.y)>73:
					resolve(s)
				else:
					miss(s)
			elif active and mode=="引":
				if goal(s).distance_to(s.foot)<43:
					resolve(s)
				elif wind>2.5 or (wind>0.65 and marker.distance_to(s.foot)<65):
					miss(s)
			elif active and mode=="斩" and wind>1.42:
				miss(s)


func landscape(s: Variant) -> void:
	var tone := Color(str(TONES[terrain]))
	surface(s,tone,terrain)
	if terrain in ["河","血","冰"]:
		for i in range(74):
			var q := Vector2(fmod(i*109+s.clock*29,1360)-80,179+i*53%417)
			s.draw_line(q,q+Vector2(21+i%37,sin(i)*4),Color("daf4f54d"),2)
	if terrain=="炉":
		for i in range(6):
			s.draw_arc(Vector2(640,396),143+12*i,0,TAU,80,Color("f6c46644"),2)


func draw_prop(s: Variant, item: Array) -> void:
	var p: Vector2 = item[1]
	var tint := Color.WHITE
	if p.y>s.foot.y and p.y-s.foot.y<325 and absf(p.x-s.foot.x)<198:
		tint.a = 0.34
	match item[0]:
		"楼","殿","门":
			var facade: int = 0 if item[0]=="殿" else 1
			if item[0]=="楼":
				facade = 2 if terrain in ["街","店","炉"] else (3 if terrain in ["林","坡","河"] else 1)
			s.prop(facade,p,305 if item[0]=="殿" else 235,true,tint)
			for edge in [-1,1]:
				s.prop(5 if edge==1 else 4,p+Vector2(edge*123,8),61,false,tint)
		"竹","石","草":
			s.prop({"竹":0,"石":3,"草":4}[item[0]],p,{"竹":251,"石":148,"草":76}[item[0]],false,tint)
		"案":
			for dx in [-86,86]:
				s.draw_line(p+Vector2(dx,0),p+Vector2(dx,-51),Color("42221c"),12)
				s.draw_line(p+Vector2(dx-3,-5),p+Vector2(dx-3,-48),Color("b67541"),2)
			s.draw_rect(Rect2(p.x-98,p.y-52,196,19),Color("54291b"))
			s.draw_rect(Rect2(p.x-108,p.y-68,216,29),Color("936039"))
			for y in [-67,-43,-35]:
				s.draw_line(p+Vector2(-106,y),p+Vector2(106,y),Color("e2af68"),2)
			if terrain in ["店","炉"]:
				s.prop(9,p-Vector2(39,50),69)
			else:
				s.draw_rect(Rect2(p.x-63,p.y-66,84,22),Color("eedba5"))
				for j in range(7):
					s.draw_line(p+Vector2(-52+j*10,-63),p+Vector2(-52+j*10,-48),Color("69462d"),2)
			s.draw_circle(p+Vector2(66,-57),12,Color("242326"))
			s.draw_line(p+Vector2(66,-55),p+Vector2(75,-93),Color("ebbc73"),4)
		"灯","旗":
			s.draw_line(p,p-Vector2(0,156),Color("3f3025"),8)
			if item[0]=="灯":
				s.draw_circle(p-Vector2(0,137),44,Color("ffaa4320"))
				s.prop(8,p,183,false,tint)
			else:
				s.draw_rect(Rect2(p.x,p.y-154,60,92),Color("923a2c"))
				s.caption(p+Vector2(30,-98),"盟")
		"碑":
			s.prop(7,p,155,false,tint)
			s.caption(p-Vector2(0,71),"古月",19)
		"蜂":
			for i in range(22):
				s.draw_circle(p+Vector2.from_angle(i+s.clock)*i*4,4,Color("ffc454"))
		"蟾":
			if s.chapter==120 and phase>=2:
				p.x += minf(650,elapsed*217 if phase==2 else 650)
			s.draw_circle(p-Vector2(0,74),82,Color("738447"))
			for k in [-1,1]:
				s.draw_circle(p+Vector2(k*51,-131),21,Color("dcc45a"))
				s.draw_circle(p+Vector2(k*51,-131),11,Color("1b291a"))
		"莲":
			for i in range(10):
				s.draw_circle(p+Vector2.from_angle(i*TAU/10)*29,18,Color("edfff3bb"))
			s.draw_circle(p,16,s.GOLD)
		"蛇":
			for i in range(32):
				s.draw_circle(p+Vector2(62*sin(i*0.25+s.clock),-5*i),21-i*0.28,Color("d9eee6"))


func spectacle(_s: Variant) -> void:
	pass


func paint(s: Variant) -> void:
	landscape(s)
	for obj: Array in props:
		if obj[1].y<=s.foot.y:
			draw_prop(s,obj)
	spectacle(s)
	var dest: Vector2 = goal(s)
	var enemy := anchor+Vector2(side*142,0)
	var cyan := Color("a3edff")
	var red := Color("fa7159")
	if mode in ["斩","射","引","追"] and s.chapter not in [13,22,60,61,71,77,80,84,95,99,100,114,116,120,122,129,130,131,132,147,149,150,157,161,162,163,164,165,168,187,194]:
		if mode=="追":
			enemy = dest
		elif mode=="引" and active:
			enemy = enemy.move_toward(s.foot,wind*125)
		s.actor(enemy,enemy.direction_to(s.foot),s.clock*117 if mode in ["引","追"] else 0,Color("e8a69d"),133)
	if mode=="潜":
		s.draw_circle(anchor,76,Color("4fffbe28") if quiet() else Color("fa503b63"))
	if mode=="躲" and active:
		s.draw_line(Vector2(0,marker.y),Vector2(1280,marker.y),Color("e65b5269"),146)
		s.draw_line(Vector2(0,marker.y),Vector2(minf(1280,wind*1470),marker.y),cyan,4)
	if mode=="护":
		s.draw_circle(s.foot-Vector2(0,58),86,Color("7acde46a") if active else Color("ede3b121"))
		s.draw_line(enemy-Vector2(0,72),enemy.lerp(anchor,minf(1,wind))-Vector2(0,72),red,6)
	if mode in ["斩","封","炼","听"]:
		var fill: float = meter
		var ready: bool = meter>=0.68
		if mode in ["斩","封"]:
			fill = wind/1.45
			ready = wind>=(0.66 if mode=="斩" else 0.48)
		s.draw_arc(anchor,61,-PI/2,-PI/2+TAU*minf(1,fill),48,s.GOLD if ready else red,7)
	if mode=="冲":
		s.draw_line(Vector2(382,94),Vector2(382+516*maxf(0,1-elapsed/6.4),94),s.GOLD,4)
	ring(s,dest)
	var lift: float = 84*sin(PI*impact/0.38) if impact>0 and last_action=="飞" else 0.0
	s.actor(s.foot-Vector2(0,lift),s.face,s.walk)
	for obj: Array in props:
		if obj[1].y>s.foot.y:
			draw_prop(s,obj)
	if impact>0:
		var t: float = 1-impact/0.38
		if last_action in ["射","斩"]:
			var center := source.lerp(end_at,t)-Vector2(0,72)
			var angle: float = 0 if side>0 else PI
			var blade := red if s.chapter==157 else cyan
			for i in range(5,0,-1):
				var tail := center-Vector2(side*i*8,0)
				s.draw_arc(tail,36+i,angle-1.24,angle+1.24,36,Color(blade,0.11),9+i*2,true)
			s.draw_arc(center,38,angle-1.2,angle+1.2,36,blade,8,true)
			s.draw_arc(center,40,angle-1.1,angle+1.1,36,Color.WHITE,2,true)
			if t>0.61:
				for i in range(13):
					var dir := Vector2.from_angle(i*2.4)
					var hit := end_at-Vector2(0,72)+dir*(t-0.61)*(120+i*6)
					s.draw_line(hit,hit+dir*13,blade,2,true)
		else:
			s.draw_arc(s.foot,32+54*t,0,TAU,56,s.GOLD,3)
	if terrain in ["雷","雪","冰"]:
		for i in range(76):
			var p := Vector2(i*107%1280,fmod(i*43+s.clock*(541 if terrain=="雷" else 64),720))
			s.draw_line(p,p+Vector2(-4,22 if terrain=="雷" else 3),Color("d3f4ff80"),2)
	s.caption(dest-Vector2(0,48),beats[phase][2],18)
	if mode=="引" and active:
		s.draw_line(marker,s.foot,Color("f8997677"),3)
