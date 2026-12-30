class_name VillageGuAtlas
extends Control
## 读图时拦截山寨操作，只在明确点击寻路后把目的地交还场景。
signal closed
signal navigate(id: String)

const CAPACITY: int = 12
const PAGE: Vector2 = Vector2(1280,720)
const JADE: Color = Color("1a433b")
const INK: Color = Color("372b20")
const GOLD: Color = Color("dfbc79")
const PAPER: Color = Color("f6e8c9")
const EDGE: Color = Color("ad8750")
const RED: Color = Color("913e2b")
var v: VillageWalk
var catalog: GuAtlas = GuAtlas.new()
var search: LineEdit = LineEdit.new()
var rank: int = 1
var page: int = 0
var picked: int = 0
var cards: Array[Dictionary] = []
var enlarged: bool = false
var _ui: Dictionary
var _font: SystemFont = SystemFont.new()
var _zones: Dictionary = {}
var _cache: Dictionary = {}
var _destination: String = ""
var _origin: Vector2
var _scale: float = 1.0


func _ready() -> void:
	hide()
	_ui = catalog.data.ui
	_font.font_names = PackedStringArray(["KaiTi","STKaiti","Kaiti SC","FangSong","SimSun"])
	add_child(search)
	search.placeholder_text = _ui.search
	search.clear_button_enabled = true
	search.max_length = 24
	search.add_theme_font_size_override("font_size",18)
	search.add_theme_color_override("font_color",PAPER)
	search.add_theme_color_override("font_placeholder_color",Color("eadbbd"))
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("10332d")
	box.border_color = EDGE
	box.set_border_width_all(1)
	box.content_margin_left = 13
	box.content_margin_right = 9
	search.add_theme_stylebox_override("normal",box)
	search.text_changed.connect(_filter)
	search.text_submitted.connect(func(_term: String) -> void: search.release_focus())
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_scale = minf(size.x/PAGE.x,size.y/PAGE.y)
	_origin = (size-PAGE*_scale)/2
	search.scale = Vector2.ONE*_scale
	search.position = _origin+Vector2(797,34)*_scale
	search.size = Vector2(285,40)
	queue_redraw()


## 首次打开才解析图版，重复打开保留上一次阅读位置。
func open() -> void:
	if catalog.entries.is_empty():
		if not catalog.build(v.world.places):
			return
		_filter("")
	_zoom(false)
	show()
	AudioManager.play("page_flip")
	queue_redraw()


func _filter(term: String) -> void:
	cards = catalog.lookup(rank,term)
	_turn(0)


func _turn(to: int) -> void:
	var prev_page: int = page
	page = clampi(to,0,maxi(0,ceili(float(cards.size())/CAPACITY)-1))
	picked = page*CAPACITY
	if visible and page != prev_page:
		AudioManager.play("page_flip")
	queue_redraw()


func _zoom(value: bool) -> void:
	enlarged = value
	search.visible = not value
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if search.has_focus() and event.keycode!=KEY_ESCAPE:
		return
	match event.keycode:
		KEY_G, KEY_ESCAPE:
			if enlarged:
				_zoom(false)
			else:
				search.release_focus()
				closed.emit()
		KEY_LEFT, KEY_RIGHT:
			if not enlarged:
				_turn(page+(-1 if event.keycode==KEY_LEFT else 1))
		_: return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		queue_redraw()
	if not event is InputEventMouseButton or not event.pressed:
		return
	accept_event()
	search.release_focus()
	if enlarged:
		if event.button_index==MOUSE_BUTTON_LEFT:
			_zoom(false)
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: _turn(page-1)
		MOUSE_BUTTON_WHEEL_DOWN: _turn(page+1)
		MOUSE_BUTTON_LEFT:
			var point: Vector2 = (event.position-_origin)/_scale
			for key: String in _zones:
				if _zones[key].has_point(point):
					_activate(key)
					return


func _activate(key: String) -> void:
	match key:
		"close": closed.emit()
		"prev": _turn(page-1)
		"next": _turn(page+1)
		"detail": _zoom(true)
		"go":
			closed.emit()
			navigate.emit(_destination)
		_:
			if key.begins_with("rank_"):
				rank = key.trim_prefix("rank_").to_int()
				search.text = ""
				_filter("")
			elif key.begins_with("card_"):
				var index: int = key.trim_prefix("card_").to_int()
				if index<cards.size():
					picked = index
					queue_redraw()


func _ink(value: String, x: float, y: float, px: int, color: Color = INK, brush: bool = false) -> void:
	var font: Font = _font if brush else ThemeDB.fallback_font
	var w: float = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,Vector2(x-w/2,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


func _button(key: String, r: Rect2, label: String, active: bool = false, enabled: bool = true) -> void:
	if enabled:
		_zones[key] = r
	var hover: bool = enabled and r.has_point((get_local_mouse_position()-_origin)/_scale)
	draw_rect(r,JADE if active else (Color("ffeeca") if hover else Color("ebd6ac")))
	draw_rect(r,GOLD if active else EDGE,false,1.0)
	var center: Vector2 = r.get_center()
	var px: int = 19
	var font: Font = ThemeDB.fallback_font
	while px>12 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-10:
		px -= 1
	_ink(label,center.x,center.y+px*0.36,px,GOLD if active else (INK if enabled else EDGE))


func _picture(card: Dictionary, bounds: Rect2) -> void:
	if not _cache.has(card.id):
		var source: Texture2D = load(card.source)
		if card.plate==0:
			_cache[card.id] = source
		else:
			var section: AtlasTexture = AtlasTexture.new()
			section.atlas = source
			section.region = card.region
			section.filter_clip = true
			_cache[card.id] = section
	var texture: Texture2D = _cache[card.id]
	var extent: Vector2 = texture.get_size()
	extent *= minf(bounds.size.x/extent.x,bounds.size.y/extent.y)
	var area: Rect2 = Rect2(bounds.get_center()-extent/2,extent)
	draw_texture_rect(texture,area,false)
	draw_rect(area,Color("8a633c75"),false,1)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("071713db"))
	draw_set_transform(_origin,0,Vector2.ONE*_scale)
	_zones.clear()
	draw_rect(Rect2(19,13,1242,694),JADE)
	draw_rect(Rect2(23,17,1234,686),GOLD,false,1)
	draw_rect(Rect2(31,89,1218,606),PAPER)
	_ink(_ui.title,144,67,37,PAPER,true)
	draw_line(Vector2(247,37),Vector2(247,70),EDGE,1)
	_ink(_ui.total % catalog.entries.size(),333,61,18,GOLD)
	_ink(_ui.ref,657,61,16,PAPER)
	_button("close",Rect2(1105,34,124,40),_ui.back,true)
	for i: int in _ui.sections.size():
		var n: int = (i+1)%_ui.sections.size()
		_button("rank_"+str(n),Rect2(50+i*108,105,99,41),_ui.sections[n],rank==n and search.text.strip_edges().is_empty())
	if cards.is_empty():
		_ink(_ui.blank,640,420,25,INK,true)
		return
	var first: int = page*CAPACITY
	for i: int in mini(CAPACITY,cards.size()-first):
		var card: Dictionary = cards[first+i]
		var r: Rect2 = Rect2(50+(i%4)*204,164+floori(i/4.0)*152,193,140)
		_zones["card_"+str(first+i)] = r
		var selected: bool = picked==first+i
		var hover: bool = r.has_point((get_local_mouse_position()-_origin)/_scale)
		draw_rect(r,Color("ead5aa"))
		_picture(card,Rect2(r.position+Vector2(4,4),Vector2(185,100)))
		draw_rect(Rect2(r.position+Vector2(0,107),Vector2(193,33)),JADE if selected else Color("f4e3c0"))
		draw_rect(r,JADE if selected else (RED if hover else EDGE),false,3 if selected else 1)
		_ink(card.title,r.get_center().x,r.position.y+130,19,PAPER if selected else INK,true)
	var pages: int = ceili(float(cards.size())/CAPACITY)
	_ink(_ui.results % cards.size(),118,658,17,RED)
	_button("prev",Rect2(239,631,108,40),_ui.prev,false,page>0)
	_ink(_ui.page % [page+1,pages],418,658,20)
	_button("next",Rect2(490,631,108,40),_ui.next,false,page+1<pages)
	_ink(_ui.hint,740,658,16)
	_detail(cards[picked])
	if enlarged:
		draw_rect(Rect2(0,0,1280,720),Color("081712f5"))
		_picture(cards[picked],Rect2(72,45,1136,570))
		_ink(cards[picked].title,640,657,30,GOLD,true)
		_ink(_ui.shrink,640,688,16,PAPER)


func _detail(card: Dictionary) -> void:
	var clue: Dictionary = catalog.clue(card.title,v.step)
	draw_rect(Rect2(878,164,351,510),Color("fff2d5"))
	draw_rect(Rect2(878,164,351,510),EDGE,false,2)
	draw_rect(Rect2(883,169,341,500),EDGE,false,1)
	_ink(_ui.sections[card.rank]+"   ·   "+(_ui.view if clue.is_empty() else _ui.local),1054,202,18,RED)
	_ink(card.title,1054,245,34,INK,true)
	var frame: Rect2 = Rect2(898,260,311,187)
	_picture(card,frame)
	_zones["detail"] = frame
	_ink(_ui.zoom,1054,468,15,RED)
	draw_line(Vector2(904,483),Vector2(1203,483),EDGE)
	var source: String = _ui.extra if card.plate==0 else _ui.source % [card.plate,card.row,card.column]
	_ink(source,1054,509,16,JADE)
	var note: String = catalog.data.notes.get(card.title,_ui.note)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(906,540),note,HORIZONTAL_ALIGNMENT_LEFT,298,17,4,INK)
	if not clue.is_empty():
		_destination = clue.place if v.local(clue.place) else (v.world.exit if v.inside else v.world.gate)
		_ink(clue.status,949,639,17,RED)
		_button("go",Rect2(998,611,207,44),_ui.route % v.world.places[_destination].name,true)
