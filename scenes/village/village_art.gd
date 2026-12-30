class_name VillageArt
extends Node3D
## 相机保持固定俯角。所有纸片的底边中心落在山坡上，遮挡按场景深度计算。
const BUILDINGS: Texture2D = preload("res://assets/art/village/town.png")
const DECOR: Texture2D = preload("res://assets/art/village/props.png")
const HERO: Texture2D = preload("res://assets/art/village/hd/hero.png")
const WALK: Texture2D = preload("res://assets/art/village/hd/walk.png")
const TOWN: Texture2D = preload("res://assets/art/village/hd/town.png")
const LAND: Texture2D = preload("res://assets/art/village/hd/land.png")
const HUNT: Texture2D = preload("res://assets/art/village/hd/hunt.png")
const StoneArt = preload("res://scenes/village/stone_art.gd")
var stone_art: StoneArt = StoneArt.new()
const MIDYEAR: Texture2D = preload("res://assets/art/village/hd/midyear.webp")
const TOSS_TIME: float = 0.5
const ROOFS: Dictionary = {0:Rect2(3,42,617,553),1:Rect2(624,118,630,420),2:Rect2(0,681,616,517),3:Rect2(625,658,629,554)}
const WILD: Dictionary = {0:Rect2(8,0,599,610),1:Rect2(620,0,634,604),3:Rect2(0,627,609,608),6:Rect2(628,685,626,477)}
const FOREST: Array[Rect2] = [Rect2(52,91,552,514),Rect2(681,161,521,376),Rect2(83,722,488,419),Rect2(691,755,501,372)]
const STILL_FEET: Array[Vector2] = [Vector2(320,612),Vector2(300,612),Vector2(316,610),Vector2(284,605)]
const WALK_FEET: Array[Vector2] = [Vector2(317,615),Vector2(323,599),Vector2(315,615),Vector2(325,603)]
var _allies: Array[Sprite3D] = []
var _feet: Array[Sprite3D] = []
var boar: Sprite3D
var _boar_shadow: Sprite3D
var _season: Dictionary = {}
var _throw_from: Vector2
var _throw_time: float = 0.0
var _casting: float = 0.0
var _west: bool = false
const GROUND: Shader = preload("res://scenes/village/ground.gdshader")
const SLOPE: float = 0.085
const ANGLE: float = -39.0
const ROWS: Array[int] = [2,312,575,855,1251]
const TOWN_ROWS: Array[int] = [0,420,831,1252]
const RobeActor = preload("res://scenes/village/robe_actor.gd")
var model: RobeActor = RobeActor.new()
var hero: Sprite3D
var backlight: Sprite3D
var rival: Sprite3D
var rival_shadow: Sprite3D
var targets: Array[Sprite3D] = []
var occluders: Array[Sprite3D] = []
var _shadows: Texture2D
var _frame: int = 0
var _row: int = 0
var _left: bool = false
var _phase: float = 0.0
var _foliage: Array[Sprite3D] = []
var _panes: Dictionary = {}


static func at(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(p.x,-SLOPE*p.y+up,p.y)


func _floor_mesh(w: Dictionary) -> void:
	var floor_node: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(132,170)
	plane.subdivide_width = 330
	plane.subdivide_depth = 425
	floor_node.position.z = 30.0
	floor_node.mesh = plane
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter("tiles",preload("res://assets/art/village/hd/terrain.png"))
	var roads: PackedVector4Array = []
	var widths: PackedFloat32Array = []
	for a: Array in w.paths:
		roads.append(Vector4(a[0],a[1],a[2],a[3]))
		widths.append(a[4])
	roads.resize(24)
	widths.resize(24)
	var stream: PackedVector2Array = []
	for a: Array in w.stream:
		stream.append(VillageWalk.vec(a))
	mat.set_shader_parameter("roads",roads)
	mat.set_shader_parameter("widths",widths)
	mat.set_shader_parameter("stream",stream)
	floor_node.material_override = mat
	floor_node.extra_cull_margin = 14.0
	add_child(floor_node)


func _shadow(p: Vector2, width: float, alpha: float = 0.74) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = _shadows
	sprite.position = at(p,0.045)
	sprite.rotation.x = -PI/2.0 + atan(SLOPE)
	sprite.pixel_size = width / 96.0
	sprite.scale.y = 0.46
	sprite.modulate = Color(0.012,0.022,0.026,alpha)
	sprite.render_priority = -125
	add_child(sprite)
	return sprite


func _order(z: float) -> int:
	return clampi(roundi((z-79.0 if z>50 else z)*3.0),-120,120)


func _billboard(tex: Texture2D, p: Vector2, width: float) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.position = at(p,0.025)
	s.texture = tex
	s.render_priority = _order(p.y)
	s.sorting_use_aabb_center = false
	s.pixel_size = width / tex.get_width()
	s.offset.y = tex.get_height() * 0.48
	s.rotation_degrees.x = ANGLE
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	return s


func _piece(id: int, town: bool) -> Texture2D:
	var key: int = id + (20 if town else 0)
	if not _panes.has(key):
		var atlas: AtlasTexture = AtlasTexture.new()
		var regions: Dictionary = ROOFS if town else WILD
		if regions.has(id):
			atlas.atlas = TOWN if town else LAND
			atlas.region = regions[id]
			atlas.filter_clip = true
			_panes[key] = atlas
			return atlas
		atlas.atlas = BUILDINGS if town else DECOR
		var cols: int = 3 if town else 4
		var rows: Array[int] = TOWN_ROWS if town else ROWS
		var w: float = atlas.atlas.get_width() / float(cols)
		var row: int = floori(float(id)/cols)
		atlas.region = Rect2(w*(id%cols)+3,rows[row]+2,w-6,rows[row+1]-rows[row]-4)
		atlas.filter_clip = true
		_panes[key] = atlas
	return _panes[key]


func _prop(id: int, x: float, z: float, height: float, shade: bool = true) -> Sprite3D:
	var p: Vector2 = Vector2(x,z)
	var img: Texture2D = _piece(id,false)
	var s: Sprite3D = _billboard(img,p,height * img.get_width()/img.get_height())
	if id < 7:
		s.flip_h = sin(x*14.3+z*2.1)>0.0
		s.modulate = Color.WHITE.darkened(0.07+0.07*cos(x*3.25+z))
	if z>50 and id==3:
		s.modulate = Color(0.31,0.51,0.55)
		s.scale *= 1.13+0.29*sin(x*8.0+z*2.3)
	if id >= 12:
		s.offset.y = img.get_height()*0.49
	if height > 2.5:
		occluders.append(s)
	if shade:
		_shadow(p,height*(0.64 if id>=12 else 1.12))
	if id in [0,1,2,4,5,6]:
		_foliage.append(s)
	return s


func _wilds() -> void:
	for i: int in 100:
		var x: float = -49 + (i%34)*3.0
		var z: float = -28 - floorf(i/34.0)*4.1 + sin(i)*1.25
		_prop(3 if i%3==0 else i%2,x,z,6.2+1.2*sin(i*4),false)
	for i: int in 48:
		for side: float in [-1.0,1.0]:
			_prop(0 if i%3 else 3,side*(37.8+2*sin(i)) + 1.8,-31.0+i*1.6,6.2+sin(i*4),false)
	for i: int in 30:
		_prop(1 if i%2 else 0,-43.0+i*3,46.5+sin(i)*2,6.5,false)
	for i: int in 49:
		var x: float = -34 + fmod(i*7.13,68.0)
		var z: float = -23.0 - sin(i*2.54)*3.3
		if x < 27 and absf(x-18)>2.5:
			_prop(0,x,z,4.4+sin(i),false)
	for i: int in 30:
		var x: float = 12.5+fmod(i*3.71,13.0)
		var z: float = -22+sin(i*3.17)*4.1
		_prop(5,x,z,0.55+0.3*sin(i*1.1),false)
	for i: int in 9:
		var rock: Sprite3D = _prop(3,37.9+sin(i)*0.4,-24+i*1.2,3.7+cos(i),false)
		rock.modulate = Color("816760")
	_prop(3,35.2,-15.5,2.35,false).modulate = Color("74615b")
	for i: int in 97:
		var x: float = -8.0+fmod(6.3*i,16.0)
		_prop(6,x,74+2.45*sin(i*2.22),0.81+0.4*sin(i),false)
	for i: int in 14:
		_prop(3,i*2.7-17,68+1.6*sin(2.5*i),7.6,false)
		for side: float in [-1.0,1.0]:
			_prop(3,side*(10.8+sin(i)),69+2*i,4.9,false)
	for i: int in 12:
		_prop(3,-14+i*2.6,94+sin(i),4.2,false)


func _foothills(w: Dictionary) -> void:
	for row: Array in w.midyear.props:
		var part: AtlasTexture = AtlasTexture.new()
		part.atlas = MIDYEAR
		part.region = Rect2(row[1],row[2],row[3],row[4])
		part.filter_clip = true
		var base: Vector2 = VillageWalk.vec(w.places[row[0]].at)-Vector2(0,row[6])
		if row.size()>7:
			base.x += row[7]
		var picture: Sprite3D = _billboard(part,base,row[5])
		var shade: Sprite3D = _shadow(base,row[5]*0.95)
		_season[row[0]] = [picture,shade]
		occluders.append(picture)
		picture.hide()
		shade.hide()
	var parts: Array[AtlasTexture] = []
	for rect: Rect2 in FOREST:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = HUNT
		atlas.region = rect
		atlas.filter_clip = true
		parts.append(atlas)
	for a: Array in w.outskirts:
		var p: Vector2 = Vector2(a[1],a[2])
		occluders.append(_billboard(parts[int(a[0])],p,a[3]))
		_shadow(p,a[3]*1.15)
	boar = _billboard(parts[1],VillageWalk.vec(w.hunt.prey),2.15)
	boar.hide()
	_boar_shadow = _shadow(VillageWalk.vec(w.hunt.prey),2.35)
	_boar_shadow.hide()
	for i: int in 36:
		var x: float = -33.0+fmod(13.74*i,69.0)
		var z: float = 29.2+fmod(i*5.24,13.0)
		if absf(x)>25 or z>40 or (z<32 and absf(x)>4):
			_prop(0 if i%3 else 3,x,z,4.5+sin(i),false)
		_billboard(parts[3],Vector2(x,z+0.35),1.3+0.5*sin(i))


func _wall(w: Dictionary) -> void:
	var timber: ShaderMaterial = ShaderMaterial.new()
	timber.shader = preload("res://scenes/village/timber.gdshader")
	for row: Array in w.blocks:
		var length: float = row[2]
		for i: int in ceili(length/0.42):
			var x: float = row[0]+i*0.42
			var post: MeshInstance3D = MeshInstance3D.new()
			var beam: CylinderMesh = CylinderMesh.new()
			beam.radial_segments = 7
			beam.top_radius = 0.19
			beam.bottom_radius = 0.24
			beam.height = 2.2+0.18*sin(i*1.3)
			beam.material = timber
			post.mesh = beam
			post.position = at(Vector2(x,row[1]+0.7),beam.height*0.5)
			add_child(post)
			if i%4==0:
				_prop(4,x,row[1]+1.65,1.12+0.36*cos(i),false)
		for h: float in [0.52,1.59]:
			var rail: MeshInstance3D = MeshInstance3D.new()
			var bar: BoxMesh = BoxMesh.new()
			bar.size = Vector3(length,0.16,0.14)
			bar.material = timber
			rail.mesh = bar
			rail.position = at(Vector2(row[0]+length*0.5-0.18,row[1]+0.92),h)
			add_child(rail)


## 地表、建筑、山林、居民与主角。
func build(w: Dictionary) -> void:
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48,32,0)
	light.light_energy = 1.15
	add_child(light)
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.width = 96
	glow.height = 96
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(0.99,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	_shadows = glow
	_floor_mesh(w)
	_wilds()
	_wall(w)
	_foothills(w)
	stone_art.build(self,w)
	for a: Array in w.houses:
		var p: Vector2 = Vector2(a[1],a[2])
		var s: Sprite3D = _billboard(_piece(int(a[0]),true),p,a[3])
		occluders.append(s)
		_shadow(p,a[3]*1.3)
		for side: float in [-1.0,1.0]:
			for j: int in 3:
				_prop(5 if j == 1 else 4,p.x+side*(a[3]*0.48+j*0.35),p.y+0.07+j*0.24,0.63+0.2*sin(p.x+j),false)
	for a: Array in w.props:
		_prop(int(a[0]),a[1],a[2],a[3])
	for a: Array in w.targets:
		targets.append(_prop(10,a[0],a[1],1.85))
	var curtain: MeshInstance3D = MeshInstance3D.new()
	var img: QuadMesh = QuadMesh.new()
	img.size = Vector2(3.4,7.7)
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = preload("res://scenes/village/waterfall.gdshader")
	water.render_priority = -74
	img.material = water
	curtain.mesh = img
	curtain.rotation_degrees.x = ANGLE
	curtain.position = at(VillageWalk.vec(w.waterfall))+curtain.basis.y*3.62
	add_child(curtain)
	backlight = _billboard(_shadows,Vector2.ZERO,2.15)
	backlight.offset = Vector2.ZERO
	backlight.scale.y = 1.42
	backlight.modulate = Color(1.0,0.88,0.61,0.36)
	hero = _billboard(HERO,Vector2.ZERO,1.82)
	hero.name = "FangYuan"
	add_child(model)
	model.hide()
	rival = _prop(int(w.arena.figure),0,0,1.86,false)
	rival_shadow = _shadow(Vector2.ZERO,1.2)
	rival.hide()
	rival_shadow.hide()
	hero.hframes = 2
	hero.vframes = 2
	hero.pixel_size = 2.43/600.0
	hero.offset.y = 299.5
	hero.modulate = Color(1.10,1.06,1.02)
	var shadow: Sprite3D = _shadow(Vector2.ZERO,1.54)
	shadow.name = "Footfall"


## 根据实际移动量计步，角色进入建筑背面后降低遮挡物的不透明度。
func update_actor(v: VillageWalk, shift: Vector2, dt: float) -> void:
	stone_art.sync(self,v)
	hero.position = at(v.pos,0.045)
	model.position = hero.position
	if model.visible:
		model.pose(v.facing,shift.length(),dt,v.spar.active and v.spar.hurt>0)
	hero.render_priority = 110 if v.spar.active or v.target_index()>=0 else _order(v.pos.y) + 1
	backlight.position = hero.position+hero.basis.y*1.1
	backlight.render_priority = hero.render_priority-1
	$Footfall.position = at(v.pos,0.034)
	_row = (2 if v.facing.y < 0 else 0) if absf(v.facing.y)>absf(v.facing.x) else 1
	_left = _row == 1 and v.facing.x < 0
	_phase = fmod(_phase+shift.length()/0.37,4.0) if shift.length()>0.00005 else 0.0
	_frame = int(_phase)
	_casting = maxf(0,_casting-dt)
	var stride: bool = _frame%2==1 and _casting<=0
	hero.texture = WALK if stride else HERO
	hero.frame = 3 if _casting>0 or (stride and _row==1 and _frame==3) else _row
	hero.flip_h = _west if _casting>0 else (_left if _row==1 else _frame==3)
	# 两张图集逐帧对齐靴底，偏移以各格中心为原点。
	var feet: Vector2 = (WALK_FEET if stride else STILL_FEET)[hero.frame]
	hero.offset = Vector2(313.5-feet.x,feet.y-313.5)
	for id: String in _season:
		for item: Sprite3D in _season[id]:
			item.visible = not v.inside and v.revealed(id)
	boar.visible = not v.inside and v.hunt in [3,4,5]
	_boar_shadow.visible = boar.visible
	if boar.visible:
		var phase: String = v.rush.phase
		var spot: Vector2 = v.prey()
		var arc: float = 0.0
		if _throw_time>0 and v.hunt==5:
			_throw_time = maxf(0.0,_throw_time-dt)
			var t: float = 1.0-_throw_time/TOSS_TIME
			spot = _throw_from.lerp(spot,t)
			arc = 4.0*t*(1.0-t)
		boar.position = at(spot,0.04+arc*2.3)
		boar.render_priority = _order(spot.y)
		_boar_shadow.position = at(spot,0.045)
		if v.hunt!=5:
			boar.flip_h = v.rush.target.x>v.rush.origin.x if phase!="" else spot.x<v.pos.x
		var scale_y: float = 1.0+0.025*sin(Time.get_ticks_msec()*0.005)
		if phase=="warn":
			scale_y = 0.86
		elif phase=="rush":
			scale_y = 0.96+0.08*sin(v.rush.remaining*32)
		boar.scale.y = lerpf(0.5,1.0,minf(1.0,_throw_time*12)) if v.hunt==5 else scale_y
		boar.modulate = Color("ffbb93") if phase=="warn" else (Color("bf9380") if v.hunt==5 else Color.WHITE)
		if arc>0:
			boar.rotation.z = arc*signf(_throw_from.x-v.prey().x)*0.85
		else:
			boar.rotation.z = move_toward(boar.rotation.z,-0.25 if v.hunt==5 else 0.0,dt*2.0)
	for s: Sprite3D in occluders:
		var diff: Vector3 = s.position-hero.position
		var width: float = s.pixel_size*s.texture.get_width()
		var hides: bool = diff.z>0 and diff.z*0.7 < s.pixel_size*s.texture.get_height()+0.6 and absf(diff.x)<width*0.49
		s.modulate.a = move_toward(s.modulate.a,0.13 if hides else 1.0,dt*5.0)


func _process(_delta: float) -> void:
	var time: float = Time.get_ticks_msec()*0.001
	for s: Sprite3D in _foliage:
		if s.position.distance_squared_to(hero.position) < 240:
			s.rotation.z = 0.012*sin(1.6*time+s.position.x)


## 切磋双方保留真实地面坐标，蓄势和受击用不同色调提示。
func _sync_team(v: VillageWalk) -> void:
	var squad := v.forest.team
	if _allies.is_empty() and not squad.members.is_empty():
		for id: int in v.forest.cfg.squad.actors:
			_allies.append(_prop(id,0,0,1.78,false))
			_feet.append(_shadow(Vector2.ZERO,1.05))
	for i: int in range(_allies.size()):
		var actor: Sprite3D = _allies[i]
		actor.visible = not v.inside and i<squad.members.size()
		_feet[i].visible = actor.visible
		if not actor.visible:
			continue
		var p: Vector2 = squad.members[i]
		var delta_x: float = p.x-actor.position.x
		if absf(delta_x)>0.001:
			actor.flip_h = delta_x<0
		actor.position = at(p,0.04)
		_feet[i].position = at(p,0.02)
		actor.render_priority = 111 if p.y>v.pos.y else 109
		actor.modulate = Color("9feac9") if squad.actions[i]=="heal" else Color.WHITE
	if squad.engaged:
		var spot: Vector2 = v.point("tracks")
		boar.show()
		_boar_shadow.show()
		boar.position = at(spot,0.04)
		_boar_shadow.position = at(spot,0.045)
		boar.render_priority = _order(spot.y)
		boar.scale = Vector3.ONE*(1.24 if squad.holding else 1.55)
		boar.modulate = Color("ffc89b") if squad.ready() else Color.WHITE
	elif v.hunt==6:
		boar.hide()
		_boar_shadow.hide()


func sync_spar(v: VillageWalk) -> void:
	_sync_team(v)
	var fight: VillageSpar = v.spar
	rival.visible = fight.active
	rival_shadow.visible = fight.active
	hero.modulate = Color(1.10,1.06,1.02)
	if v.forest.shield>0:
		hero.modulate = Color(1.05,1.8,1.36)
	elif v.forest.stagger>0:
		hero.modulate = Color("ff957a")
	if not fight.active:
		return
	rival.position = at(fight.rival,0.04)
	rival_shadow.position = rival.position
	rival.render_priority = 111 if fight.rival.y>v.pos.y else 109
	rival.flip_h = fight.rival.x<v.pos.x
	rival.modulate = Color("ff9376") if fight.recoil>0 else Color.WHITE
	if fight.phase=="charge":
		rival.modulate = Color(1.0,1.45,1.9)
	if fight.hurt>0:
		hero.modulate = Color("ff947e")


## 近景与原画共用落点、战斗逻辑和碰撞范围。
func set_close_up(enabled: bool) -> void:
	model.visible = enabled
	hero.visible = not enabled
	backlight.visible = not enabled


## 施放月刃时切换画帧，近景则由肩肘带动手掌。
func release_blade(direction: Vector2) -> void:
	_casting = 0.24
	_west = direction.x < 0
	model.cast_blade()


## 近战出拳时前倾，落脚点仍由移动逻辑负责。
func punch(direction: Vector2) -> void:
	model.punch()
	var tween: Tween = create_tween()
	tween.tween_property(hero,"rotation:z",-direction.x*0.16,0.08)
	tween.tween_property(hero,"rotation:z",0.0,0.13)


## 击中后草茎闪动，断颈时靶子倒下，随后换上新靶。
func hit_target(index: int, broken: bool) -> void:
	var target: Sprite3D = targets[index]
	var tween: Tween = create_tween()
	tween.tween_interval(0.15)
	tween.tween_property(target,"modulate",Color(1.8,1.6,1.1),0.05)
	tween.tween_property(target,"modulate",Color.WHITE,0.14)
	if broken:
		tween.tween_property(target,"rotation:z",-1.3,0.20)
		tween.tween_interval(0.45)
		tween.tween_property(target,"rotation:z",0.0,0.16)


## 抛物线只改变画面位置。交互点与存档从出手时起使用已验过的落点。
func toss(origin: Vector2) -> void:
	_throw_from = origin
	_throw_time = TOSS_TIME


## 野猪受击闪白反馈（纯视觉）。
func flash_boar(strong: bool = false) -> void:
	if boar == null or not boar.visible:
		return
	var tw: Tween = create_tween()
	tw.tween_property(boar, "modulate", Color(2.4, 2.0, 1.6) if strong else Color(1.9, 1.7, 1.5), 0.05)
	tw.tween_property(boar, "modulate", Color.WHITE, 0.12)


## 角色受击或突破闪色反馈（纯视觉）。
func flash_hero(tint: Color = Color(2.0, 1.15, 1.0)) -> void:
	if hero == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(hero, "modulate", tint, 0.05)
	tw.tween_property(hero, "modulate", Color(1.10, 1.06, 1.02), 0.14)
