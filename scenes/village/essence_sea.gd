extends VillageGuAtlas
## 元海只读取行走状态，所有管理操作仍由养炼页处理。
const SEA_SHADER: Shader = preload("res://scenes/village/essence_sea.gdshader")
const SEA_PAGE: int = 6
const WATER: Array[String] = ["5d908a","34cba4","df6451","c7e0ef","f3bf59","ab78ef","7ad894","ed6968","fae6d9","ffbb4b"]
const DARK: Color = Color("05171de8")
var sea: ColorRect = ColorRect.new()
var sea_material: ShaderMaterial = ShaderMaterial.new()
var sea_detail: bool = false
var _clock: float = 0.0
var _sprites: Dictionary = {}


func _ready() -> void:
	super._ready()
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.show_behind_parent = true
	sea.material = sea_material
	sea_material.shader = SEA_SHADER
	sea.hide()
	add_child(sea)


func _process(delta: float) -> void:
	if visible and sea.visible:
		_clock += delta
		queue_redraw()


func _sea_key(key: String, rect: Rect2, label: String, selected: bool = false) -> void:
	_zones[key] = rect
	var hover: bool = rect.has_point((get_local_mouse_position()-_origin)/_scale)
	draw_rect(rect,Color("315754eb") if hover or selected else DARK)
	draw_rect(rect,GOLD if selected or hover else Color("cfa96d80"),false,1)
	_ink(label,rect.get_center().x,rect.get_center().y+6,18,GOLD if selected else PAPER)


func _sea_background(p: GuPractice) -> void:
	sea.position = _origin
	sea.size = PAGE*_scale
	var opened: bool = v.step>=v.world.abilities.aperture
	var ratio: float = clampf((v.power+v.middle)/v.rules.capacity,0,1)
	sea_material.set_shader_parameter("fill",ratio)
	sea_material.set_shader_parameter("purified",v.middle/v.rules.capacity)
	sea_material.set_shader_parameter("tint",Color(WATER[p.rank if opened else 0]))
	sea_material.set_shader_parameter("awakened",float(opened))
	for i: int in 88:
		var pos: Vector2 = Vector2(fposmod(i*571.1+8*sin(i+_clock),1280),595-fposmod(i*187.7+_clock*(6+i%9),526))
		var glow: Color = Color(GOLD,0.32+0.28*sin(i+_clock*1.85))
		draw_circle(pos,1.1+i%3*0.45,glow)
		draw_circle(pos,4.0,Color(glow,glow.a*0.14))
	_ink("元  海" if opened else "空  窍",640,76,43,PAPER,true)
	_ink(p.realm()+"   ·   "+p.book.essence[p.rank] if opened else p.book.essence[0],640,109,19,GOLD)
	var wall_ratio: float = float(p.wall)/maxi(1,p.wall_target())
	sea_material.set_shader_parameter("wall_stage",float(p.stage if opened and p.rank<p.b.immortal else 0))
	sea_material.set_shader_parameter("stress",wall_ratio if p.crystal() else 0.0)
	if opened and p.rank<p.b.immortal:
		var label: String = p.ui.wall_lock if p.stone else p.book.walls[p.stage]
		if p.wall_target()>0:
			label = p.ui.wall_note % [label,p.wall,p.wall_target()]
		_ink(label,640,136,17,PAPER)
		draw_rect(Rect2(542,144,196,3),DARK)
		draw_rect(Rect2(542,144,196*wall_ratio,3),GOLD)
		_ink(p.ui.wall_rate % int(v.recovery_rate()),1087,163,15,PAPER)
	for sign_x: int in [-1,1]:
		var q: Vector2 = Vector2(640+sign_x*94,60)
		draw_line(q,q+Vector2(sign_x*99,0),Color(GOLD,0.56),1)
		draw_circle(q,3.2,GOLD)
	_sea_key("switch",Rect2(36,34,124,40),p.ui.back)
	_sea_key("close",Rect2(1114,34,130,40),_ui.back)
	draw_rect(Rect2(0,601,1280,119),DARK)
	draw_line(Vector2(0,601),Vector2(1280,601),Color(GOLD,0.65))
	for i: int in p.ui.tabs.size():
		_sea_key("tab"+str(i),Rect2(36+i*119,653,108,43),p.ui.tabs[i],i==1)
	_ink(p.ui.stock % [p.day,p.money],1070,629,16,PAPER)
	_sea_key("day",Rect2(868,653,175,43),p.ui.day)
	_sea_key("field",Rect2(1054,653,190,43),p.ui.field)
	var legend: String = "真元  %s / %s    ·    提纯  %s" % [snappedf(v.power+v.middle,0.1),v.rules.capacity,snappedf(v.middle,0.1)]
	if p.rank>=p.b.immortal:
		legend += "    ·    仙元 %d" % p.beads
	_ink(legend,224,630,17,PAPER)
	draw_rect(Rect2(36,639,376,3),Color("385457"))
	draw_rect(Rect2(36,639,376*ratio,3),Color(WATER[p.rank]))
	draw_rect(Rect2(36,639,376*v.middle/v.rules.capacity,3),GOLD)


# 首两格按用户图版原始像素描边，避开酒盏和题签。其余图版以柔边灵光包裹。
func _spirit(card: Dictionary) -> Texture2D:
	if _sprites.has(card.id):
		return _sprites[card.id]
	var source: Texture2D = load(card.source)
	if card.plate==0:
		_sprites[card.id] = source
		return source
	var area: Rect2i = Rect2i(card.region)
	var edge: PackedVector2Array = []
	if card.plate==1 and card.row==1 and card.column==1:
		area = Rect2i(110,105,109,64)
		edge = PackedVector2Array([Vector2(112,128),Vector2(116,116),Vector2(124,109),Vector2(139,106),Vector2(154,111),Vector2(169,122),Vector2(176,126),Vector2(191,128),Vector2(205,131),Vector2(213,138),Vector2(217,152),Vector2(212,158),Vector2(199,160),Vector2(191,165),Vector2(184,162),Vector2(174,167),Vector2(157,163),Vector2(145,153),Vector2(136,153),Vector2(135,149),Vector2(123,146),Vector2(123,142),Vector2(113,136)])
	elif card.plate==1 and card.row==1 and card.column==2:
		area = Rect2i(315,87,90,94)
		edge = PackedVector2Array([Vector2(316,128),Vector2(326,139),Vector2(340,144),Vector2(355,140),Vector2(365,130),Vector2(368,117),Vector2(366,105),Vector2(358,96),Vector2(346,88),Vector2(362,90),Vector2(377,99),Vector2(387,114),Vector2(387,133),Vector2(380,148),Vector2(387,146),Vector2(404,171),Vector2(397,169),Vector2(385,151),Vector2(376,156),Vector2(386,179),Vector2(380,177),Vector2(372,157),Vector2(358,162),Vector2(350,180),Vector2(345,180),Vector2(353,162),Vector2(334,159),Vector2(326,173),Vector2(317,173),Vector2(325,169),Vector2(330,156),Vector2(319,144)])
	else:
		var trim: int = roundi(area.size.x*.17)
		area.position += Vector2i(trim,3)
		area.size -= Vector2i(trim+4,6)
	var sheet: Image = source.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	var image: Image = sheet.get_region(area)

	image.convert(Image.FORMAT_RGBA8)
	var extent: Vector2 = Vector2(area.size)
	for y: int in area.size.y:
		for x: int in area.size.x:
			var point: Vector2 = Vector2(x+0.5,y+0.5)
			var pixel: Color = image.get_pixel(x,y)
			if not edge.is_empty():
				if not Geometry2D.is_point_in_polygon(point+Vector2(area.position),edge):
					pixel.a = 0
			else:
				var r: float = (point/extent-Vector2(0.5,0.5)).length()
				var paper: float = pixel.v*maxf(0,1.-absf(pixel.h-.115)*9.)
				pixel.a *= (1.-smoothstep(.34,.51,r))*(1.-.91*smoothstep(.63,.88,paper))
			image.set_pixel(x,y,pixel)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	_sprites[card.id] = ImageTexture.create_from_image(image)
	return _sprites[card.id]


func _float_gu(p: GuPractice, art: Dictionary, id: String, idx: int, n: int) -> void:
	var i: int = idx%SEA_PAGE
	var cols: int = n if n<4 else ceili(n/2.0)
	var lower: bool = i>=cols
	var count: int = n-cols if lower else cols
	var gap: float = minf(410,1050.0/count)
	var surface: float = 1.0-clampf((v.power+v.middle)/v.rules.capacity,0,1)
	var point: Vector2 = Vector2(640+(i%cols-(count-1)*.5)*gap,317+surface*74 if n<4 else (447 if lower else 234))
	var phase: float = _clock*1.48+i*2.5
	var pos: Vector2 = point+Vector2(6*sin(phase*.6),9*cos(phase))
	var item: Dictionary = p.items[id]
	var owned: Dictionary = p.bag[id]
	var ready: bool = p.count(id)>0
	var color: Color = GOLD if ready else Color("a9cddd")
	var area: Rect2 = Rect2(pos-Vector2(111,82),Vector2(222,183))
	_zones["row"+str(idx)] = area
	var hover: bool = area.has_point((get_local_mouse_position()-_origin)/_scale)
	var radius: float = (84.0 if n<=3 else 58.0)*(1.1 if hover else 1.)
	var base: Vector2 = point+Vector2(0,radius*.97+9)
	for k: int in 24:
		draw_circle(pos,radius*(1.46-.047*k),Color(color,.012))
	for k: int in 3:
		var wave: float = fposmod(_clock*.42+k/3.,1.)
		var ring: PackedVector2Array = []
		for j: int in 65:
			var angle: float = TAU*j/64.
			ring.append(base+Vector2(cos(angle),.178*sin(angle))*(.43+wave)*radius)
		draw_polyline(ring,Color(color,.86*(1.-wave)),1.6,true)
	if art.has(id):
		var tex: Texture2D = _spirit(art[id])
		var size_px: Vector2 = tex.get_size()
		size_px *= minf(radius*2.2/size_px.x,radius*1.66/size_px.y)
		if n<=3 or lower:
			var reflected: Vector2 = Vector2(size_px.x,size_px.y*.56)
			draw_texture_rect(tex,Rect2(Vector2(pos.x-size_px.x*.5,base.y+4),Vector2(reflected.x,-reflected.y)),false,Color(.75,.94,.94,.19))
		draw_texture_rect(tex,Rect2(pos-size_px*.5,size_px),false,Color.WHITE if ready else Color(.76,.87,1.,.72))
	else:
		draw_circle(pos,radius*.69,DARK)
		draw_arc(pos,radius*.69,0,TAU,64,color,2,true)
		_ink(item.name.left(1),pos.x,pos.y+16,48,PAPER,true)
	var state: String = "封存" if p.frozen.has(id) else ("断粮" if owned.food<=0 else ("未炼" if owned.bound==0 else ""))
	var total: int = owned.bound+owned.raw
	var label: String = item.name+(" ×%d" % total if total>1 else "")+(" · "+state if state!="" else "")
	var width: float = maxf(116,_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+34)
	var tag: Rect2 = Rect2(base.x-width*.5,base.y+13,width,34)
	_zones["row"+str(idx)] = area.merge(tag)
	draw_rect(tag,DARK)
	draw_rect(tag,color if hover else Color(color,.54),false,1)
	_ink(label,base.x,base.y+37,20,color,true)
