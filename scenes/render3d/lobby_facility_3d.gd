class_name LobbyFacility3D
extends Node3D
## 3D 营地大厅可交互设施节点（立体牌坊试炼之门、图鉴/道心石碑、炼蛊台、传功长老纸片人）。

var facility_id: String = ""
var display_name: String = ""
var kind: String = "stele" # gate | codex | heart | alchemy | npc
var logic_pos: Vector2 = Vector2.ZERO
var trigger_radius: float = 95.0
var is_highlighted: bool = false
var label_height_y: float = 1.65

var _interact_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _vortex_mi: MeshInstance3D = null
var _ember_mi: MeshInstance3D = null
var _npc_sprite: Sprite3D = null
var _pulse: float = 0.0


func setup(p_id: String, p_name: String, p_kind: String, p_logic_pos: Vector2, p_radius: float = 95.0) -> void:
	facility_id = p_id
	display_name = p_name
	kind = p_kind
	logic_pos = p_logic_pos
	trigger_radius = p_radius
	position = Render3DCoord.to_world(p_logic_pos, 0.0)
	_build_visual()


func set_highlighted(on: bool) -> void:
	is_highlighted = on
	if _interact_ring != null:
		_interact_ring.visible = on


func get_label_world_pos() -> Vector3:
	return position + Vector3(0.0, label_height_y, 0.0)


func _process(delta: float) -> void:
	_pulse += delta * 2.4
	if _interact_ring != null and is_highlighted and _ring_mat != null:
		var s: float = 1.0 + 0.05 * sin(_pulse * 1.8)
		_interact_ring.scale = Vector3(s, 1.0, s)
		_interact_ring.rotation.y += delta * 0.45
		_ring_mat.albedo_color = Color(1.0, 0.90, 0.56, 0.72 + 0.25 * sin(_pulse * 2.0))
	if _vortex_mi != null:
		_vortex_mi.rotation.z += delta * 0.55
		var vs: float = 1.0 + 0.04 * sin(_pulse)
		_vortex_mi.scale = Vector3(vs, vs, 1.0)
	if _ember_mi != null:
		var es: float = 1.0 + 0.14 * sin(_pulse * 2.3)
		_ember_mi.scale = Vector3(es, es, es)
	if _npc_sprite != null:
		_npc_sprite.position.y = 0.80 + sin(_pulse * 0.9) * 0.025


func _build_visual() -> void:
	# 脚底椭圆接触阴影（y = LAYER_SHADOW）
	var sh_mat: StandardMaterial3D = StandardMaterial3D.new()
	sh_mat.albedo_texture = BillboardTextureFactory.get_shadow_ellipse_texture()
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.render_priority = 1
	var sh_mi: MeshInstance3D = MeshInstance3D.new()
	var sh_pm: PlaneMesh = PlaneMesh.new()
	var sh_sz: float = 2.05 if kind == "gate" else 1.25
	sh_pm.size = Vector2(sh_sz, sh_sz * 0.65)
	sh_mi.mesh = sh_pm
	sh_mi.material_override = sh_mat
	sh_mi.position = Vector3(0.0, Render3DCoord.LAYER_SHADOW, 0.05)
	add_child(sh_mi)

	# 靠近高亮交互金环（y = LAYER_INTERACT）
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_texture = BillboardTextureFactory.get_interact_ring_texture()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.render_priority = 4
	_interact_ring = MeshInstance3D.new()
	var rpm: PlaneMesh = PlaneMesh.new()
	var ring_d: float = 2.25 if kind == "gate" else 1.50
	rpm.size = Vector2(ring_d, ring_d)
	_interact_ring.mesh = rpm
	_interact_ring.material_override = _ring_mat
	_interact_ring.position = Vector3(0.0, Render3DCoord.LAYER_INTERACT, 0.0)
	_interact_ring.visible = false
	add_child(_interact_ring)

	match kind:
		"gate":
			_build_trial_gate()
			label_height_y = 2.66
		"codex":
			_build_stele(Color(0.18, 0.34, 0.38, 1.0), "codex")
			label_height_y = 1.62
		"heart":
			_build_stele(Color(0.28, 0.30, 0.19, 1.0), "heart")
			label_height_y = 1.62
		"alchemy":
			_build_alchemy_altar()
			label_height_y = 1.48
		"npc":
			_build_elder_npc()
			label_height_y = 1.72


func _build_trial_gate() -> void:
	var stone_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.24, 0.21, 1.0), 0.85, 0.08)
	var light_stone: StandardMaterial3D = _make_mat(Color(0.25, 0.35, 0.30, 1.0), 0.78, 0.10)
	var gold_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.70, 0.38, 1.0), 0.45, 0.40)
	var roof_mat: StandardMaterial3D = _make_mat(Color(0.12, 0.22, 0.19, 1.0), 0.72, 0.18)

	# 两级石阶底座
	_add_box(Vector3(2.45, 0.14, 0.96), Vector3(0.0, 0.07, 0.0), stone_mat)
	_add_box(Vector3(2.05, 0.14, 0.74), Vector3(0.0, 0.21, -0.02), light_stone)

	# 传送门地面阵垫（缩小并紧贴石阶前，与中央大阵纹拉开充足间距，零重叠）
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_texture = BillboardTextureFactory.get_rune_ring_texture()
	pad_mat.albedo_color = Color(0.85, 0.98, 0.90, 0.72)
	pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad_mat.render_priority = 5
	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var ppm: PlaneMesh = PlaneMesh.new()
	ppm.size = Vector2(1.12, 1.12)
	pad_mi.mesh = ppm
	pad_mi.material_override = pad_mat
	pad_mi.position = Vector3(0.0, Render3DCoord.LAYER_PORTAL_PAD, 0.76)
	add_child(pad_mi)

	# 两侧立体石柱与金箍
	for side: float in [-1.0, 1.0]:
		var px: float = side * 0.76
		_add_box(Vector3(0.28, 1.62, 0.28), Vector3(px, 1.08, -0.02), stone_mat)
		_add_box(Vector3(0.36, 0.16, 0.36), Vector3(px, 0.34, -0.02), light_stone)
		_add_box(Vector3(0.34, 0.10, 0.34), Vector3(px, 1.72, -0.02), gold_mat)

	# 横梁与牌匾
	_add_box(Vector3(2.18, 0.18, 0.30), Vector3(0.0, 1.88, -0.02), light_stone)
	_add_box(Vector3(1.10, 0.22, 0.10), Vector3(0.0, 1.88, 0.15), gold_mat)
	# 双层飞檐顶梁
	_add_box(Vector3(2.58, 0.14, 0.56), Vector3(0.0, 2.04, -0.02), roof_mat)
	_add_box(Vector3(2.00, 0.18, 0.44), Vector3(0.0, 2.20, -0.02), roof_mat)
	_add_box(Vector3(2.12, 0.06, 0.10), Vector3(0.0, 2.31, -0.02), gold_mat)
	for side: float in [-1.0, 1.0]:
		# 飞檐翘角
		var tip: MeshInstance3D = MeshInstance3D.new()
		var tb: BoxMesh = BoxMesh.new()
		tb.size = Vector3(0.36, 0.10, 0.46)
		tip.mesh = tb
		tip.material_override = gold_mat
		tip.position = Vector3(side * 1.32, 2.10, -0.02)
		tip.rotation_degrees = Vector3(0.0, 0.0, side * 18.0)
		add_child(tip)

	# 门内深青暗底（严格嵌在双柱之间，z 退后避免穿插）
	var back_mat: StandardMaterial3D = _make_mat(Color(0.04, 0.12, 0.11, 0.92), 0.95, 0.0)
	back_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.render_priority = 3
	var back_mi: MeshInstance3D = MeshInstance3D.new()
	var bqm: QuadMesh = QuadMesh.new()
	bqm.size = Vector2(1.22, 1.48)
	back_mi.mesh = bqm
	back_mi.material_override = back_mat
	back_mi.position = Vector3(0.0, 1.02, -0.06)
	add_child(back_mi)

	# 门内圆形遮罩幽青灵涡（旋转时严格保持圆形，零黑角穿帮）
	var v_mat: StandardMaterial3D = StandardMaterial3D.new()
	v_mat.albedo_texture = BillboardTextureFactory.get_portal_vortex_texture()
	v_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	v_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	v_mat.render_priority = 4
	_vortex_mi = MeshInstance3D.new()
	var vm: QuadMesh = QuadMesh.new()
	vm.size = Vector2(1.12, 1.12)
	_vortex_mi.mesh = vm
	_vortex_mi.material_override = v_mat
	_vortex_mi.position = Vector3(0.0, 1.04, 0.0)
	add_child(_vortex_mi)


func _build_stele(tint: Color, glyph_kind: String) -> void:
	var base_mat: StandardMaterial3D = _make_mat(Color(0.15, 0.22, 0.19, 1.0), 0.88, 0.05)
	var body_mat: StandardMaterial3D = _make_mat(tint, 0.78, 0.12)
	var gold_mat: StandardMaterial3D = _make_mat(Color(0.76, 0.64, 0.34, 1.0), 0.45, 0.35)

	# 石台底座
	_add_box(Vector3(0.96, 0.16, 0.56), Vector3(0.0, 0.08, 0.0), base_mat)
	_add_box(Vector3(0.76, 0.12, 0.44), Vector3(0.0, 0.22, 0.0), base_mat)
	# 立体碑身
	_add_box(Vector3(0.62, 1.06, 0.22), Vector3(0.0, 0.81, 0.0), body_mat)
	# 碑顶帽檐
	_add_box(Vector3(0.72, 0.11, 0.30), Vector3(0.0, 1.38, 0.0), gold_mat)
	_add_box(Vector3(0.46, 0.08, 0.22), Vector3(0.0, 1.47, 0.0), body_mat)

	# 碑面发光符文贴片
	var rm: StandardMaterial3D = StandardMaterial3D.new()
	rm.albedo_texture = BillboardTextureFactory.get_stele_rune_texture(glyph_kind)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.render_priority = 3
	var face: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.54, 0.92)
	face.mesh = qm
	face.material_override = rm
	face.position = Vector3(0.0, 0.82, 0.12)
	add_child(face)


func _build_alchemy_altar() -> void:
	var stone_dk: StandardMaterial3D = _make_mat(Color(0.13, 0.19, 0.17, 1.0), 0.90, 0.06)
	var stone_lt: StandardMaterial3D = _make_mat(Color(0.22, 0.30, 0.26, 1.0), 0.82, 0.08)
	var bronze_dk: StandardMaterial3D = _make_mat(Color(0.22, 0.18, 0.12, 1.0), 0.56, 0.45)
	var bronze_mat: StandardMaterial3D = _make_mat(Color(0.38, 0.29, 0.18, 1.0), 0.46, 0.50)
	var gold_mat: StandardMaterial3D = _make_mat(Color(0.82, 0.66, 0.32, 1.0), 0.40, 0.48)

	# 方正双层石质案台（与左右两座石碑气质统一）
	_add_box(Vector3(1.18, 0.14, 1.02), Vector3(0.0, 0.07, 0.0), stone_dk)
	_add_box(Vector3(0.96, 0.20, 0.82), Vector3(0.0, 0.24, 0.0), stone_lt)
	_add_box(Vector3(1.04, 0.06, 0.88), Vector3(0.0, 0.37, 0.0), gold_mat)

	# 三足矮脚青铜丹炉
	for i: int in range(3):
		var ang: float = float(i) * TAU / 3.0 + 0.5
		_add_box(Vector3(0.10, 0.18, 0.10), Vector3(cos(ang) * 0.20, 0.48, sin(ang) * 0.20), bronze_dk)

	# 炉底火槽与柔和暗火（不再是大黄球）
	var ember_mat: StandardMaterial3D = StandardMaterial3D.new()
	ember_mat.albedo_color = Color(0.96, 0.46, 0.16, 0.92)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.98, 0.38, 0.12, 1.0)
	ember_mat.emission_energy_multiplier = 1.65
	_ember_mi = MeshInstance3D.new()
	var em: CylinderMesh = CylinderMesh.new()
	em.top_radius = 0.21
	em.bottom_radius = 0.18
	em.height = 0.06
	em.radial_segments = 12
	_ember_mi.mesh = em
	_ember_mi.material_override = ember_mat
	_ember_mi.position = Vector3(0.0, 0.50, 0.0)
	add_child(_ember_mi)

	# 青铜鼎腹与双耳
	var body: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.30
	cm.bottom_radius = 0.24
	cm.height = 0.32
	cm.radial_segments = 8
	body.mesh = cm
	body.material_override = bronze_mat
	body.position = Vector3(0.0, 0.70, 0.0)
	add_child(body)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.08, 0.18, 0.10), Vector3(side * 0.32, 0.78, 0.0), gold_mat)

	# 炉口金边与矮拱炉盖
	var rim: MeshInstance3D = MeshInstance3D.new()
	var tm: CylinderMesh = CylinderMesh.new()
	tm.top_radius = 0.31
	tm.bottom_radius = 0.32
	tm.height = 0.07
	tm.radial_segments = 8
	rim.mesh = tm
	rim.material_override = gold_mat
	rim.position = Vector3(0.0, 0.89, 0.0)
	add_child(rim)

	var lid: MeshInstance3D = MeshInstance3D.new()
	var lm: CylinderMesh = CylinderMesh.new()
	lm.top_radius = 0.13
	lm.bottom_radius = 0.27
	lm.height = 0.16
	lm.radial_segments = 8
	lid.mesh = lm
	lid.material_override = bronze_dk
	lid.position = Vector3(0.0, 1.00, 0.0)
	add_child(lid)

	# 盖顶小宝珠（暗铜金）
	var knob: MeshInstance3D = MeshInstance3D.new()
	var km: SphereMesh = SphereMesh.new()
	km.radius = 0.06
	km.height = 0.12
	km.radial_segments = 10
	km.rings = 6
	knob.mesh = km
	knob.material_override = gold_mat
	knob.position = Vector3(0.0, 1.11, 0.0)
	add_child(knob)


func _build_elder_npc() -> void:
	var mat: StandardMaterial3D = _make_mat(Color(0.18, 0.28, 0.24, 1.0), 0.86, 0.08)
	var dais: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.46
	cm.height = 0.10
	cm.radial_segments = 16
	dais.mesh = cm
	dais.material_override = mat
	dais.position = Vector3(0.0, 0.05, 0.0)
	add_child(dais)

	_npc_sprite = Sprite3D.new()
	var etex: Texture2D = SurvivorAssetLoader.get_elder_texture()
	_npc_sprite.texture = etex
	var eh: float = maxf(1.0, float(etex.get_height())) if etex != null else 160.0
	_npc_sprite.pixel_size = 1.52 / eh
	_npc_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_npc_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_npc_sprite.centered = true
	_npc_sprite.position = Vector3(0.0, 0.82, 0.0)
	_npc_sprite.shaded = false
	add_child(_npc_sprite)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m
