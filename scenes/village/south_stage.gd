extends Node3D
## 可复用的五域外景。村落只保留南门落点，镜头和步行使用本站坐标。
signal leave(target: String)
signal changed
const Trail = preload("res://core/sim/south_trail.gd")
const Actor = preload("res://scenes/village/robe_actor.gd")
const FLOOR = preload("res://scenes/village/south_ground.gdshader")
const GOLD: Color = Color("ffe096")
const JADE: Color = Color("a9f1d5")
var field: Trail
var walk: VillageWalk
var assets: VillageArt
var avatar: Actor = Actor.new()
var camera: Camera3D
var overlay: Control
var ui: Dictionary
var _front: Array[Sprite3D] = []
var _foot: Sprite3D
var _zoom: float = 17
var _msg: String = ""
const Weather = preload("res://scenes/village/trail_weather.gd")
var weather: Weather = Weather.new()
const Arts = preload("res://core/sim/border_arts.gd")
var arts: Arts = Arts.new()
var _choosing: bool = false
var _clock: float = 0
var _buttons: Dictionary = {}
var _dirty: bool = false
var _interval: float = 0


## 载入本站的地形、交互物和镜头。
func begin(v: VillageWalk, source: VillageArt, cam: Camera3D) -> void:
	walk = v
	field = v.south
	assets = source
	camera = cam
	ui = field.data.ui
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-53,32,0)
	light.light_energy = 1.24
	add_child(light)
	_ground()
	_scenery()
	if field.area.get("kind","")=="wall":
		weather.curtain(self,Color(field.area.color),field.era()==1)
	add_child(avatar)
	_foot = _shadow(field.pos,1.55)
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 3
	add_child(canvas)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_hud)
	camera.size = _zoom
	_pose(Vector2.ZERO,1.0)


func _ground() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(104,88)
	plane.subdivide_width = 259
	plane.subdivide_depth = 219
	var floor_node: MeshInstance3D = MeshInstance3D.new()
	floor_node.mesh = plane
	floor_node.extra_cull_margin = 5
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = FLOOR
	mat.set_shader_parameter("tiles",preload("res://assets/art/village/hd/terrain.png"))
	mat.set_shader_parameter("tint",Color(field.area.color))
	mat.set_shader_parameter("bone",field.site=="bone" or field.area.get("kind","") in ["stone","lava"])
	mat.set_shader_parameter("city",field.area.get("city",false))
	var kind: String = field.area.get("kind","")
	mat.set_shader_parameter("barrier",kind=="wall")
	mat.set_shader_parameter("skyland",kind in ["sky","chaos"])
	mat.set_shader_parameter("chaos",kind=="chaos")
	mat.set_shader_parameter("abyss",kind in ["rift","vein"])
	mat.set_shader_parameter("island",field.area.get("island",false))
	mat.set_shader_parameter("sand",kind in ["sand","ghost","bare"] or (field.region=="west" and kind=="pool"))
	mat.set_shader_parameter("snow",kind in ["snow","ice","frost"])
	mat.set_shader_parameter("mist",kind in ["cloud","mist","ghost"])
	mat.set_shader_parameter("lava",kind=="lava")
	if field.area.has("pool"):
		var lake: Array = field.area.pool
		mat.set_shader_parameter("pool",Vector4(lake[0],lake[1],lake[2],lake[3]))
		mat.set_shader_parameter("has_water",true)
		mat.set_shader_parameter("water",Color(field.area.river))
	var segments: PackedVector4Array = []
	var prev: Vector2 = Vector2(0,14)
	for i: int in 3:
		var p: Vector2 = field.point(i)
		if field.area.has("bridge") and signf(prev.y)!=signf(p.y):
			var x: float = field.area.bridge[0] if p.x<0 else field.area.bridge[1]
			segments.append(Vector4(prev.x,prev.y,x,signf(prev.y)*4))
			segments.append(Vector4(x,signf(prev.y)*4,x,signf(p.y)*4))
			prev = Vector2(x,signf(p.y)*4)
		segments.append(Vector4(prev.x,prev.y,p.x,p.y))
		prev = p
	segments.resize(10)
	mat.set_shader_parameter("roads",segments)
	if field.area.has("bridge"):
		mat.set_shader_parameter("has_water",true)
		mat.set_shader_parameter("water",Color(field.area.river))
		mat.set_shader_parameter("bridges",Vector2(field.area.bridge[0],field.area.bridge[1]))
		for x: float in field.area.bridge:
			for z: float in [-3.2,3.2]:
				for side: float in [-1.0,1.0]:
					_marker(Vector2(x+side*1.34,z),0.82,Color("96704b"),0.13)
	floor_node.material_override = mat
	add_child(floor_node)


func _marker(p: Vector2, height: float, color: Color, radius: float) -> void:
	var pillar: MeshInstance3D = MeshInstance3D.new()
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = radius*0.87
	cylinder.bottom_radius = radius
	cylinder.height = height
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	if height>2:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.46
		m.emission_enabled = true
		m.emission = color
	cylinder.material = m
	pillar.mesh = cylinder
	pillar.position = VillageArt.at(p,height*0.5)
	add_child(pillar)


func _shadow(p: Vector2, w: float) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.texture = assets.backlight.texture
	s.rotation.x = -PI/2+atan(VillageArt.SLOPE)
	s.position = VillageArt.at(p,0.035)
	s.pixel_size = w/s.texture.get_width()
	s.scale.y = 0.48
	s.modulate = Color(0.02,0.03,0.04,0.65)
	s.render_priority = -125
	add_child(s)
	return s


func _sprite(id: int, p: Vector2, w: float, house: bool = false) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.texture = assets._piece(id,house)
	s.position = VillageArt.at(p,0.04)
	s.rotation_degrees.x = VillageArt.ANGLE
	s.pixel_size = w/s.texture.get_width()
	s.offset.y = s.texture.get_height()*0.48
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.render_priority = clampi(roundi(p.y*3),-110,110)
	add_child(s)
	if p.y>=-15 and w>1.45:
		_front.append(s)
	return s


func _scenery() -> void:
	var kind: String = field.area.get("kind","")
	var island: bool = field.area.get("island",false)
	var barren: bool = kind in ["snow","ice","stone","bare","sand","lava","ghost","frost","rift","vein","sky","chaos","wall"]
	for a: Array in field.area.objects:
		var p: Vector2 = Vector2(a[1],a[2])
		var art_id: int = int(a[0])
		var s: Sprite3D = _sprite(3 if art_id==5 else (0 if art_id==6 else art_id),p,a[3],art_id<5)
		_shadow(p,a[3]*1.13)
		if field.site=="bone":
			s.modulate = Color(1.66,1.49,1.25)
		elif art_id>=5 and kind!="":
			s.modulate = Color.WHITE.lerp(Color(field.area.color)*1.65,0.62)
			if kind=="grass" or kind=="sand":
				s.scale.y = 1.65
		if art_id<5:
			_sprite(8,p+Vector2(a[3]*0.39,0.25),0.56)
	for i: int in (0 if island else 22):
		var x: float = -37+i*3.5
		_sprite(3 if barren or i%3==0 or field.site=="bone" else 0,Vector2(x,-17+sin(i)),6.4+sin(i))
		_sprite(3 if barren or i%2==0 else 0,Vector2(x,21+sin(i)),4.2)
	for side: float in [-1.0,1.0]:
		for i: int in (0 if island else 13):
			var z: float = -16+i*2.8
			if not field.area.has("bridge") or absf(z)>3.5:
				_sprite(3 if barren or i%2==0 else 0,Vector2(side*(22+sin(i)),z),4.8)
	for i: int in 68:
		var p: Vector2 = Vector2(19*sin(8.2*i),14*cos(13.4*i))
		if not barren and field.walkable(p) and not field.area.get("city",false) and (not field.area.has("bridge") or absf(p.y)>3.5):
			_sprite(5 if i%4==0 else 4,p,0.5+0.24*sin(i*3))
	for i: int in 3:
		var p: Vector2 = field.point(i)
		if field.site=="fork":
			var colors: Array[Color] = [Color("ffcd40"),Color("53baff"),Color("ff4839")]
			_marker(p+Vector2.UP,5.6,colors[i],0.63)
		elif field.site=="bone":
			_sprite(6,p+Vector2.UP,1.3)
		else:
			_sprite(12+i,p+Vector2.UP,0.96)
	if field.site=="bai":
		var curtain: MeshInstance3D = MeshInstance3D.new()
		var water: ShaderMaterial = ShaderMaterial.new()
		water.shader = preload("res://scenes/village/waterfall.gdshader")
		water.render_priority = -25
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(3.0,5.6)
		quad.material = water
		curtain.mesh = quad
		curtain.rotation_degrees.x = VillageArt.ANGLE
		curtain.position = VillageArt.at(Vector2(-9,-9))+curtain.basis.y*2.7
		add_child(curtain)


func _pose(shift: Vector2, dt: float) -> void:
	avatar.position = VillageArt.at(field.pos,0.05)
	avatar.pose(field.face,shift.length(),dt,false)
	_foot.position = avatar.position
	camera.size = lerpf(camera.size,_zoom,1-exp(-10*dt))
	camera.position = avatar.position+camera.basis.z*46+camera.basis.y*camera.size*0.12
	if arts.pulse>0 and arts.stagger>0:
		camera.position.x += sin(arts.pulse*60)*arts.pulse*0.27
	for s: Sprite3D in _front:
		var d: Vector3 = s.position-avatar.position
		var hides: bool = d.z>0 and d.z*0.69<s.texture.get_height()*s.pixel_size*s.scale.y+0.45 and absf(d.x)<s.pixel_size*s.texture.get_width()*0.52
		s.modulate.a = move_toward(s.modulate.a,0.16 if hides else 1.0,dt*6)


## 与村内共用手柄、键盘和存档节奏。
func tick(input: Vector2, distance: float, dt: float) -> void:
	if field.area.get("kind","")=="wall":
		var before: int = walk.practice.shock
		distance *= arts.tick(walk,dt,input.is_zero_approx() and field.trail.is_empty())
		_dirty = _dirty or before!=walk.practice.shock
		distance *= walk.roads.pace(1.0-absf(field.pos.y)/4.0)
	var shift: Vector2 = field.move(input,distance)
	_pose(shift,dt)
	if _choosing and field.nearby()!=1:
		_choosing = false
		_clock = 0
	weather.time += dt
	_clock -= dt
	_interval += dt
	_dirty = _dirty or not shift.is_zero_approx()
	if _dirty and _interval>1.5:
		changed.emit()
		_dirty = false
		_interval = 0
	overlay.queue_redraw()


func _use(choice: int = -1) -> void:
	if choice>=0 and not _choosing:
		return
	var result: Dictionary = field.inspect(choice)
	_choosing = result.get("choose",false)
	if result.is_empty():
		return
	walk.stones += int(result.stones)
	walk.roads.era = field.era()
	_msg = result.text
	_clock = 6.5
	changed.emit()


func _go(i: int) -> void:
	if not field.path_to(field.point(i)):
		_msg = ui.blocked
		_clock = 2.5


## 村外独占互动与选路输入。
func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if not _choosing and event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
			_cast(event.keycode-KEY_1)
			return
		match event.keycode:
			KEY_E,KEY_ENTER: _use()
			KEY_1: _use(0)
			KEY_2: _use(1)
			KEY_ESCAPE:
				_choosing = false
				field.trail.clear()
			KEY_M: leave.emit("")
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(9,_zoom-1.25)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(22,_zoom+1.25)
			MOUSE_BUTTON_RIGHT: field.trail.clear()
			MOUSE_BUTTON_LEFT:
				for key: String in _buttons:
					if _buttons[key].has_point(event.position):
						if key.begins_with("cast_"):
							_cast(int(key.substr(5)))
							return
						match key:
							"map": leave.emit("")
							"next": leave.emit(_next())
							"use": _use()
							"first": _use(0)
							"second": _use(1)
							"objective":
								var step: int = field.progress.get(field.site,0)
								if step<3:
									_go(step)
							_: _go(int(key))
						return
				var plane: Plane = Plane(Vector3(0,1,VillageArt.SLOPE).normalized(),0)
				var hit: Variant = plane.intersects_ray(camera.project_ray_origin(event.position),camera.project_ray_normal(event.position))
				if hit!=null and not field.path_to(Vector2(hit.x,hit.z)):
					_msg = ui.blocked
					_clock = 2.5


func _tag(key: String, text: String, p: Vector2, width: float, color: Color=GOLD) -> void:
	var rect: Rect2 = Rect2(p-Vector2(width/2,19),Vector2(width,38))
	overlay.draw_rect(rect,Color("10241ef2"))
	overlay.draw_rect(rect,color,false,1.0)
	overlay.draw_string(ThemeDB.fallback_font,rect.position+Vector2(0,25),text,HORIZONTAL_ALIGNMENT_CENTER,width,17,color)
	if key!="":
		_buttons[key] = rect


func _minimap(center: Vector2, done: int) -> void:
	var frame: Rect2 = Rect2(center-Vector2(92,69),Vector2(184,138))
	overlay.draw_rect(frame,Color("12281fee"))
	if field.area.get("kind","")=="wall":
		overlay.draw_rect(Rect2(center-Vector2(92,17),Vector2(184,34)),Color(field.area.color))
	if field.area.has("pool"):
		var lake: Array = field.area.pool
		overlay.draw_set_transform(center+4.6*Vector2(lake[0],lake[1]),0,Vector2(lake[2],lake[3]))
		overlay.draw_circle(Vector2.ZERO,4.6,Color(field.area.river))
		overlay.draw_set_transform(Vector2.ZERO)
	if field.area.get("island",false):
		overlay.draw_rect(frame,Color(field.area.river))
		for x: int in range(-18,19):
			var half: float = 7*sqrt(1.0-pow(x/19.0,2))
			for sign_y: int in [-1,1]:
				var height: float = minf(half,6)*4.6
				overlay.draw_rect(Rect2(center+Vector2(x*4.6-2.3,sign_y*41.4-height),Vector2(4.7,height*2)),Color("243f36"))
	if field.area.has("bridge"):
		overlay.draw_rect(Rect2(center-Vector2(92,14),Vector2(184,28)),Color(field.area.river))
		for x: float in field.area.bridge:
			overlay.draw_rect(Rect2(center+Vector2(x*4.6-6,-16),Vector2(12,32)),Color("be9360"))
	for box: Rect2 in field.footprints():
		var rect: Rect2 = Rect2(center+box.position*4.6,box.size*4.6)
		overlay.draw_rect(frame.intersection(rect),Color("86785e"))
	overlay.draw_rect(frame,GOLD,false,1.0)
	for p: Vector2 in field.trail:
		overlay.draw_circle(center+p*4.6,1.05,GOLD)
	for i: int in 3:
		var at: Vector2 = center+field.point(i)*4.6
		overlay.draw_circle(at,4.5,GOLD if done==i else (JADE if done>i else Color("879097")))
		if i==done:
			overlay.draw_arc(at,8,0,TAU,24,GOLD,1.3)
	overlay.draw_circle(center+field.pos*4.6,3.4,Color.WHITE)


func _next() -> String:
	if not field.area.has("gate"):
		return field.suggest()
	var next: String = field.chapter()
	return next if next!="" else "home"


func _cast(slot: int) -> void:
	if _choosing or field.area.get("kind","")!="wall":
		return
	if slot<3 and walk.practice.slots[slot] in [walk.practice.book.border.travel,walk.practice.book.border.fetus]:
		leave.emit("")
		return
	_msg = arts.cast(walk,slot)
	_clock = 3.5
	changed.emit()


func _wall_bar(center: float) -> void:
	var p: GuPractice = walk.practice
	var cfg: Dictionary = p.book.border
	var line: String = cfg.ui.inside if arts.inside(walk) else cfg.ui.safe
	if p.sovereign:
		line = cfg.ui.sovereign
	elif p.rank<p.b.immortal:
		line = cfg.ui.mortal
	elif p.shock>=cfg.limit:
		line = cfg.ui.stop if arts.inside(walk) else cfg.ui.hit % p.shock
	var hue: Color = Color("ff9575") if p.shock>=cfg.limit*.65 else JADE
	var bar: Rect2 = Rect2(center-190,97,380,5)
	overlay.draw_rect(bar,Color("10191d"))
	bar.size.x *= float(p.shock)/cfg.limit
	overlay.draw_rect(bar,hue)
	if arts.pulse>0 or arts.ward:
		var foot: Vector2 = camera.unproject_position(avatar.position)
		var ripple: Color = Color("ff6b52") if arts.stagger>0 else (GOLD if arts.ward else JADE)
		ripple.a = 0.65 if arts.ward else minf(1.0,arts.pulse*2.1)
		overlay.draw_arc(foot,34+100*(0.48-arts.pulse),0,TAU,56,ripple,2.6,true)
	_tag("",line,Vector2(center,38),380,hue)
	_tag("",cfg.ui.status % [p.shock,cfg.limit,p.mind,p.beads],Vector2(center,78),380,hue)
	if _choosing:
		return
	for i: int in 4:
		var label: String = cfg.ui.empty
		if i==3:
			if p.move>=0:
				label = p.book.moves[p.move].name
		elif p.slots[i]!="":
			label = p.items[p.slots[i]].name
		_tag("cast_"+str(i),str(i+1)+" "+label,Vector2(center+(i-1.5)*146,overlay.size.y-30),142,JADE if arts.cooldown<=0 else GOLD)


func _draw_hud() -> void:
	var size: Vector2 = overlay.size
	var center: float = size.x*0.5
	var done: int = field.progress.get(field.site,0)
	_buttons.clear()
	weather.paint(overlay,camera,field.area)
	for i: int in range(0,field.trail.size(),2):
		overlay.draw_circle(camera.unproject_position(VillageArt.at(field.trail[i],0.1)),3,GOLD)
	var near: int = field.nearby()
	for i: int in 3:
		var p: Vector2 = camera.unproject_position(VillageArt.at(field.point(i),2.85))
		if p.x>110 and p.x<size.x-110 and (p.y>230 or p.x<size.x-280) and p.y>143 and p.y<size.y-150 and near!=i:
			_tag(str(i),field.area.points[i][2],p,136,GOLD if i==done else JADE)
	var special: bool = field.area.has("gate")
	var name_text: String = field.area.name if special else walk.roads.data.sites[field.site][1]
	var journal: String = field.extra.ui.journal % [walk.roads.data.regions[field.region],field.completed(),field.regional_size()]
	if special:
		journal = field.layers.ui.stages[field.era()]
		if field.area.kind=="wall":
			var speed: float = walk.roads.pace(1.0-absf(field.pos.y)/4.0)
			journal = field.layers.ui.pressure % [name_text,walk.roads.rank,roundi(speed*100)]
	_tag("",name_text+"  ·  "+field.area.title,Vector2(175,38),308)
	_tag("",journal+"    "+ui.page % int(field.area.page),Vector2(175,78),308,JADE)
	if done<3:
		_tag("objective",ui.step % [field.area.points[done][2],done],Vector2(175,118),308)
	else:
		var next: String = _next()
		var caption: String = field.layers.ui.next % field.layers.sites[next].name if field.layers.sites.has(next) else ui.next % walk.roads.data.sites[next][1]
		_tag("next",caption,Vector2(175,118),308)
	_tag("map",ui.map,Vector2(size.x-112,38),184)
	if size.x>=840 and size.y>=480:
		_minimap(Vector2(size.x-112,138),done)
	if _choosing:
		for i: int in 2:
			_tag("first" if i==0 else "second",str(i+1)+"  "+field.area.options[i],Vector2(center+(-153 if i==0 else 153),size.y-82),298)
	elif near>=0:
		_tag("use",ui.use % field.area.points[near][3],Vector2(center,size.y-82),270)
	if _clock>0 or _choosing:
		var w: float = minf(1150,size.x-40)
		var rect: Rect2 = Rect2(center-w*0.5,size.y-176,w,66)
		overlay.draw_rect(rect,Color("10241ef2"))
		overlay.draw_rect(rect,GOLD,false,1.0)
		overlay.draw_multiline_string(ThemeDB.fallback_font,rect.position+Vector2(8,25),_msg,HORIZONTAL_ALIGNMENT_CENTER,w-16,17,2,GOLD)
	if field.area.get("kind","")=="wall":
		_wall_bar(center)
		if not _choosing:
			return
	_tag("",field.extra.ui.choose if _choosing else ui.hint,Vector2(center,size.y-30),600,JADE)
