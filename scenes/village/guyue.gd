extends Node3D
## 山腰村落入口，键盘、点击和摇杆共用同一个行走状态。
const CompoundFX = preload("res://scenes/village/compound_fx.gd")
const SAVE: String = "user://guyue_walk_v1.json"
@export var persist: bool = true
var v: VillageWalk = VillageWalk.new()
var art: VillageArt = VillageArt.new()
var fx: VillageFxOverlay = VillageFxOverlay.new()
var hud: VillageHud = VillageHud.new()
var book: PracticeBook = PracticeBook.new()
var panels: VillagePanels = VillagePanels.new()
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
var _has_existing_save: bool = false
var active_slot: int = 0
var _last_save_err: String = ""
var _last_rush_phase: String = ""
var _last_spar_hurt: float = 0.0
var juice: VillageJuice = VillageJuice.new()
var _hitstop: float:
	get:
		return juice.hitstop
	set(val):
		juice.hitstop = val
var _shake: float:
	get:
		return juice.shake
	set(val):
		juice.shake = val


func _ready() -> void:
	if DisplayServer.get_name() != "headless" and OS.has_feature("pc") and not Engine.is_embedded_in_editor():
		var win: Window = get_window()
		var area: Rect2i = DisplayServer.screen_get_usable_rect(win.current_screen)
		if win.mode == Window.MODE_WINDOWED and not area.encloses(Rect2i(win.position,win.size)):
			win.size = win.size.min((area.size-Vector2i(32,80)).max(Vector2i(640,360)))
			win.position = area.position+(area.size-win.size)/2
	if persist:
		active_slot = clampi(int(GameState.meta.settings.get("village_save_slot", 0)), 0, VillageSaveStore.SLOT_COUNT - 1)
		_load_slot(active_slot, false)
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
	fx.cam = cam
	layer.add_child(fx)
	hud.cam = cam
	hud.v = v
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.map_toggle.connect(_map)
	hud.atlas_toggle.connect(_atlas)
	hud.practice_toggle.connect(_practice)
	hud.journal_toggle.connect(_journal)
	hud.menu_toggle.connect(_menu)
	hud.key_guide_toggle.connect(func() -> void: panels.toggle_key_guide())
	hud.range_requested.connect(_launch_range)
	hud.beast_tide_requested.connect(_open_beast_tide)
	hud.expedition_requested.connect(_open_expedition)
	hud.use.connect(_interact)
	hud.blade.connect(_attack)
	hud.action.connect(_action)
	hud.navigate.connect(_go)
	hud.invoke.connect(_invoke)
	layer.add_child(stick)
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.offset_left = 18
	stick.offset_top = -174
	stick.offset_right = 164
	stick.offset_bottom = -28
	book.v = v
	layer.add_child(book)
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book.closed.connect(_atlas)
	book.navigate.connect(_go)
	book.changed.connect(_save)
	layer.add_child(panels)
	panels.new_life_started.connect(_on_new_life)
	panels.continue_started.connect(_on_continue_life)
	panels.settings_updated.connect(_sync_stick_visibility)
	panels.battle_launch_requested.connect(_launch_battle_3d)
	panels.rebirth_requested.connect(_on_rebirth)
	panels.switch_to_village_map.connect(_open_village_map)
	panels.switch_to_five_map.connect(_open_five_map_at)
	panels.toast_requested.connect(func(msg: String) -> void: hud.say(msg))
	panels.save_requested.connect(_save)
	panels.overlay_changed.connect(_sync_stick_visibility)
	panels.slot_selected.connect(_on_slot_selected)
	panels.restore_backup_requested.connect(_on_restore_backup)
	panels.copy_diag_requested.connect(_on_copy_diag)
	panels.expedition.restore_from_walk(v, GameState.meta)
	var reward_msg: String = GameState.village_bridge.consume_battle_reward(v)
	if not reward_msg.is_empty():
		hud.say(reward_msg)
		_save()
	atlas.hide()
	layer.add_child(atlas)
	atlas.depart.connect(_depart)
	atlas.close_map.connect(_close_regions)
	atlas.checkpoint.connect(_save)
	atlas.open_expedition.connect(_open_expedition_from_five)
	atlas.south = v.south
	atlas.walk = v
	atlas.expedition = panels.expedition
	atlas.explore.connect(_enter_south)
	get_viewport().size_changed.connect(atlas.fit)
	hud.regions_requested.connect(_regions)
	art.update_actor(v,Vector2.ZERO,1.0)
	cam.position = _camera_at()
	_sync_ambience()
	if persist and not GameState.village_bridge.session_started:
		panels.open_title(_has_existing_save, v, active_slot)
	elif v.roads.at!="home":
		_regions()
	_sync_stick_visibility()


func _camera_at() -> Vector3:
	return VillageArt.at(v.pos) + cam.basis.z*46.0 + cam.basis.y*cam.size*0.19


func _keyboard() -> Vector2:
	var x: float = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var z: float = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x,z).limit_length()


func _sky() -> void:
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
	_sync_stick_visibility()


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
	stick.visible = bool(GameState.meta.settings.get("village_touch_joystick", DisplayServer.is_touchscreen_available()))
	excursion = SouthStage.new()
	add_child(excursion)
	excursion.leave.connect(_leave_south)
	excursion.changed.connect(_save)
	excursion.begin(v,art,cam)
	_sync_ambience()
	_dirty = true


func _leave_south(target: String="") -> void:
	_save()
	excursion.queue_free()
	excursion = null
	art.show()
	cam.size = _zoom
	cam.position = _camera_at()
	_sync_ambience()
	_regions()
	atlas._sheet(v.south.region)
	if v.south.layers.sites.has(target):
		atlas.select_layer(target)
	elif target!="":
		atlas.choose(target)
	elif v.south.layers.sites.has(v.south.site) and v.south.available(v.south.site):
		atlas.select_layer(v.south.site)


func _input(event: InputEvent) -> void:
	if excursion!=null:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
			_leave_south()
			get_viewport().set_input_as_handled()
		return
	if atlas.visible:
		atlas.handle(event)
		get_viewport().set_input_as_handled()
	elif not book.visible and not panels.is_blocking() and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		_regions()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if atlas.visible or hud.expanded or book.visible or panels.is_blocking():
		_reset_camera_shake()
		return
	var dt: float = minf(delta,0.08)
	_step_camera_shake(dt)
	var visual_freeze: bool = juice.consume_hitstop(dt)
	_cooldown = maxf(0,_cooldown-dt)
	_entrance_time = maxf(0,_entrance_time-dt)
	var input: Vector2 = stick.output_vector if stick.visible and not stick.output_vector.is_zero_approx() else _keyboard()
	var speed: float = v.rules.speed * (v.rules.sprint if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	if excursion!=null:
		excursion.tick(input,dt*speed,dt)
		return
	if _outbound and (not input.is_zero_approx() or v.trail.is_empty()):
		_outbound = false
	var shift: Vector2 = Vector2.ZERO if visual_freeze else v.move(input,dt*speed)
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
		AudioManager.play("footstep_stone" if v.inside else "footstep_grass", 0.08)
	var before: float = v.power
	var shots: int = v.spar.blades
	var result: String = v.advance(dt)
	if v.in_forest() and result!="":
		_dirty = true
	if not visual_freeze:
		art.update_actor(v,shift,dt)
	if v.rush.phase == "warn" and _last_rush_phase != "warn":
		AudioManager.play("boar_roar")
		fx.spawn_world(VillageArt.at(v.prey(), 1.9), "蓄势!", Color("ffb97c"), false, 0.65)
	elif v.rush.phase == "hit" and _last_rush_phase != "hit":
		AudioManager.play("player_hurt")
		_add_juice(0.55, 0.05)
		fx.flash_hurt(0.68)
		art.flash_hero()
		fx.spawn_world(VillageArt.at(v.pos, 2.2), "撞创!", Color("ff6b5a"), true, 0.8)
	_last_rush_phase = v.rush.phase
	if v.spar.active and v.spar.hurt > _last_spar_hurt + 0.05:
		AudioManager.play("player_hurt")
		_add_juice(0.45, 0.04)
		fx.flash_hurt(0.55)
		art.flash_hero()
		fx.spawn_world(VillageArt.at(v.pos, 2.2), "受创!", Color("ff6b5a"), true, 0.72)
	_last_spar_hurt = v.spar.hurt if v.spar.active else 0.0
	if shots!=v.spar.blades:
		_blade(v.spar.origin,v.spar.end,false)
		AudioManager.play("cast_moon")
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
	if excursion!=null:
		excursion.handle(event)
		return
	if atlas.visible or book.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if panels.is_blocking():
			if event.keycode == KEY_ESCAPE:
				panels.close_top()
			elif event.keycode == KEY_K and panels.journal_overlay.visible:
				_journal()
			elif event.keycode == KEY_M and panels.expedition_overlay.visible:
				panels.close_top()
			elif (event.keycode == KEY_F1 or event.unicode == 63) and panels.key_guide.visible:
				panels.toggle_key_guide()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F1 or event.unicode == 63:
			AudioManager.play("ui_click")
			panels.toggle_key_guide()
			get_viewport().set_input_as_handled()
			return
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
				KEY_G: _atlas()
				KEY_H: _practice()
				KEY_K: _journal()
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
				KEY_ESCAPE:
					if not v.trail.is_empty():
						v.trail.clear()
					else:
						_menu()
				_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if panels.is_blocking():
			return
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
	_sync_stick_visibility()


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
	if (_cooldown>0 and not sealing) or book.visible or hud.expanded or panels.is_blocking():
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
	var prev_guard: int = v.spar.enemy_guard
	var result: String = v.spar.invoke(v,slot)
	if v.spar.effect=="sealed":
		_add_juice(0.32, 0.045)
		fx.spawn_world(VillageArt.at(v.spar.rival, 2.2), "封!", Color("ffda8e"), true)
		_save()
	elif v.spar.effect!="":
		_cooldown = v.practice.b.combo_delay if slot==3 else v.practice.b.cooldown
		var fx_kind: String = v.practice.book.moves[v.practice.move].get("fx","") if slot==3 else ""
		if slot==3 and v.spar.effect=="drain" and v.practice.book.moves[v.practice.move].get("yama",false):
			fx_kind = "palm"
		if fx_kind!="" and v.spar.effect!="miss":
			art.release_blade(v.pos.direction_to(v.spar.rival))
			var visual: Node2D = CompoundFX.new(cam,v.pos,v.spar.rival,fx_kind)
			hud.get_parent().add_child(visual)
			hud.get_parent().move_child(visual,hud.get_index())
		elif v.spar.effect in ["miss","moon","moonpower","arc","far","bleed","frost","burn","burst","drain"]:
			var to: Vector2 = v.spar.rival if v.spar.effect!="miss" else v.pos+v.facing*v.rules.range
			_blade(v.pos,to,slot==3,0.0,v.spar.effect)
		var dmg: int = maxi(0, prev_guard - v.spar.enemy_guard)
		if v.spar.effect == "miss":
			fx.spawn_world(VillageArt.at(v.spar.rival, 2.0), "落空", Color("b4ad9d"), false, 0.55)
		elif slot == 3:
			_add_juice(0.45, 0.048)
			fx.spawn_world(VillageArt.at(v.spar.rival, 2.3), "杀招 -%d" % dmg if dmg > 0 else "杀招!", Color("ffcf70"), true)
		elif dmg > 0:
			_add_juice(0.24, 0.028)
			fx.spawn_world(VillageArt.at(v.spar.rival, 2.1), "-%d" % dmg, Color("99e9ce"), false)
		_save()
	_result(result)
	art.sync_spar(v)


func _map() -> void:
	hud.expanded = not hud.expanded
	_sync_stick_visibility()


func _open_village_map() -> void:
	hud.expanded = true
	_sync_stick_visibility()


func _open_five_map_at(five_site_id: String) -> void:
	if panels.expedition_overlay.visible:
		panels.expedition_overlay.visible = false
	_regions()
	if not five_site_id.is_empty() and atlas.roads != null and atlas.roads.links.has(five_site_id):
		atlas._sheet("south")
		atlas.choose(five_site_id)


func _open_expedition_from_five(exp_location_id: String) -> void:
	atlas.hide()
	hud.show()
	panels.open_expedition(v, exp_location_id)
	_sync_stick_visibility()


func _journal() -> void:
	if hud.expanded:
		hud.expanded = false
	panels.open_journal(v)


func _menu() -> void:
	if hud.expanded:
		hud.expanded = false
	panels.open_title(_has_existing_save or VillageSaveStore.has_save(active_slot) or v.step > 0 or v.stones > 0, v, active_slot)


func _open_beast_tide() -> void:
	if hud.expanded:
		hud.expanded = false
	panels.open_beast_tide(v)


func _open_expedition() -> void:
	if hud.expanded:
		hud.expanded = false
	panels.open_expedition(v)


func _launch_range() -> void:
	var gu_id: String = VillageBridge.sync_practice_to_meta(v.practice, GameState.meta)
	_launch_battle_3d("ch_qingmao", "range", gu_id)


func _launch_battle_3d(chapter_id: String, mode: String, main_gu_id: String) -> void:
	var chosen_gu: String = main_gu_id if not main_gu_id.is_empty() else VillageBridge.sync_practice_to_meta(v.practice, GameState.meta)
	GameState.village_bridge.session_started = true
	panels.expedition.save_to_walk(v)
	_save()
	SaveManager.save_meta(GameState.meta)
	GameState.survivor_flow.start_run(mode, chapter_id, chosen_gu, VillageBridge.VILLAGE_SCENE_PATH)
	if get_tree() != null and get_tree().current_scene == self:
		get_tree().change_scene_to_file("res://scenes/render3d/battle_3d.tscn")


func _on_continue_life() -> void:
	GameState.village_bridge.session_started = true
	_sync_ambience()
	if v.roads.at != "home":
		_regions()
	_sync_stick_visibility()


func _on_new_life() -> void:
	GameState.village_bridge.session_started = true
	_outbound = false
	if atlas.visible:
		atlas.hide()
		hud.show()
	v.reset_run(false, 0)
	_sky()
	_sync_ambience()
	panels.expedition.restore_from_walk(v, GameState.meta)
	_has_existing_save = true
	art.update_actor(v, Vector2.ZERO, 1.0)
	cam.position = _camera_at()
	_save()
	_sync_stick_visibility()
	if persist:
		panels.play_story(v, "prologue")


func _on_rebirth() -> void:
	GameState.village_bridge.session_started = true
	_outbound = false
	if atlas.visible:
		atlas.hide()
		hud.show()
	var res: Dictionary = panels.expedition.perform_rebirth(v, GameState.meta)
	_sky()
	_sync_ambience()
	SaveManager.save_meta(GameState.meta)
	art.update_actor(v, Vector2.ZERO, 1.0)
	cam.position = _camera_at()
	_save()
	_sync_stick_visibility()
	AudioManager.play("breakthrough")
	hud.say(str(res.get("message", "春秋蝉逆流轮回")))
	if persist:
		panels.play_story(v, "prologue")


func _sync_ambience() -> void:
	var mode: String = "wild" if excursion != null else ("cavern" if v.inside else "village")
	if is_instance_valid(AudioManager):
		AudioManager.set_ambience(mode)
	if fx != null:
		fx.atmosphere_enabled = bool(GameState.meta.settings.get("village_atmosphere", true)) if GameState != null and GameState.meta != null else true
		fx.set_atmosphere(mode)


func _load_slot(slot: int, refresh_ui: bool = true) -> void:
	active_slot = clampi(slot, 0, VillageSaveStore.SLOT_COUNT - 1)
	_has_existing_save = false
	_last_save_err = ""
	var res: Dictionary = VillageSaveStore.load_slot(active_slot)
	if not bool(res.get("ok", false)):
		var err: String = str(res.get("error", ""))
		if err == "corrupt_json":
			_last_save_err = "槽 %d 主存档损坏" % (active_slot + 1)
			persist = false
			hud.say(v.world.ui.save_broken)
		elif refresh_ui:
			v.reset_run(false, 0)
	else:
		if v.migrate_save(res["data"]):
			_has_existing_save = true
		else:
			_last_save_err = "槽 %d 存档校验未通过" % (active_slot + 1)
			persist = false
			hud.say(v.world.ui.save_broken)
	if refresh_ui:
		_sky()
		_sync_ambience()
		panels.expedition.restore_from_walk(v, GameState.meta)
		art.update_actor(v, Vector2.ZERO, 1.0)
		cam.position = _camera_at()
		panels.open_title(_has_existing_save, v, active_slot)


func _on_slot_selected(slot: int) -> void:
	if slot == active_slot:
		return
	GameState.meta.settings["village_save_slot"] = slot
	SaveManager.save_meta(GameState.meta)
	persist = true
	_load_slot(slot, true)


func _on_restore_backup(slot: int) -> void:
	if VillageSaveStore.restore_backup(slot, 1):
		persist = true
		_load_slot(slot, true)
		hud.say("已从备份 (.bak1) 恢复槽 %d" % (slot + 1))
	else:
		hud.say("备份文件不可用或已损坏")


func _on_copy_diag(slot: int) -> void:
	var text: String = VillageSaveStore.build_diagnostic_text(slot, v, _last_save_err)
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(text)
	hud.say("已复制内测诊断摘要")


func _sync_stick_visibility() -> void:
	stick.reset()
	var want_touch: bool = bool(GameState.meta.settings.get("village_touch_joystick", DisplayServer.is_touchscreen_available()))
	stick.visible = want_touch and not atlas.visible and not hud.expanded and not book.visible and not panels.is_blocking()


func _go(id: String) -> void:
	if hud.expanded:
		_map()
	if not v.revealed(id) or not v.local(id) or not v.route(v.point(id)):
		hud.say(hud.ui.blocked)


func _interact() -> void:
	if hud.expanded or _entrance_time>0 or v.spar.active or panels.is_blocking():
		return
	if v.passed() and v.nearest()=="patrol" and v.spar.begin(v.world.patrol,v.rules,v.pos):
		v.trail.clear()
		v.spar.scale_trial(v.practice)
		AudioManager.play("boar_roar")
		hud.say(v.world.combat.alert)
		art.sync_spar(v)
		return
	var prior: bool = v.inside
	var prev_step: int = v.step
	var prev_passed: bool = v.passed()
	var msg: String = v.interact()
	if v.spar.active:
		art.sync_spar(v)
	if msg.is_empty():
		return
	AudioManager.play("interact")
	if prior!=v.inside:
		_entrance_time = 0.4
		cam.position = _camera_at()
		art.update_actor(v,Vector2.ZERO,1.0)
		_sync_ambience()
	hud.say(msg)
	if v.step > prev_step and v.step == v.world.abilities.aperture:
		AudioManager.play("breakthrough")
		art.flash_hero(Color(2.0, 1.85, 1.15))
		_add_juice(0.28, 0.03)
		fx.spawn_world(VillageArt.at(v.pos, 2.3), "开窍!", Color("ffda8e"), true, 0.9)
	panels.play_milestone_if_new(prev_step, prev_passed, v, persist)
	_save()


func _action(kind: String) -> void:
	if hud.expanded or book.visible or panels.is_blocking() or v.step<v.world.abilities.blade:
		return
	var labels: Dictionary = v.world.combat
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
			AudioManager.play("interact")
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
					AudioManager.play("boar_throw")
					art.punch(v.facing)
					art.toss(origin)
					art.flash_boar(true)
					_add_juice(0.62, 0.055)
					fx.spawn_world(VillageArt.at(origin, 2.1), "掀翻!", Color("ffda8e"), true, 0.9)
					_cooldown = v.rules.spar.punch_delay
				else:
					AudioManager.play("boar_roar")
				if v.hunt!=phase:
					_save()
		return
	var start: float = v.hours
	var result: String = v.cultivate(kind)
	if result!="":
		if result=="rested":
			AudioManager.play("pickup_xp")
			hud.say(labels.rested % (v.hours-start))
		else:
			if result == "brewed":
				AudioManager.play("refine_ok")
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
		AudioManager.play("essence_low")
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
	var prev_guard: int = v.spar.enemy_guard
	var result: String = v.spar.strike(v.pos,true,false,power) if melee else v.spar.fire(v.pos,v.facing,v.last_strong,power)
	var dmg: int = maxi(0, prev_guard - v.spar.enemy_guard)
	if melee:
		AudioManager.play("hit")
		art.punch(v.facing)
		if dmg > 0:
			_add_juice(0.28, 0.03)
			fx.spawn_world(VillageArt.at(other, 2.1), "拳 -%d" % dmg, Color("ffcf70"), false)
		else:
			fx.spawn_world(VillageArt.at(other, 2.0), "架开", Color("b4ad9d"), false, 0.52)
	else:
		AudioManager.play("cast_moon")
		var length: float = v.rules.range if result=="wide" else v.pos.distance_to(other)
		_blade(v.pos,v.pos+v.facing*length,v.last_strong)
		if result == "wide":
			fx.spawn_world(VillageArt.at(other, 2.0), "偏", Color("b4ad9d"), false, 0.52)
		elif dmg > 0:
			_add_juice(0.36 if v.last_strong else 0.22, 0.04 if v.last_strong else 0.024)
			fx.spawn_world(VillageArt.at(other, 2.2), "-%d" % dmg, Color("99e9ce") if v.last_strong else Color("fff6d9"), v.last_strong)
		_save()
	if result!="":
		_result(result)
	art.sync_spar(v)


func _hunt_attack(assisted: bool) -> void:
	var other: Vector2 = v.prey()
	var info: Dictionary = v.world.hunt
	var phase: String = v.rush.phase
	if v.practice.count(v.practice.book.blade)==0:
		AudioManager.play("essence_low")
		hud.say(v.practice.ui.missing)
		return
	if not v.hunt_blade(assisted):
		if phase in ["rush","hit"] or (phase=="warn" and not assisted):
			return
		AudioManager.play("essence_low")
		if assisted and maxf(v.power,v.middle)>=v.rules.cast_cost:
			hud.say(info.extra)
		else:
			hud.say(info.retreat if phase!="" else info.short)
		return
	_cooldown = v.rules.blade_delay
	AudioManager.play("crit_hit" if assisted else "cast_moon")
	art.release_blade(v.facing)
	art.flash_boar(assisted or v.last_strong)
	var kind: String = "hunt_light" if assisted else ("hunt_refined" if v.last_strong else "hunt")
	var visual: Node2D = CompoundFX.new(cam,v.pos,other,kind)
	hud.get_parent().add_child(visual)
	hud.get_parent().move_child(visual,hud.get_index())
	if v.hunt==5:
		AudioManager.play("victory")
		_add_juice(0.58, 0.055)
		fx.spawn_world(VillageArt.at(other, 2.2), "击倒!", Color("ffda8e"), true, 0.9)
		hud.say(info.boost if assisted and v.exam.stage!="field" else v.clue().note)
	else:
		_add_juice(0.45 if assisted else 0.28, 0.048 if assisted else 0.028)
		fx.spawn_world(VillageArt.at(other, 2.1), "合击!" if assisted else ("重创!" if v.last_strong else "斩!"), Color("ffcf70") if assisted else Color("99e9ce"), assisted)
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


func _attack() -> void:
	if book.visible or hud.expanded or panels.is_blocking() or _cooldown>0 or v.step<v.world.abilities.blade:
		return
	if v.practice.count(v.practice.book.blade)==0:
		AudioManager.play("essence_low")
		hud.say(v.practice.ui.missing)
		return
	if v.spar.active:
		_duel(false,v.facing)
		return
	var prev_passed: bool = v.passed()
	if v.in_forest():
		_stone_attack(false)
		return
	if v.hunting():
		_hunt_attack(false)
		return
	var offset: float = v.aim()
	var index: int = v.cast(offset)
	if index<0:
		AudioManager.play("essence_low")
		hud.say(hud.ui.empty if maxf(v.power,v.middle)<v.rules.cast_cost else hud.ui.miss)
		return
	_cooldown = v.rules.blade_delay
	v.trail.clear()
	var to: Vector2 = VillageWalk.vec(v.world.targets[index])
	var wide: bool = absf(offset)>v.rules.miss_band or index==v.severed and v.outcome=="wide"
	AudioManager.play("cast_moon")
	_blade(v.pos,to if not wide else v.pos+v.facing*v.rules.range,v.last_strong,absf(offset) if wide else -absf(offset))
	if not wide:
		var is_crit: bool = v.outcome in ["cut","severed","perfect","finish"]
		AudioManager.play("crit_hit" if is_crit else "hit")
		art.hit_target(index, is_crit)
		_add_juice(0.36 if is_crit else 0.16, 0.042 if is_crit else 0.0)
		var tag: String = "收官!" if v.outcome == "finish" else ("完美!" if v.outcome == "perfect" else ("断首!" if v.outcome in ["cut","severed"] else "斩!"))
		fx.spawn_world(VillageArt.at(to, 2.1), tag, Color("ffda8e") if is_crit else Color("99e9ce"), is_crit)
	else:
		fx.spawn_world(VillageArt.at(to, 2.0), "偏", Color("b4ad9d"), false, 0.5)
	if v.passed() and not prev_passed:
		AudioManager.play("victory")
	hud.say(v.world.combat[v.outcome])
	panels.play_milestone_if_new(v.step, prev_passed, v, persist)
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
	_save_time = 0.0
	_dirty = false
	if not persist:
		return
	panels.expedition.save_to_walk(v)
	if VillageSaveStore.save_atomic(active_slot, v.snapshot()):
		_has_existing_save = true
		return
	_last_save_err = "槽 %d 写入失败" % (active_slot + 1)
	hud.say(hud.ui.save_failed)


func _add_juice(shake: float, hitstop: float = 0.0) -> void:
	juice.trigger(shake, hitstop)


func _step_camera_shake(dt: float) -> void:
	juice.step_shake(cam, dt)


func _reset_camera_shake() -> void:
	juice.reset(cam)


func _exit_tree() -> void:
	_reset_camera_shake()
	if fx != null:
		fx.set_atmosphere("")
		fx.clear_all()
	if _dirty or excursion!=null:
		_save()
	if is_instance_valid(AudioManager):
		AudioManager.set_ambience("")
