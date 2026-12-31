extends Node3D
## 山腰村落入口，键盘、点击和摇杆共用同一个行走状态。
const Opening = preload("res://scenes/village/opening.gd")
var opening: Opening
var _replaying: bool = false
const CompoundFX = preload("res://scenes/village/compound_fx.gd")
const SAVE: String = "user://guyue_walk_v1.json"
@export var persist: bool = true
## 临时走查可以显式开启开篇，不必启用存档写入。
var play_opening: bool = false
var v: VillageWalk = VillageWalk.new()
var art: VillageArt = VillageArt.new()
var hud: VillageHud = VillageHud.new()
var book: PracticeBook = PracticeBook.new()
var cam: Camera3D = Camera3D.new()
var stick: TouchJoystick = TouchJoystick.new()
var _cooldown: float = 0.0
var _save_time: float = 0.0
var _dirty: bool = false
const FiveMap = preload("res://scenes/village/five_map.gd")
var atlas: FiveMap = FiveMap.new()
var _outbound: bool = false
var sky_tint: ColorRect = ColorRect.new()
const SouthStage = preload("res://scenes/village/south_stage.gd")
var excursion: SouthStage
var _zoom: float = 16.6
var _wide: float = 16.6
var _entrance_time: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() != "headless" and OS.has_feature("pc") and not Engine.is_embedded_in_editor():
		var win: Window = get_window()
		var area: Rect2i = DisplayServer.screen_get_usable_rect(win.current_screen)
		if win.mode == Window.MODE_WINDOWED and not area.encloses(Rect2i(win.position,win.size)):
			win.size = win.size.min((area.size-Vector2i(32,80)).max(Vector2i(640,360)))
			win.position = area.position+(area.size-win.size)/2
	if persist and FileAccess.file_exists(SAVE):
		if not v.migrate_save(JSON.parse_string(FileAccess.get_file_as_string(SAVE))):
			persist = false
			hud.say(v.world.ui.save_broken)
	add_child(sky_tint)
	sky_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky()
	add_child(art)
	art.build(v.world)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.rotation_degrees.x = VillageArt.ANGLE
	cam.size = _zoom
	cam.current = true
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	hud.cam = cam
	hud.v = v
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.revisit.connect(_revisit)
	hud.map_toggle.connect(_map)
	hud.atlas_toggle.connect(_atlas)
	hud.use.connect(_interact)
	hud.blade.connect(_attack)
	hud.action.connect(_action)
	hud.navigate.connect(_go)
	hud.scene_requested.connect(_switch_scene)
	layer.add_child(stick)
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.offset_left = 18
	stick.offset_top = -174
	stick.offset_right = 164
	stick.offset_bottom = -28
	stick.visible = DisplayServer.is_touchscreen_available()
	book.v = v
	layer.add_child(book)
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book.closed.connect(_atlas)
	book.navigate.connect(_go)
	book.changed.connect(_save)
	hud.practice_toggle.connect(_practice)
	hud.invoke.connect(_invoke)
	atlas.hide()
	layer.add_child(atlas)
	atlas.depart.connect(_depart)
	atlas.close_map.connect(_close_regions)
	atlas.checkpoint.connect(_save)
	atlas.south = v.south
	atlas.walk = v
	atlas.explore.connect(_enter_south)
	get_viewport().size_changed.connect(atlas.fit)
	hud.regions_requested.connect(_regions)
	if v.roads.at!="home":
		_regions()
	art.update_actor(v,Vector2.ZERO,1.0)
	cam.position = _camera_at()
	play_opening = play_opening or persist
	if play_opening and v.step==0 and v.opening_chapter<=3 and v.roads.at=="home":
		_begin_opening(v.opening_chapter,false)


func _revisit(index: int) -> void:
	hud.folio = 0
	_begin_opening(index,true)


func _begin_opening(index: int, replay: bool) -> void:
	if is_instance_valid(opening):
		opening.set_process_input(false)
		opening.set_process(false)
		opening.hide()
		opening.queue_free()
	_replaying = replay
	stick.reset()
	stick.hide()
	hud.hide()
	opening = Opening.new()
	opening.setup(index,v,art)
	hud.get_parent().add_child(opening)
	opening.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if index>=7:
		opening.finished.connect(_close_lesson.bind(true))
		opening.leave.connect(_close_lesson.bind(false))
		return
	opening.finished.connect(_opening_next)
	opening.leave.connect(_opening_end)


func _close_lesson(won: bool) -> void:
	var index: int = opening.chapter
	_reset_overlay()
	_replaying = false
	hud.show()
	stick.visible = DisplayServer.is_touchscreen_available()
	var story := v.forest.volume
	if won and int(story.current().get("n",0))==index and v.nearest()==story.current().id:
		hud.say(story._finish(v))
		_save()


func _opening_next() -> void:
	var index: int = opening.chapter+1
	if index==6 and not _replaying:
		v.opening_chapter = 6
		_save()
		_begin_opening(6,false)
		return
	if index>3 or _replaying:
		_opening_end()
		return
	v.opening_chapter = index
	_save()
	_begin_opening(index,false)


func _reset_overlay() -> void:
	opening.set_process_input(false)
	opening.set_process(false)
	opening.hide()
	opening.queue_free()
	opening = null


func _opening_end() -> void:
	var ritual: bool = not _replaying and opening.chapter>=4
	_reset_overlay()
	if not _replaying:
		v.opening_chapter = 4
		if ritual:
			_apply_interaction()
		else:
			_save()
	_replaying = false
	hud.show()
	stick.visible = DisplayServer.is_touchscreen_available()


func _camera_at() -> Vector3:
	return VillageArt.at(v.pos) + cam.basis.z*46.0 + cam.basis.y*cam.size*0.19


func _keyboard() -> Vector2:
	var x: float = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var z: float = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x,z).limit_length()


func _sky() -> void:
	if v.south.era()<3 and not v.inside and v.forest.volume.recall==0:
		match v.forest.volume.chapter:
			194,197,198:
				sky_tint.color = Color("a50e2330")
				return
			195,196,199,200:
				sky_tint.color = Color("9eeaff47")
				return
	match v.south.era():
		3: sky_tint.color = Color("64488422")
		4: sky_tint.color = Color("1a225d4a")
		_: sky_tint.color = Color.TRANSPARENT


func _regions() -> void:
	_sky()
	if _outbound:
		v.trail.clear()
	_outbound = false
	if hud.expanded:
		_map()
	stick.reset()
	stick.hide()
	hud.hide()
	v.roads.rank = v.practice.rank
	v.roads.sovereign = v.practice.sovereign
	v.roads.era = v.south.era()
	atlas.open(v.roads)


func _close_regions() -> void:
	atlas.hide()
	hud.show()
	stick.visible = DisplayServer.is_touchscreen_available()


func _depart() -> void:
	if v.inside or v.spar.active:
		atlas._notice = v.roads.data.ui.unlock
		atlas.queue_redraw()
		return
	if v.roads.at!="home" or v.nearest()=="gate":
		v.trail.clear()
		atlas.start()
		return
	if not v.route(v.point("gate")):
		atlas._notice = hud.ui.blocked
		atlas.queue_redraw()
		return
	_close_regions()
	_outbound = true
	hud.say(v.roads.data.ui.gate)


func _enter_south() -> void:
	var id: String = atlas.layer_id if atlas.layer_id!="" else v.roads.at
	if atlas.layer_id!="" and v.south.layers.sites[id].gate!=v.roads.at:
		return
	if excursion!=null or atlas.running or v.roads.at!=atlas.selected or not v.south.enter(id):
		return
	atlas.hide()
	art.hide()
	stick.reset()
	stick.visible = DisplayServer.is_touchscreen_available()
	excursion = SouthStage.new()
	add_child(excursion)
	excursion.leave.connect(_leave_south)
	excursion.changed.connect(_save)
	excursion.begin(v,art,cam)
	_dirty = true


func _leave_south(target: String="") -> void:
	_save()
	excursion.queue_free()
	excursion = null
	art.show()
	cam.size = _zoom
	cam.position = _camera_at()
	_regions()
	atlas._sheet(v.south.region)
	if v.south.layers.sites.has(target):
		atlas.select_layer(target)
	elif target!="":
		atlas.choose(target)
	elif v.south.layers.sites.has(v.south.site) and v.south.available(v.south.site):
		atlas.select_layer(v.south.site)


func _input(event: InputEvent) -> void:
	if opening!=null:
		return
	if is_instance_valid(hud) and hud.folio>0:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_LEFT: hud.turn_page(-1)
				KEY_RIGHT: hud.turn_page(1)
				KEY_UP: hud.turn_page(-10)
				KEY_DOWN: hud.turn_page(10)
				KEY_ESCAPE, KEY_B: hud.turn_page(0)
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT:
				hud.click(event.position)
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				hud.turn_page(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		get_viewport().set_input_as_handled()
		return
	if excursion!=null:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
			_leave_south()
			get_viewport().set_input_as_handled()
		return
	if atlas.visible:
		atlas.handle(event)
		get_viewport().set_input_as_handled()
	elif not book.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		_regions()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if opening!=null:
		return
	if hud.folio>0 or atlas.visible or hud.expanded or book.visible:
		return
	var dt: float = minf(delta,0.08)
	_cooldown = maxf(0,_cooldown-dt)
	_entrance_time = maxf(0,_entrance_time-dt)
	var input: Vector2 = stick.output_vector if stick.visible and not stick.output_vector.is_zero_approx() else _keyboard()
	var speed: float = v.rules.speed * (v.rules.sprint if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	if excursion!=null:
		excursion.tick(input,dt*speed,dt)
		return
	if _outbound and (not input.is_zero_approx() or v.trail.is_empty()):
		_outbound = false
	var shift: Vector2 = v.move(input,dt*speed)
	if _outbound and v.trail.is_empty():
		_outbound = false
		if v.nearest()=="gate" and not v.spar.active:
			stick.hide()
			hud.hide()
			atlas.show()
			atlas.start()
		else:
			hud.say(hud.ui.blocked)
	if not shift.is_zero_approx():
		_dirty = true
	var before: float = v.power
	var shots: int = v.spar.blades
	var old_chapter: int = v.forest.volume.chapter
	var result: String = v.advance(dt)
	if old_chapter!=v.forest.volume.chapter:
		_save()
	if v.in_forest() and result!="":
		_dirty = true
	art.update_actor(v,shift,dt)
	if shots!=v.spar.blades:
		_blade(v.spar.origin,v.spar.end,false)
	art.sync_spar(v)
	if not result.is_empty():
		_result(result)
	if not is_equal_approx(before,v.power) or v.step>=v.world.abilities.blade and _save_time>15:
		_dirty = true
	cam.size = lerpf(cam.size,_zoom,1-exp(-9.5*dt))
	cam.position = cam.position.lerp(_camera_at(),1-exp(-12.0*dt))
	var id: String = v.nearest()
	if id!="" and not v.seen.has(id):
		v.seen.append(id)
		_dirty = true
	_save_time += dt
	if _dirty and _save_time>1.0:
		_save()


func _unhandled_input(event: InputEvent) -> void:
	if opening!=null:
		return
	if excursion!=null:
		excursion.handle(event)
		return
	if atlas.visible or book.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _outbound and event.keycode in [KEY_ESCAPE,KEY_M,KEY_E,KEY_G,KEY_H]:
			_outbound = false
			v.trail.clear()
		if event.keycode==KEY_M or (event.keycode==KEY_ESCAPE and hud.expanded):
			_map()
		elif not hud.expanded:
			match event.keycode:
				KEY_F7, KEY_V:
					if art.model.visible:
						_zoom = _wide
					else:
						_wide = _zoom
						_zoom = 8.6
					art.set_close_up(not art.model.visible)
				KEY_F11:
					var win: Window = get_window()
					win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
				KEY_B:
					if not v.spar.active and not v.forest.volume.running:
						hud.turn_page(0)
				KEY_G: _atlas()
				KEY_H: _practice()
				KEY_1: _invoke(0)
				KEY_2: _invoke(1)
				KEY_3: _invoke(2)
				KEY_4: _invoke(3)
				KEY_E, KEY_ENTER: _interact()
				KEY_SPACE: _attack()
				KEY_Q: _action("brew")
				KEY_R: _action("stone")
				KEY_T: _action("rest")
				KEY_F: _action("spar")
				KEY_J: _action("punch")
				KEY_ESCAPE: v.trail.clear()
				_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: _click(event.position)
			MOUSE_BUTTON_RIGHT:
				if v.spar.active and not hud.expanded and _cooldown<=0:
					_duel(false,_aim_direction(event.position))
				else:
					v.trail.clear()
			MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(7.2,_zoom-1.4)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(24.0,_zoom+1.4)


func _click(pixel: Vector2) -> void:
	if _outbound:
		_outbound = false
		v.trail.clear()
	if hud.click(pixel):
		return
	var point: Variant = Plane(Vector3(0,1,VillageArt.SLOPE).normalized(),0).intersects_ray(cam.project_ray_origin(pixel),cam.project_ray_normal(pixel))
	if point != null:
		var dest: Vector2 = Vector2(point.x,point.z)
		if not v.route(dest):
			hud.say(hud.ui.blocked)


func _atlas() -> void:
	if book.visible:
		if book.mode:
			book.toggle_practice()
		book.hide()
	else:
		book.open()
	stick.reset()
	stick.visible = DisplayServer.is_touchscreen_available() and not book.visible


func _practice() -> void:
	if not book.visible:
		_atlas()
	if book.visible:
		book.toggle_practice(true)


func _result(result: String) -> void:
	if result=="win":
		hud.say(v.forest.finish_final(v) if v.spar.final_exam else v.practice.reward())
		_save()
	elif v.spar.final_exam and result in ["lose","leave"]:
		hud.say(v.forest.cfg.ui.retry)
	elif result!="":
		hud.say(v.world.combat.get(result,result))


func _invoke(slot: int) -> void:
	var sealing: bool = v.spar.active and slot==3 and v.spar.loot.pending!=""
	if (_cooldown>0 and not sealing) or book.visible or hud.expanded:
		return
	if v.hunting() and slot>=0 and slot==v.light_slot():
		_hunt_attack(true)
		return
	if not v.spar.active:
		hud.say(v.explore(slot))
		_cooldown = v.practice.b.cooldown
		_save()
		return
	v.trail.clear()
	var result: String = v.spar.invoke(v,slot)
	if v.spar.effect=="sealed":
		_save()
	elif v.spar.effect!="":
		_cooldown = v.practice.b.combo_delay if slot==3 else v.practice.b.cooldown
		var fx: String = v.practice.book.moves[v.practice.move].get("fx","") if slot==3 else ""
		if slot==3 and v.spar.effect=="drain" and v.practice.book.moves[v.practice.move].get("yama",false):
			fx = "palm"
		if fx!="" and v.spar.effect!="miss":
			art.release_blade(v.pos.direction_to(v.spar.rival))
			var visual: Node2D = CompoundFX.new(cam,v.pos,v.spar.rival,fx)
			hud.get_parent().add_child(visual)
			hud.get_parent().move_child(visual,hud.get_index())
		elif v.spar.effect in ["miss","moon","moonpower","arc","far","bleed","frost","burn","burst","drain"]:
			var to: Vector2 = v.spar.rival if v.spar.effect!="miss" else v.pos+v.facing*v.rules.range
			_blade(v.pos,to,slot==3,0.0,v.spar.effect)
		_save()
	_result(result)
	art.sync_spar(v)


func _map() -> void:
	hud.expanded = not hud.expanded
	stick.reset()
	stick.visible = DisplayServer.is_touchscreen_available() and not hud.expanded


func _go(id: String) -> void:
	if hud.expanded:
		_map()
	if not v.revealed(id) or not v.local(id) or not v.route(v.point(id)):
		hud.say(hud.ui.blocked)


func _interact() -> void:
	if opening!=null or hud.expanded or _entrance_time>0 or v.spar.active:
		return
	var story := v.forest.volume
	if story.running:
		return
	var index := int(story.current().get("n",0))
	var memory: bool = story.recall in range(24,60) and not v.inside
	var mainline: bool = index in range(7,200) and v.forest.task(v).get("key","")=="volume"
	if (memory or mainline) and story.task(v).get("id","")==v.nearest() and v.nearest()!="" and v.destination()==v.nearest():
		v.trail.clear()
		_begin_opening(index,memory)
		return
	if v.forest.volume.departed() and not v.inside and v.nearest()=="gate":
		_regions()
		return
	if v.passed() and v.nearest()=="patrol" and v.spar.begin(v.world.patrol,v.rules,v.pos):
		v.trail.clear()
		v.spar.scale_trial(v.practice)
		hud.say(v.world.combat.alert)
		art.sync_spar(v)
		return
	if play_opening and v.step<2 and v.nearest()==v.world.tasks[v.step].id:
		_begin_opening(6 if v.opening_chapter==6 else 4+v.step,false)
		return
	_apply_interaction()


func _apply_interaction() -> void:
	var prior: bool = v.inside
	var old_step: int = v.step
	var msg: String = v.interact()
	if play_opening and old_step==1 and v.step==2:
		v.forest.volume.chapter = 7
	if v.spar.active:
		art.sync_spar(v)
	if msg.is_empty():
		return
	if prior!=v.inside:
		_entrance_time = 0.4
		cam.position = _camera_at()
		art.update_actor(v,Vector2.ZERO,1.0)
	hud.say(msg)
	_save()


func _action(kind: String) -> void:
	if hud.expanded or book.visible or v.step<v.world.abilities.blade:
		return
	var labels: Dictionary = v.world.combat
	if v.forest.volume.running:
		if kind=="punch":
			_volume_hit(true)
		return
	if v.in_forest():
		if kind=="spar":
			var note: String = v.forest.protect(v)
			if note!="":
				hud.say(note)
				_save()
			return
		if kind=="punch":
			if _cooldown<=0:
				_stone_attack(true)
			return
		if not v.forest.active.is_empty():
			hud.say(v.forest.cfg.ui.rest)
			return
	if kind=="spar":
		if v.spar.active:
			v.spar.active = false
			hud.say(labels.leave)
		elif v.nearest()==v.world.arena.field and v.forest.task(v).get("id","")==v.world.arena.field:
			_interact()
		elif v.passed() and v.nearest()==v.world.arena.field and v.spar.begin(v.world.arena,v.rules,v.pos):
			v.trail.clear()
			v.spar.scale_trial(v.practice)
			hud.say(labels.ready)
		art.sync_spar(v)
		return
	if kind=="punch":
		if _cooldown>0:
			return
		if v.spar.active:
			_duel(true)
		elif v.hunting() and v.exam.stage=="field":
			var origin: Vector2 = v.prey()
			var phase: int = v.hunt
			var message: String = v.exam.grapple(v)
			if message!="":
				hud.say(message)
				if v.hunt==5:
					art.punch(v.facing)
					art.toss(origin)
					_cooldown = v.rules.spar.punch_delay
				if v.hunt!=phase:
					_save()
		return
	var start: float = v.hours
	var result: String = v.cultivate(kind)
	if result!="":
		if result=="rested":
			hud.say(labels.rested % (v.hours-start))
		else:
			hud.say(labels[result])
		if v.hours!=start or result=="brewed":
			v.trail.clear()
			_save()


func _aim_direction(pixel: Vector2) -> Vector2:
	var normal: Vector3 = Vector3(0,1,VillageArt.SLOPE).normalized()
	var plane: Plane = Plane(normal,VillageArt.at(v.pos,1.0))
	var at: Variant = plane.intersects_ray(cam.project_ray_origin(pixel),cam.project_ray_normal(pixel))
	if at==null:
		return v.facing
	return v.pos.direction_to(Vector2(at.x,at.z))


func _duel(melee: bool, direction: Vector2 = Vector2.ZERO) -> void:
	var other: Vector2 = v.spar.rival
	if not melee and not v.spend_blade():
		hud.say(v.world.combat.no_power)
		return
	if melee:
		direction = v.pos.direction_to(other)
	if not direction.is_zero_approx():
		v.facing = direction
	v.trail.clear()
	_cooldown = v.rules.spar.punch_delay if melee else v.rules.blade_delay
	var path: String = v.practice.marks.cfg.strength if melee else v.practice.marks.cfg.gu[v.practice.book.blade]
	var power: float = v.practice.marks.factor(path,v.practice.sovereign)
	var result: String = v.spar.strike(v.pos,true,false,power) if melee else v.spar.fire(v.pos,v.facing,v.last_strong,power)
	if melee:
		art.punch(v.facing)
	else:
		var length: float = v.rules.range if result=="wide" else v.pos.distance_to(other)
		_blade(v.pos,v.pos+v.facing*length,v.last_strong)
		_save()
	if result!="":
		_result(result)
	art.sync_spar(v)


func _hunt_attack(assisted: bool) -> void:
	var other: Vector2 = v.prey()
	var info: Dictionary = v.world.hunt
	var phase: String = v.rush.phase
	if v.practice.count(v.practice.book.blade)==0:
		hud.say(v.practice.ui.missing)
		return
	if not v.hunt_blade(assisted):
		if phase in ["rush","hit"] or (phase=="warn" and not assisted):
			return
		if assisted and maxf(v.power,v.middle)>=v.rules.cast_cost:
			hud.say(info.extra)
		else:
			hud.say(info.retreat if phase!="" else info.short)
		return
	_cooldown = v.rules.blade_delay
	art.release_blade(v.facing)
	var kind: String = "hunt_light" if assisted else ("hunt_refined" if v.last_strong else "hunt")
	var visual: Node2D = CompoundFX.new(cam,v.pos,other,kind)
	hud.get_parent().add_child(visual)
	hud.get_parent().move_child(visual,hud.get_index())
	if v.hunt==5:
		hud.say(info.boost if assisted and v.exam.stage!="field" else v.clue().note)
	else:
		hud.timer = 0
	_save()


func _stone_attack(melee: bool) -> void:
	var note: String = v.forest.attack(v,melee)
	if note!="":
		hud.say(note)
	if not v.forest.fired:
		return
	if melee:
		art.punch(v.facing)
		_cooldown = v.rules.spar.punch_delay
	else:
		_blade(v.pos,v.forest.aim,v.last_strong)
		_cooldown = v.rules.blade_delay
	_save()


func _volume_hit(melee: bool) -> void:
	var story := v.forest.volume
	if not story.opening or _cooldown>0:
		return
	var mark: Vector2 = story.target
	var note: String = story.counter(v,melee)
	hud.say(note)
	if note==story.cfg.ui.short:
		return
	v.facing = v.pos.direction_to(mark)
	if melee:
		art.punch(v.facing)
	else:
		_blade(v.pos,mark,v.last_strong)
	_cooldown = v.rules.spar.punch_delay
	_save()


func _attack() -> void:
	if book.visible or hud.expanded or _cooldown>0 or v.step<v.world.abilities.blade:
		return
	if v.forest.volume.running:
		_volume_hit(false)
		return
	if v.practice.count(v.practice.book.blade)==0:
		hud.say(v.practice.ui.missing)
		return
	if v.spar.active:
		_duel(false,v.facing)
		return
	if v.in_forest():
		_stone_attack(false)
		return
	if v.hunting():
		_hunt_attack(false)
		return
	var offset: float = v.aim()
	var index: int = v.cast(offset)
	if index<0:
		hud.say(hud.ui.empty if maxf(v.power,v.middle)<v.rules.cast_cost else hud.ui.miss)
		return
	_cooldown = v.rules.blade_delay
	v.trail.clear()
	var to: Vector2 = VillageWalk.vec(v.world.targets[index])
	var wide: bool = absf(offset)>v.rules.miss_band or index==v.severed and v.outcome=="wide"
	_blade(v.pos,to if not wide else v.pos+v.facing*v.rules.range,v.last_strong,absf(offset) if wide else -absf(offset))
	if not wide:
		art.hit_target(index,v.outcome in ["cut","severed","perfect","finish"])
	hud.say(v.world.combat[v.outcome])
	_save()


func _blade(start: Vector2, end: Vector2, strong: bool, offset: float = 0.0, effect: String = "") -> void:
	if start.is_equal_approx(v.pos):
		art.release_blade(start.direction_to(end))
	var blade: Sprite3D = Sprite3D.new()
	blade.texture = SurvivorAssetLoader.get_moonblade_fx_texture()
	blade.position = VillageArt.at(start,1.05)
	var dest: Vector3 = VillageArt.at(end,1.55) + cam.basis.y*offset
	blade.rotation_degrees.x = VillageArt.ANGLE
	blade.pixel_size = (1.64 if strong else 1.15)/float(blade.texture.get_height())
	blade.modulate = Color("b9ffee") if strong else Color.WHITE
	blade.render_priority = 124
	add_child(blade)
	var turn: Vector2 = cam.unproject_position(dest)-cam.unproject_position(blade.position)
	blade.rotate_object_local(Vector3.BACK,-turn.angle())
	var tw: Tween = create_tween()
	if effect=="arc":
		blade.modulate = Color("77ed98")
		tw.tween_property(blade,"position",(dest+blade.position)/2+cam.basis.x*1.6,0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif effect in ["bleed","burn","drain"]:
		blade.modulate = Color("ff6253")
	tw.tween_property(blade,"position",dest,0.16)
	tw.tween_callback(blade.queue_free)


func _save() -> void:
	_sky()
	_save_time = 0.0
	_dirty = false
	if not persist:
		return
	if not write_checkpoint(SAVE):
		hud.say(hud.ui.save_failed)


func write_checkpoint(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file!=null:
		file.store_string(JSON.stringify(v.snapshot()))
		file.flush()
		var ok: bool = file.get_error()==OK
		file.close()
		if ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK:
			return true
	return false


func _switch_scene(scene_path: String) -> void:
	if _dirty:
		_save()
	if get_tree() != null and get_tree().current_scene == self and ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)


func _exit_tree() -> void:
	if _dirty or excursion!=null:
		_save()
