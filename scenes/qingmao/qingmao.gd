extends Control
## 青茅山卷独立入口。旧战场与模拟模式的存档均由各自入口管理。

const SAVE: String = "user://qingmao_v1.json"
const VILLAGE: String = "res://scenes/village/guyue.tscn"
const OLD: String = "res://scenes/render3d/lobby_3d.tscn"
const WORLD: String = "res://ui/main.tscn"
const INK: Color = Color("0c171b")
const PAPER: Color = Color("f8f2df")
const LIGHT: Color = Color("d7d8ca")
const GOLD: Color = Color("eaca8c")
const JADE: Color = Color("9cdacd")
var run: QingmaoRun = QingmaoRun.new()
var words: Dictionary = run.book.ui
var stage: QingmaoStage = QingmaoStage.new()
var _layer: Control
var _brush: SystemFont = SystemFont.new()
var _menu: String = ""
var _feedback: String = ""
var _counter: Label
var _keys: Array[Button] = []
var _status: String = ""
var _locked: bool = false
var _walk: Label
@export var persist: bool = true


func _ready() -> void:
	_brush.font_names = PackedStringArray(["KaiTi", "STKaiti", "Kaiti SC", "FangSong", "Noto Serif CJK SC", "SimSun"])
	if persist and FileAccess.file_exists(SAVE):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if not run.migrate_save(data):
			_locked = true
			_status = words.load_fail
	stage.size = Vector2(1280,720)
	stage.run = run
	add_child(stage)
	resized.connect(_fit)
	_fit()
	_render()


func _fit() -> void:
	var factor: float = minf(size.x / 1280.0, size.y / 720.0)
	stage.scale = Vector2.ONE * factor
	stage.position = (size - stage.size * factor) * 0.5


func _save() -> void:
	if not persist or _locked:
		return
	_status = words.unsaved
	var file: FileAccess = FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(run.snapshot()))
	file.flush()
	var ok: bool = file.get_error() == OK
	file.close()
	if ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE + ".tmp"), ProjectSettings.globalize_path(SAVE)) == OK:
		_status = words.saved


func _label(value: String, x: int, y: int, w: int, h: int, font_size: int, color: Color = PAPER, brush: bool = false) -> Label:
	var node: Label = Label.new()
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	node.text = value
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if brush:
		node.add_theme_font_override("font", _brush)
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color("030609b3"))
	node.add_theme_constant_override("shadow_offset_y", 2)
	_layer.add_child(node)
	return node


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.set_border_width_all(1)
	box.border_color = border
	box.set_corner_radius_all(3)
	return box


func _button(value: String, x: int, y: int, w: int, h: int, action: Callable, primary: bool = false, quiet: bool = false) -> Button:
	var node: Button = Button.new()
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	node.text = value
	node.focus_mode = Control.FOCUS_NONE
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 17 if quiet else 20)
	node.add_theme_color_override("font_color", INK if primary else (LIGHT if quiet else PAPER))
	node.add_theme_color_override("font_hover_color", INK if primary else GOLD)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", Color("a2aba9"))
	var outline: Color = Color.TRANSPARENT if quiet else Color("bca474b0")
	var fill: Color = Color.TRANSPARENT if quiet else Color("101f22cd")
	node.add_theme_stylebox_override("normal", _box(GOLD if primary else fill, outline))
	node.add_theme_stylebox_override("hover", _box(PAPER if primary else Color("203539"), GOLD))
	node.add_theme_stylebox_override("pressed", _box(JADE, JADE))
	node.add_theme_stylebox_override("disabled", _box(Color("142023bd"), Color("425050")))
	node.pressed.connect(action)
	_layer.add_child(node)
	return node


func _render() -> void:
	if _layer != null:
		_layer.hide()
		_layer.queue_free()
	_counter = null
	_walk = null
	_layer = Control.new()
	_layer.size = stage.size
	stage.add_child(_layer)
	_keys.clear()
	stage.frozen = not _menu.is_empty()
	if stage.frozen:
		_overlay()
		return
	var page: Dictionary = run.current()
	if int(page.art) != stage.art:
		stage.show_plate(int(page.art))
	_header()
	_label(page.area, 62, 123, 540, 30, 18, GOLD)
	var title: String = page.title
	if page.get("end",false):
		title = words.success if run.stats.high >= run.book.target else words.debt
	_label(title, 57, 165, 620, 76, 56, PAPER, true)
	var body: Label = _label(page.body, 62, 264, 505, 158, 21, LIGHT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.add_theme_constant_override("line_spacing", 5)
	_actions(page)
	if not run.history.is_empty():
		_button("‹  " + words.returning, 44, 663, 145, 41, _undo, false, true)
	_button(words.memory, 1102, 663, 122, 41, _open.bind("memory"), false, true)
	_label(_status, 727, 663, 350, 41, 15, JADE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _header() -> void:
	_label(words.title, 54, 13, 126, 58, 37, GOLD, true)
	var stamp: Label = _label(words.tribute, 178, 30, 40, 25, 15, PAPER)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.add_theme_stylebox_override("normal", _box(Color("913a2c"),Color("c87852")))
	_label(words.volume, 245, 24, 210, 38, 18, LIGHT)
	_label(words.actor, 551, 24, 114, 38, 19, PAPER)
	var opened: bool = run.history.size() >= 2
	_label(words.rank if opened else words.young, 655, 24, 191, 38, 17, LIGHT)
	if opened:
		_label(words.sea % (run.stats.low + run.stats.high), 841, 24, 158, 38, 17, JADE)
		_label(words.wealth % str(float(run.stats.stones)).trim_suffix(".0"), 1008, 24, 125, 38, 17, GOLD)
	_button(words.menu, 1145, 21, 83, 43, _open.bind("menu"), false, true)


func _actions(page: Dictionary) -> void:
	if page.has("steps"):
		_walk = _label("",62,442,470,40,19,GOLD)
	if page.get("exam", false):
		_counter = _label("", 62, 443, 575, 41, 18, JADE)
		var shoot: Button = _button(words.shot + "     [ " + words.fire + " ]", 62, 510, 412, 58, _shoot, true)
		shoot.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		if run.shots == 0:
			_button(words.feint, 219, 582, 255, 42, _shoot.bind(true))
		_button(words.retry, 62, 582, 124, 42, _retry_exam, false, true)
		return
	if page.get("fail", false):
		_keys.append(_button(words.undo, 62, 520, 412, 56, _undo,true))
		return
	if page.get("result",false):
		_button(words.retry, 62, 582, 135, 43, _undo,false,true)
	if page.get("end",false):
		_label(words.essence % [run.stats.low,run.stats.high],62,435,490,44,21,JADE)
		_keys.append(_button(words.redo,62,500,412,55,_retry_nights,true))
		_keys.append(_button(words.reset,62,567,412,55,_open.bind("reset")))
		return
	if page.get("food",false):
		_label(words.gain % [run.stats.petals,run.stats.wine],62,412,535,35,18,JADE)
	elif page.get("training",false):
		_label(words.essence % [run.stats.low,run.stats.high],62,412,490,35,19,JADE)
	elif page.get("bound",false):
		_label(words.cicada + "     /     " + words.acquired,62,421,500,37,18,JADE)
	var count: int = page.choices.size()
	var y: int = 458 if count == 3 else (485 if count == 2 else 510)
	for i: int in count:
		var option: Dictionary = page.choices[i]
		var btn: Button = _button("%d     %s" % [i + 1, option.text],62,y+i*61,468,52,_choose.bind(i),count==1)
		btn.disabled = not run.allowed(i)
		if btn.disabled:
			btn.tooltip_text = words.locked
		_keys.append(btn)


func _process(_delta: float) -> void:
	if _walk != null:
		var steps: int = mini(int(run.current().steps), 1 + int(stage.clock * 11.0))
		_walk.text = words.steps % steps
	if _counter == null:
		return
	var remaining: float = run.last_hit + run.book.exam.heal - stage.clock
	var msg: String = _feedback
	if run.severed:
		msg = words.hit
	elif run.wounds > 0:
		msg = words.heal_time % remaining if remaining > 0.0 else words.healed
	_counter.text = words.charges % run.shots + "       " + msg


func _shoot(feint: bool = false) -> void:
	if not _menu.is_empty() or run.page != run.book.exam.page:
		return
	stage.slash(feint)
	_feedback = words.wound if run.fire(stage.clock, feint) else words.miss
	if run.page != run.book.exam.page:
		_commit()
	else:
		_render()


func _choose(index: int) -> void:
	if run.choose(index):
		_commit()


func _commit() -> void:
	_menu = ""
	_feedback = ""
	if run.page == run.book.exam.page or run.current().has("steps"):
		stage.clock = 0.0
	_save()
	_render()


func _undo() -> void:
	run.back()
	_commit()


func _retry_exam() -> void:
	run.restore(run.history)
	_commit()


func _retry_nights() -> void:
	while not run.current().get("result",false) and not run.history.is_empty():
		run.back()
	_choose(0)


func _reset() -> void:
	run.restore([])
	_locked = false
	_commit()


func _open(mode: String) -> void:
	_menu = mode
	_render()


func _overlay() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color("040b10bd")
	shade.size = stage.size
	_layer.add_child(shade)
	var is_main_menu: bool = _menu == "menu"
	var panel: Panel = Panel.new()
	panel.position = Vector2(365, 118 if is_main_menu else 175)
	panel.size = Vector2(550, 484 if is_main_menu else 370)
	panel.add_theme_stylebox_override("panel", _box(INK, Color("a48c61")))
	_layer.add_child(panel)
	if is_main_menu:
		_label(words.volume, 418, 138, 438, 56, 34, GOLD, true)
		_button(words.close, 419, 206, 442, 50, _open.bind(""), true)
		_button(str(words.get("village", "古月山寨 · 2.5D自由探索")), 419, 270, 442, 50, _go_scene.bind(VILLAGE))
		_button(words.old, 419, 334, 442, 50, _old)
		_button(str(words.get("world", "南疆大地图模拟（含任务寻路）")), 419, 398, 442, 50, _go_scene.bind(WORLD))
		_button(words.reset, 419, 462, 442, 50, _open.bind("reset"))
		return
	var reset: bool = _menu == "reset"
	_label(words.restart_prompt if reset else words.memory,418,210,440,70,36,GOLD,true)
	var msg: Label = _label(words.reset_note if reset else run.current().hint,420,283,440,129,21,PAPER)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(words.cancel if reset else words.close,419,444,201,53,_open.bind(""),true)
	if reset:
		_button(words.confirm,645,444,213,53,_reset)


func _go_scene(path: String) -> void:
	_save()
	if get_tree() != null and get_tree().current_scene == self and ResourceLoader.exists(path):
		get_tree().change_scene_to_file(path)


func _old() -> void:
	_go_scene(OLD)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not is_visible_in_tree():
		return
	if event.keycode == KEY_ESCAPE:
		_open("menu" if _menu.is_empty() else "")
	elif not _menu.is_empty():
		return
	elif event.keycode == KEY_SPACE and _counter != null:
		_shoot()
	elif event.keycode == KEY_BACKSPACE:
		_undo()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_3:
		var index: int = event.keycode - KEY_1
		if index < _keys.size() and not _keys[index].disabled:
			_keys[index].pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
