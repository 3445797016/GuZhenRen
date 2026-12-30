extends Node2D
## 特效在世界坐标中取样，随村落镜头移动。节点不接收输入或参与命中判定。
var camera: Camera3D
var source: Vector3
var target: Vector3
var style: String
var age: float = 0.0
const LIFE: float = 0.82


func _init(cam: Camera3D, start: Vector2, end: Vector2, kind: String) -> void:
	camera = cam
	source = VillageArt.at(start,1.15)
	target = VillageArt.at(end,1.15)
	style = kind


func _process(dt: float) -> void:
	age += dt
	if age>=LIFE or not is_instance_valid(camera):
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	var t: float = clampf(age/LIFE,0,1)
	var a: Vector2 = camera.unproject_position(source)
	var b: Vector2 = camera.unproject_position(target)
	var unit: float = maxf(1,b.distance_to(camera.unproject_position(target+camera.basis.x)))
	var fade: float = 1.0-smoothstep(0.6,1.0,t)
	if style in ["hunt","hunt_light","hunt_refined"]:
		_crescent(a,b,unit,age)
	elif style=="palm":
		_hand(a,b,unit,t,fade)
	else:
		if style!="rain":
			_swarm(unit,t,fade)
		if style!="swarm":
			_rain(b,unit,t,fade)


func _hand(a: Vector2, b: Vector2, unit: float, t: float, fade: float) -> void:
	var axis: Vector2 = a.direction_to(b) if a!=b else Vector2.UP
	var reach: float = sin(PI*t)
	var center: Vector2 = a.lerp(b,reach)
	var ink: Color = Color("221332",fade)
	var rim: Color = Color("cb9bff",fade)
	draw_line(a,center,Color(rim,fade*0.35),unit*0.18,true)
	draw_circle(center,unit*0.28,ink)
	draw_arc(center,unit*0.28,0,TAU,32,rim,1.6,true)
	for i: int in 5:
		var ray: Vector2 = axis.rotated((i-2)*0.55)
		var joint: Vector2 = center+ray*unit*0.48
		var tip: Vector2 = joint+unit*0.25*ray.rotated((2-i)*reach)
		var finger: PackedVector2Array = [center+ray*unit*0.2,joint,tip]
		draw_polyline(finger,rim,unit*0.12,true)
		draw_polyline(finger,ink,unit*0.08,true)
	if t>0.5:
		draw_circle(center,unit*0.105,Color("ffeba6",fade))


func _rain(center: Vector2, unit: float, t: float, fade: float) -> void:
	for i: int in 13:
		var progress: float = clampf(t*2.5-i*0.11,0,1)
		if progress<=0 or progress>=1:
			continue
		var hue: Color = Color("b4faff" if style=="rain" else "ddb1ff",fade)
		var end: Vector2 = center+Vector2((i*5%13-6)*0.13,sin(i*3.1)*0.32)*unit
		var tail: Vector2 = Vector2(0.32,-1)*unit
		var tip: Vector2 = end+tail*(1-progress*progress)*3.8
		draw_line(tip,tip+tail*1.8,Color(hue,0.24*fade),unit*0.11,true)
		draw_line(tip,tip+tail,hue,unit*0.045,true)
		draw_line(tip+tail*0.78,tip+tail*0.78+tail.orthogonal()*0.15,hue,2,true)
		draw_line(tip+tail*0.78,tip+tail*0.78-tail.orthogonal()*0.15,hue,2,true)


func _swarm(unit: float, t: float, fade: float) -> void:
	var glow: Color = Color("72ebbc" if style=="swarm" else "c187fb",fade)
	for i: int in 6:
		var last: Vector2
		for j: int in 17:
			var u: float = clampf(t*1.5-j*0.023,0,1)
			var angle: float = i*TAU/6+u*6
			var orbit: Vector3 = Vector3(cos(angle),sin(angle),sin(angle*2)*0.4)
			var point: Vector2 = camera.unproject_position(source.lerp(target,u)+orbit*sin(PI*u)*1.45)
			var width: float = unit*(0.14-j*0.007)
			if j>0:
				draw_line(last,point,glow,width,true)
				draw_line(last,point,Color("213744",fade),width*0.54,true)
			else:
				draw_circle(point,unit*0.12,glow)
				draw_circle(point,unit*0.05,Color("fff5c9",fade))
			last = point


# 刀身和余辉取同一个弧面。小光蛊加宽弧面，提纯真元只改变色泽。
func _crescent(a: Vector2, b: Vector2, unit: float, seconds: float) -> void:
	var travel: float = clampf(seconds/0.2,0.0,1.0)
	var rest: float = clampf((seconds-0.2)/0.22,0,1)
	if rest>=1.0:
		return
	var axis: Vector2 = a.direction_to(b) if a!=b else Vector2.UP
	var side: Vector2 = axis.orthogonal()
	var tip: Vector2 = a.lerp(b,travel)
	var tone: Color = Color("84ffce" if style=="hunt_refined" else "79dfff")
	var radius: float = unit*(1.05 if style=="hunt_light" else 0.56)
	var fade: float = 1.0-rest
	var bow: PackedVector2Array = []
	for j: int in range(-16,17):
		var t: float = j/16.0
		bow.append(tip+radius*(side*t-axis*t*t*0.68))
	for i: int in [3,2,1]:
		draw_polyline(bow,Color(tone,fade*0.11),radius*0.19*i,true)
	for j: int in 32:
		var width: float = 1.0-pow((j-15.5)/16.0,2)
		var current: Vector2 = bow[j]
		var tail: Vector2 = current-axis*radius*width*0.65
		draw_line(tail,current,Color(tone,0.28*fade),radius*0.07,true)
		draw_line(current,bow[j+1],Color(tone,fade),1.0+width*radius*0.21,true)
	draw_polyline(bow,Color("f4ffff",fade),2.0,true)
	if rest>0:
		for i: int in 9:
			var ray: Vector2 = Vector2.from_angle(i*TAU/9.0)
			var edge: Vector2 = b+ray*rest*radius*(1.1+0.4*sin(i*5))
			draw_line(edge,edge+ray*radius*fade*0.3,Color(tone,fade),2.0,true)
