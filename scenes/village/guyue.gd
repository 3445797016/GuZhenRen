extends Node3D
## 山腰村落入口，键盘、点击和摇杆共用同一个行走状态。
const SAVE: String = "user://guyue_walk_v1.json"
@export var persist: bool = true
var v: VillageWalk = VillageWalk.new()
var art: VillageArt = VillageArt.new()
var hud: VillageHud = VillageHud.new()
var book: VillageGuAtlas = VillageGuAtlas.new()
var cam: Camera3D = Camera3D.new()
var stick: TouchJoystick = TouchJoystick.new()
var _cooldown: float = 0.0
var _save_time: float = 0.0
var _dirty: bool = false
var _zoom: float = 18.6
var _entrance_time: float = 0.0


func _ready() -> void:
	if persist and FileAccess.file_exists(SAVE):
		if not v.migrate_save(JSON.parse_string(FileAccess.get_file_as_string(SAVE))):
			persist = false
			hud.say(v.world.ui.save_broken)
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
	hud.map_toggle.connect(_map)
	hud.atlas_toggle.connect(_atlas)
	hud.use.connect(_interact)
	hud.blade.connect(_attack)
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
	art.update_actor(v,Vector2.ZERO,1.0)
	cam.position = _camera_at()


func _camera_at() -> Vector3:
	return VillageArt.at(v.pos) + cam.basis.z*46.0 + cam.basis.y*cam.size*0.19


func _keyboard() -> Vector2:
	var x: float = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var z: float = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x,z).limit_length()


func _process(delta: float) -> void:
	if hud.expanded or book.visible:
		return
	var dt: float = minf(delta,0.08)
	_cooldown = maxf(0,_cooldown-dt)
	_entrance_time = maxf(0,_entrance_time-dt)
	var input: Vector2 = stick.output_vector if stick.visible and not stick.output_vector.is_zero_approx() else _keyboard()
	var speed: float = v.rules.speed * (v.rules.sprint if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	var shift: Vector2 = v.move(input,dt*speed)
	if not shift.is_zero_approx():
		_dirty = true
	art.update_actor(v,shift,dt)
	if v.step>=v.world.abilities.aperture and v.power<v.rules.capacity:
		v.power = minf(v.rules.capacity,v.power+v.rules.regen*dt)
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
	if book.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_M or (event.keycode==KEY_ESCAPE and hud.expanded):
			_map()
		elif not hud.expanded:
			match event.keycode:
				KEY_G: _atlas()
				KEY_E, KEY_ENTER: _interact()
				KEY_SPACE: _attack()
				KEY_ESCAPE: v.trail.clear()
				_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: _click(event.position)
			MOUSE_BUTTON_RIGHT: v.trail.clear()
			MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(11.5,_zoom-1.4)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(24.0,_zoom+1.4)


func _click(pixel: Vector2) -> void:
	if hud.click(pixel):
		return
	var point: Variant = Plane(Vector3(0,1,VillageArt.SLOPE).normalized(),0).intersects_ray(cam.project_ray_origin(pixel),cam.project_ray_normal(pixel))
	if point != null:
		var dest: Vector2 = Vector2(point.x,point.z)
		if not v.route(dest):
			hud.say(hud.ui.blocked)


func _atlas() -> void:
	if book.visible:
		book.hide()
	else:
		book.open()
	stick.reset()
	stick.visible = DisplayServer.is_touchscreen_available() and not book.visible


func _map() -> void:
	hud.expanded = not hud.expanded
	stick.reset()
	stick.visible = DisplayServer.is_touchscreen_available() and not hud.expanded


func _go(id: String) -> void:
	if hud.expanded:
		_map()
	if not v.local(id) or not v.route(v.point(id)):
		hud.say(hud.ui.blocked)


func _interact() -> void:
	if hud.expanded or _entrance_time>0:
		return
	var prior: bool = v.inside
	var msg: String = v.interact()
	if msg.is_empty():
		return
	if prior!=v.inside:
		_entrance_time = 0.4
		cam.position = _camera_at()
		art.update_actor(v,Vector2.ZERO,1.0)
	hud.say(msg)
	_save()


func _attack() -> void:
	if hud.expanded or _cooldown>0 or v.step<v.world.abilities.blade:
		return
	var prior: int = v.strikes
	var index: int = v.cast()
	if index<0:
		hud.say(hud.ui.empty if v.power<v.rules.cast_cost else hud.ui.miss)
		return
	_cooldown = 0.30
	v.trail.clear()
	var target: Sprite3D = art.targets[index]
	var blade: Sprite3D = Sprite3D.new()
	blade.texture = SurvivorAssetLoader.get_moonblade_fx_texture()
	blade.position = art.hero.position+Vector3.UP
	blade.rotation_degrees.x = VillageArt.ANGLE
	blade.pixel_size = 1.25/float(blade.texture.get_height())
	blade.render_priority = 124
	add_child(blade)
	var turn: Vector2 = cam.unproject_position(target.position)-cam.unproject_position(art.hero.position)
	blade.rotate_object_local(Vector3.BACK,-turn.angle())
	var tw: Tween = create_tween()
	tw.tween_property(blade,"position",target.position+Vector3.UP,0.18)
	tw.tween_callback(blade.queue_free)
	tw.tween_property(target,"modulate",Color(2.0,1.8,1.2),0.05)
	tw.tween_property(target,"modulate",Color.WHITE,0.18)
	if prior<v.rules.hits and v.strikes==int(v.rules.hits):
		hud.say(hud.ui.finish)
	else:
		hud.say(hud.ui.hit)
	_save()


func _save() -> void:
	_save_time = 0.0
	_dirty = false
	if not persist:
		return
	var file: FileAccess = FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if file!=null:
		file.store_string(JSON.stringify(v.snapshot()))
		file.flush()
		var ok: bool = file.get_error()==OK
		file.close()
		if ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))==OK:
			return
	hud.say(hud.ui.save_failed)


func _switch_scene(scene_path: String) -> void:
	if _dirty:
		_save()
	if get_tree() != null and get_tree().current_scene == self and ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)


func _exit_tree() -> void:
	if _dirty:
		_save()
