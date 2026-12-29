extends RefCounted
## 仅作表现，随镜头投影到当地水面、熔沟与山谷，不改变寻路和奖励。
const Trail = preload("res://core/sim/south_trail.gd")
var time: float = 0.0


## 在交互标记之前画出环境动效。
func paint(layer: Control, camera: Camera3D, area: Dictionary) -> void:
	var effect: String = area.get("effect","")
	if effect.is_empty():
		return
	var scale: float = layer.size.y/camera.size
	var count: int = 7 if effect=="wing" else (140 if effect=="snow" else 62)
	for i: int in count:
		var seed_x: float = fposmod(i*0.61803,1.0)
		var phase: float = fposmod(i*0.3814+time*(0.17+0.05*sin(i)),1.0)
		var x: float = seed_x*40-20
		var z: float = fposmod(i*0.75488,1.0)*30-15
		var height: float = 0.2
		var opacity: float = sin(phase*PI)
		match effect:
			"bubble","glint","ash":
				if area.has("pool"):
					var pool: Array = area.pool
					x = pool[0]+sin(i*4.3)*pool[2]*0.76
					z = pool[1]+cos(i*4.3)*pool[3]*sin(i)*0.83
					if not Trail.in_pool(area,Vector2(x,z)):
						continue
				else:
					z *= 0.18
					if absf(x-area.bridge[0])<1.55 or absf(x-area.bridge[1])<1.55:
						continue
				if effect=="ash":
					height += phase*3.1
			"wing":
				x = fposmod(time*2.7+i*1.5,52)-26
				height = 4+sin(i+time*1.8)*0.28
				z = sin(i*2.2)*4-1
			"snow","petal":
				height = (1-phase)*9
				x += phase*3+sin(time*1.7+i)
			"gust":
				x = 48*phase-24
				height += seed_x*1.6
			"firefly":
				x += cos(time+i)
				height = 1+sin(i+time*2)*0.7
		var p: Vector2 = camera.unproject_position(VillageArt.at(Vector2(x,z),height))
		if not Rect2(Vector2.ZERO,layer.size).grow(50).has_point(p):
			continue
		var r: float = scale*(0.025+0.028*seed_x)
		var light: Color = Color(0.95,1,1,opacity*0.8)
		match effect:
			"bubble":
				layer.draw_arc(p,scale*(0.05+phase*0.3),0,TAU,16,light,1.2,true)
			"wing":
				var tip: Vector2 = Vector2(scale*0.26,sin(time*7+i)*scale*0.13)
				layer.draw_polyline(PackedVector2Array([p-tip,p,p+Vector2(tip.x,-tip.y)]),Color("fff7e4"),2,true)
			"glint","gust":
				var w: float = r*(14 if effect=="gust" else 4)
				layer.draw_line(p,p+Vector2(w,0),light,1.2,true)
			"ash","firefly":
				var glow: Color = Color("ffb358") if effect=="ash" else Color("99ffcc")
				glow.a = opacity*0.2
				layer.draw_circle(p,r*3,glow)
				layer.draw_circle(p,r,light)
			_:
				if effect=="petal":
					light = Color(1,0.64,0.58,opacity)
				layer.draw_circle(p,r,light)


## 界壁立在通道中央，地脉震荡后高度与不透明度一起衰减。
func curtain(parent: Node3D, hue: Color, thin: bool) -> void:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	var veil: ShaderMaterial = ShaderMaterial.new()
	veil.shader = preload("res://scenes/village/border.gdshader")
	veil.set_shader_parameter("hue",hue)
	veil.set_shader_parameter("strength",0.46 if thin else 1.0)
	quad.size = Vector2(42,3.4 if thin else 7.2)
	quad.material = veil
	mesh.mesh = quad
	mesh.position.y = quad.size.y/2
	parent.add_child(mesh)
