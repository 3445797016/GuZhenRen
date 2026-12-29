extends Node3D
## 可复用的五域外景。村落只保留南门落点，镜头和步行使用本站坐标。
signal leave(target: String)
signal changed
const Trail = preload("res://core/sim/south_trail.gd")
const BANK: Texture2D = preload("res://assets/art/village/regions/waterside.webp")
const BANK_RECTS: Array[Rect2] = [
	Rect2(0,0,600,584),Rect2(622,0,632,588),
	Rect2(0,615,622,639),Rect2(640,592,614,662)
]
const Studio = preload("res://scenes/village/region_studio.gd")
const Relief = preload("res://scenes/village/region_relief.gd")
const Art = preload("res://scenes/village/landmark_art.gd")
var painting: Dictionary
var _boats: Array[Sprite3D] = []
var _sheet: Texture2D
var _sun: Color
var _phase: float = 0.0
const FLOOR = preload("res://scenes/village/south_ground.gdshader")
const GOLD: Color = Color("ffe096")
const JADE: Color = Color("a9f1d5")
var field: Trail
var walk: VillageWalk
var assets: VillageArt
var avatar: Sprite3D = Sprite3D.new()
var camera: Camera3D
var overlay: Control
var ui: Dictionary
var _front: Array[Sprite3D] = []
var _cast_shadows: Dictionary[Sprite3D, Sprite3D] = {}
var _shadows: Dictionary[Sprite3D, Sprite3D] = {}
var _foot: Sprite3D
var _zoom: float = 16.6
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
	painting = JSON.parse_string(FileAccess.get_file_as_string("res://data/region_art.json"))[field.site]
	_sheet = Art.sheet(field.region)
	_sun = Color(painting.light)
	_zoom = cam.size
	avatar.texture = VillageArt.HERO
	avatar.hframes = 2
	avatar.vframes = 2
	avatar.pixel_size = 2.43/600.0
	avatar.rotation_degrees.x = VillageArt.ANGLE
	avatar.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	avatar.modulate = Color(1.10,1.06,1.02)*Color.WHITE.lerp(_sun,0.45)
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
	Relief.apply(mat,painting,field.area.objects)
	var studio: Dictionary = painting.studio
	var point: Array = field.area.objects[studio.structure[0]]
	var garden: Array = field.area.objects[studio.foliage[0]]
	mat.set_shader_parameter("local_centres",Vector4(point[1],point[2],garden[1],garden[2]))
	mat.set_shader_parameter("sea_of_qi",field.site=="qi")
	mat.set_shader_parameter("wash_color",Color(studio.glow[0]))
	mat.set_shader_parameter("wash_strength",studio.glow[1]*0.01)
	var channel: Array = painting.get("channel",[0,0,0])
	mat.set_shader_parameter("channel",Vector3(channel[0],channel[1],channel[2]))
	mat.set_shader_parameter("crescent",field.area.get("crescent",0.0))
	mat.set_shader_parameter("pigments",preload("res://assets/art/village/regions/floor.webp"))
	mat.set_shader_parameter("sunlight",_sun)
	mat.set_shader_parameter("surface",["moss","clay","rock","town","jade","stone","snow","dune","beach"].find(painting.ground))
	mat.set_shader_parameter("tiles",preload("res://assets/art/village/hd/terrain.png"))
	mat.set_shader_parameter("tint",Color(field.area.color))
	var kind: String = field.area.get("kind","")
	mat.set_shader_parameter("barrier",kind=="wall")
	mat.set_shader_parameter("skyland",kind in ["sky","chaos"])
	mat.set_shader_parameter("chaos",kind=="chaos")
	mat.set_shader_parameter("abyss",kind in ["rift","vein"])
	mat.set_shader_parameter("island",field.area.get("island",false))
	mat.set_shader_parameter("mist",kind in ["cloud","mist","ghost"])
	mat.set_shader_parameter("lava",kind=="lava")
	if field.area.has("pool"):
		var lake: Array = field.area.pool
		mat.set_shader_parameter("pool",Vector4(lake[0],lake[1],lake[2],lake[3]))
		mat.set_shader_parameter("has_water",true)
		mat.set_shader_parameter("water",Color(field.area.river))
	var segments: PackedVector4Array = []
	var prev: Vector2 = Vector2(0,14)
	segments.append(Vector4(0,21,0,14))
	for i: int in 3:
		var p: Vector2 = field.point(i)
		if field.area.has("crescent") and i==1:
			segments.append(Vector4(prev.x,prev.y,-9,-5.5))
			prev = Vector2(-9,-5.5)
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
		for side: int in field.area.bridge.size():
			Studio.bridge(self,field.area.bridge[side],studio.spans[side],_sun)
	floor_node.material_override = mat
	add_child(floor_node)


func _beam(p: Vector2, color: Color) -> void:
	var pillar: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = preload("res://scenes/village/royal_light.gdshader")
	glow.set_shader_parameter("hue",color)
	glow.render_priority = roundi(p.y*3)
	quad.size = Vector2(3.6,9.0)
	quad.material = glow
	pillar.mesh = quad
	pillar.rotation_degrees.x = VillageArt.ANGLE
	pillar.position = VillageArt.at(p,0.08)+pillar.basis.y*4.45
	add_child(pillar)


func _shadow(p: Vector2, w: float) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.texture = assets.backlight.texture
	s.rotation.x = -PI/2+atan(VillageArt.SLOPE)
	s.position = VillageArt.at(p,0.035)
	s.pixel_size = w/s.texture.get_width()
	s.scale.y = 0.64
	s.modulate = Color(0.02,0.03,0.04,0.78)
	s.render_priority = -125
	add_child(s)
	return s


func _paint(id: int, p: Vector2, w: float, mirror: bool = false) -> Sprite3D:
	return _place(Art.cell(_sheet,id),p,w,mirror)


func _place(image: Texture2D, p: Vector2, w: float, mirror: bool) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.texture = image
	s.modulate = _sun
	s.flip_h = mirror
	var shade: Sprite3D = _shadow(p,w*1.24)
	s.position = VillageArt.at(p,0.04)
	s.rotation_degrees.x = VillageArt.ANGLE
	s.pixel_size = w/s.texture.get_width()
	s.offset.y = s.texture.get_height()*0.445
	if painting.has("vista") and image is AtlasTexture:
		s.offset.y = s.texture.get_height()*0.47
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.render_priority = clampi(roundi(p.y*3),-110,110)
	add_child(s)
	if p.y>=-15:
		_front.append(s)
		_shadows[s] = shade
	return s


# 船身压低至吃水线，摆动只影响画件。
func _moor(boat: Sprite3D) -> void:
	boat.offset.y = boat.texture.get_height()*0.34
	_boats.append(boat)


func _dress() -> void:
	for boat: Array in painting.get("moorings",[]):
		_moor(_paint(12,Vector2(boat[0],boat[1]),boat[2]))
	for prop: Array in painting.get("bank",[]):
		var bank_image: AtlasTexture = AtlasTexture.new()
		bank_image.atlas = BANK
		bank_image.region = BANK_RECTS[prop[0]]
		bank_image.filter_clip = true
		var detail: Sprite3D = _place(bank_image,Vector2(prop[1],prop[2]),prop[3],prop[1]>0)
		if prop[0]==2:
			_moor(detail)
	for detail: Array in painting.trim:
		var texture: Texture2D = assets._piece(detail[0],false)
		_place(texture,Vector2(detail[1],detail[2]),detail[3],detail[1]>0)
	if painting.ground!="moss":
		return
	for i: int in field.area.objects.size():
		var a: Array = field.area.objects[i]
		var p: Vector2 = Vector2(a[1],a[2])
		for j: int in 3:
			var x: float = (0.3+0.1*j)*a[3]*(-1 if i%2==0 else 1)
			var foot: Vector2 = p+Vector2(x,0.24+sin(i+j)*0.25)
			if not field.area.has("bridge") or absf(foot.y)>3.6:
				_place(assets._piece(4 if j!=1 else 5,false),foot,0.9+0.3*cos(i+j),j==2)


func _scenery() -> void:
	# 沿用碰撞基座，画面由本站逐项指定。远景位于通行边缘之外。
	var studio: Dictionary = painting.studio
	var grove: Dictionary = {}
	for tree: Array in painting.get("grove",[]):
		grove[int(tree[0])] = tree[1]
	for i: int in field.area.objects.size():
		var a: Array = field.area.objects[i]
		var p: Vector2 = Vector2(a[1],a[2])
		var w: float = a[3]*1.12
		if field.site=="bladeplain":
			w *= 0.52
		if i in studio.get("covered",[]):
			continue
		if i==studio.structure[0] or i==studio.foliage[0]:
			var growing: bool = i==studio.foliage[0]
			var deck: Array[Texture2D] = Studio.PLANTS if growing else Studio.SCENES
			var width: float = studio.foliage[1] if growing else studio.structure[1]
			var local: Sprite3D = _place(Studio.cell(deck,studio.cell),p,width,false)
			local.offset.y = local.texture.get_height()*0.478
			if field.site=="bladeplain":
				local.scale.y = 0.48
			elif field.area.get("kind","") not in ["sky","chaos"]:
				_cast_shadows[local] = Studio.cast_on_ground(self,local,p,0.85 if growing else 0.62)
		elif painting.has("vista") and not painting.has("offshore") and i==int(painting.vista[1]):
			var subject: Sprite3D = _place(Relief.piece(painting.vista[0]),p,painting.vista[2],false)
			if field.site=="bladeplain":
				subject.scale.y = 0.51
		elif grove.has(i):
			_place(Relief.piece(painting.vista[0]),p,grove[i],i%2==0)
		elif i==int(painting.landmark[1]) and not painting.has("water_feature"):
			var focal: Sprite3D = _place(Art.piece(painting.landmark[0]),p,painting.landmark[2],false)
			if field.site=="bladeplain":
				focal.modulate *= Color(0.55,0.78,1.2)
				focal.scale.y = 0.38
		else:
			var anchor: Sprite3D = _paint(painting.anchors[i],p,w,p.x>0)
			if field.site=="bladeplain" and painting.anchors[i]==6:
				anchor.scale.y = 0.42
	if painting.has("offshore"):
		var at_sea: Vector2 = Vector2(painting.offshore[0],painting.offshore[1])
		var offshore: Sprite3D = _place(Relief.piece(painting.vista[0]),at_sea,painting.vista[2],false)
		offshore.offset.y = offshore.texture.get_height()*0.37
		if field.site=="dark_sky":
			_moor(offshore)
		elif field.site=="floe":
			offshore.rotation.x = -PI/2+atan(VillageArt.SLOPE)
			offshore.offset = Vector2.ZERO
			offshore.scale.y = 0.82
			_front.erase(offshore)
	if painting.has("water_feature"):
		var water: Array = painting.water_feature
		var detail: Sprite3D = _place(Art.piece(painting.landmark[0]),Vector2(water[0],water[1]),water[2],false)
		if field.site=="jade":
			_moor(detail)
		if field.site=="eddy":
			detail.rotation.x = -PI/2+atan(VillageArt.SLOPE)
			detail.offset = Vector2.ZERO
			detail.scale.y = 0.84
			_front.erase(detail)
	_dress()
	for accent: Array in painting.get("margins",[]):
		var prop: Sprite3D = _place(Relief.piece(accent[0]),Vector2(accent[1],accent[2]),accent[3],accent[1]>0)
		if accent[0]==58 or accent[0]==61:
			prop.offset.y = prop.texture.get_height()*0.36
	for detail: Array in painting.scenery:
		_paint(detail[0],Vector2(detail[1],detail[2]),detail[3])
	for vista: Array in painting.ridge:
		var point: Vector2 = Vector2(vista[1],vista[2])
		var far: Sprite3D = _paint(vista[0],point,vista[3],point.x>0)
		far.modulate = _sun*Color(0.78,0.84,0.89)
	for i: int in 3:
		var p: Vector2 = field.point(i)
		var side: float = -1.0 if p.x<0 else 1.0
		_paint(painting.signs[i],p+Vector2(side*1.32,-0.42),1.85)
		if field.site=="fork":
			var colors: Array[Color] = [Color("ffcd40"),Color("53baff"),Color("ff4839")]
			_beam(p+Vector2.UP,colors[i])
		elif painting.ground in ["town","jade"] or field.site in ["shang","xiong","yi","bai","ink","merfolk","ore","moon","sparrow"]:
			var person: Texture2D = assets._piece(12+i,false)
			_place(person,p+Vector2(-side*1.24,-0.3),2.18*person.get_width()/person.get_height(),side<0)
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
	var face: Vector2 = field.face
	var row: int = (2 if face.y<0 else 0) if absf(face.y)>absf(face.x) else 1
	_phase = fmod(_phase+shift.length()/0.37,4.0) if shift.length()>0.00005 else 0.0
	var casting: bool = arts.pulse>0
	var stride: bool = int(_phase)%2==1 and not casting
	avatar.texture = VillageArt.WALK if stride else VillageArt.HERO
	avatar.frame = 3 if casting or (stride and row==1 and int(_phase)==3) else row
	avatar.flip_h = face.x<0 if casting or row==1 else int(_phase)==3
	var feet: Vector2 = (VillageArt.WALK_FEET if stride else VillageArt.STILL_FEET)[avatar.frame]
	avatar.offset = Vector2(313.5-feet.x,feet.y-313.5)
	avatar.render_priority = roundi(field.pos.y*3)+1
	_foot.position = avatar.position
	camera.size = lerpf(camera.size,_zoom,1-exp(-9.5*dt))
	camera.position = avatar.position+camera.basis.z*46+camera.basis.y*camera.size*0.19
	if arts.pulse>0 and arts.stagger>0:
		camera.position.x += sin(arts.pulse*60)*arts.pulse*0.27
	for s: Sprite3D in _front:
		var d: Vector3 = s.position-avatar.position
		var hides: bool = d.z>0 and d.z*0.69<s.texture.get_height()*s.pixel_size*s.scale.y+0.45 and absf(d.x)<s.pixel_size*s.texture.get_width()*0.52
		s.modulate.a = move_toward(s.modulate.a,0.16 if hides else 1.0,dt*6)
		_shadows[s].modulate.a = 0.64*s.modulate.a
		if _cast_shadows.has(s):
			_cast_shadows[s].modulate.a = 0.22*s.modulate.a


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
	for boat: Sprite3D in _boats:
		var phase: float = weather.time*1.64+boat.position.x
		boat.position.y = -VillageArt.SLOPE*boat.position.z+0.04+sin(phase)*0.05
		boat.rotation.z = 0.017*cos(phase)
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
	var result: Dictionary = walk.investigate(choice)
	_choosing = result.get("choose",false)
	if result.is_empty():
		return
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
			MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(7.2,_zoom-1.4)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(24.0,_zoom+1.4)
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
		if field.area.has("crescent"):
			var offset: float = field.area.crescent
			for i: int in 48:
				var x: float = (i+0.5)/24.0-1.0
				var edge: float = sqrt(1.0-x*x)
				overlay.draw_line(Vector2(x,-edge)*4.6,Vector2(x,minf(edge,offset-edge))*4.6,Color(field.area.river),0.20)
		else:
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
