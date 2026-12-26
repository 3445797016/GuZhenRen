class_name LobbyCourtyard3D
extends Node3D
## 3D 透视石砖庭院场景构建器：带立面厚度的抬高悬崖石台、石栏、四角暖灯、远山剪影与雾气带。

const COURTYARD_W: float = 10.80 # 1080 px * 0.01
const COURTYARD_D: float = 6.40  # 640 px * 0.01

var _mist_planes: Array[MeshInstance3D] = []
var _clock: float = 0.0


func _ready() -> void:
	_build_platform()
	_build_ground_decals()
	_build_railings()
	_build_corner_lanterns()
	_build_surrounding_scenery()


func _process(delta: float) -> void:
	_clock += delta
	for i: int in range(_mist_planes.size()):
		var mp: MeshInstance3D = _mist_planes[i]
		var base_x: float = float(mp.get_meta("base_x", 0.0))
		var speed: float = float(mp.get_meta("speed", 0.25))
		var amp: float = float(mp.get_meta("amp", 0.8))
		mp.position.x = base_x + sin(_clock * speed + float(i) * 1.9) * amp


func _build_platform() -> void:
	var stone_tex: ImageTexture = BillboardTextureFactory.get_stone_paver_texture()
	var cliff_tex: ImageTexture = BillboardTextureFactory.get_cliff_wall_texture()

	# 石台主顶面（顶面 y = 0.0，厚度 0.90m 向下延伸至 -0.90m）
	var top_mat: StandardMaterial3D = StandardMaterial3D.new()
	top_mat.albedo_texture = stone_tex
	top_mat.uv1_scale = Vector3(4.5, 2.7, 1.0)
	top_mat.roughness = 0.88
	top_mat.metallic = 0.05

	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	floor_mi.name = "CourtyardFloor"
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(COURTYARD_W, COURTYARD_D)
	floor_mi.mesh = floor_mesh
	floor_mi.material_override = top_mat
	floor_mi.position = Vector3(0.0, Render3DCoord.LAYER_GROUND, 0.0)
	add_child(floor_mi)

	# 抬高石台四侧立面（y: -0.95..0.0）
	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_texture = cliff_tex
	wall_mat.uv1_scale = Vector3(6.0, 1.0, 1.0)
	wall_mat.roughness = 0.95

	var plinth: MeshInstance3D = MeshInstance3D.new()
	plinth.name = "CourtyardPlinth"
	var pbox: BoxMesh = BoxMesh.new()
	pbox.size = Vector3(COURTYARD_W + 0.16, 0.95, COURTYARD_D + 0.16)
	plinth.mesh = pbox
	plinth.material_override = wall_mat
	plinth.position = Vector3(0.0, -0.478, 0.0)
	add_child(plinth)

	# 深层悬崖基岩（y: -3.0..-0.95），防止俯仰旋转露底
	var deep_mat: StandardMaterial3D = StandardMaterial3D.new()
	deep_mat.albedo_color = Color(0.045, 0.082, 0.072, 1.0)
	deep_mat.roughness = 1.0
	var deep_rock: MeshInstance3D = MeshInstance3D.new()
	deep_rock.name = "CliffFoundation"
	var dbox: BoxMesh = BoxMesh.new()
	dbox.size = Vector3(COURTYARD_W - 0.35, 2.05, COURTYARD_D - 0.35)
	deep_rock.mesh = dbox
	deep_rock.material_override = deep_mat
	deep_rock.position = Vector3(0.0, -1.975, 0.0)
	add_child(deep_rock)

	# 四周金铜压边石檐
	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.50, 0.45, 0.28, 1.0)
	trim_mat.roughness = 0.55
	trim_mat.metallic = 0.28

	var cap_specs: Array[Array] = [
		[Vector3(COURTYARD_W + 0.28, 0.08, 0.16), Vector3(0.0, -0.02, -COURTYARD_D * 0.5 - 0.06)],
		[Vector3(COURTYARD_W + 0.28, 0.08, 0.16), Vector3(0.0, -0.02, COURTYARD_D * 0.5 + 0.06)],
		[Vector3(0.16, 0.08, COURTYARD_D + 0.24), Vector3(-COURTYARD_W * 0.5 - 0.06, -0.02, 0.0)],
		[Vector3(0.16, 0.08, COURTYARD_D + 0.24), Vector3(COURTYARD_W * 0.5 + 0.06, -0.02, 0.0)],
	]
	for spec: Array in cap_specs:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = spec[0] as Vector3
		mi.mesh = bm
		mi.material_override = trim_mat
		mi.position = spec[1] as Vector3
		add_child(mi)


func _build_ground_decals() -> void:
	# 南北轴线引道（通往试炼之门，y = LAYER_PATH）
	var path_mat: StandardMaterial3D = StandardMaterial3D.new()
	path_mat.albedo_color = Color(0.46, 0.42, 0.27, 0.36)
	path_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	path_mat.render_priority = 0
	var path_mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(0.42, 3.60)
	path_mi.mesh = pm
	path_mi.material_override = path_mat
	path_mi.position = Vector3(0.0, Render3DCoord.LAYER_PATH, -0.55)
	add_child(path_mi)

	# 中央青铜八角阵纹（缩窄并南移至 z = 0.72，与试炼之门阵垫保持 0.6m 净距，零重叠）
	var rune_mat: StandardMaterial3D = StandardMaterial3D.new()
	rune_mat.albedo_texture = BillboardTextureFactory.get_rune_ring_texture()
	rune_mat.albedo_color = Color(0.92, 0.90, 0.80, 0.62)
	rune_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune_mat.render_priority = 3
	var rune_mi: MeshInstance3D = MeshInstance3D.new()
	rune_mi.name = "CentralRune"
	var rm: PlaneMesh = PlaneMesh.new()
	rm.size = Vector2(1.88, 1.88)
	rune_mi.mesh = rm
	rune_mi.material_override = rune_mat
	rune_mi.position = Vector3(0.0, Render3DCoord.LAYER_RUNE, 0.72)
	add_child(rune_mi)


func _build_railings() -> void:
	var rail_mat: StandardMaterial3D = StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.16, 0.24, 0.21, 1.0)
	rail_mat.roughness = 0.85
	var cap_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.26, 0.35, 0.30, 1.0)
	cap_mat.roughness = 0.72

	# 北侧围墙（分段留出牌坊位置）
	for sx: float in [-3.45, 3.45]:
		_add_box(Vector3(3.75, 0.56, 0.28), Vector3(sx, 0.28, -COURTYARD_D * 0.5 - 0.04), rail_mat)
		_add_box(Vector3(3.85, 0.09, 0.34), Vector3(sx, 0.60, -COURTYARD_D * 0.5 - 0.04), cap_mat)
	# 左右低矮石栏
	for side: float in [-1.0, 1.0]:
		var rx: float = side * (COURTYARD_W * 0.5 + 0.04)
		_add_box(Vector3(0.22, 0.34, COURTYARD_D - 0.8), Vector3(rx, 0.17, 0.0), rail_mat)
		_add_box(Vector3(0.28, 0.07, COURTYARD_D - 0.7), Vector3(rx, 0.37, 0.0), cap_mat)
		for pz: float in [-3.15, -1.05, 1.05, 3.15]:
			_add_box(Vector3(0.32, 0.54, 0.32), Vector3(rx, 0.27, pz), cap_mat)


func _build_corner_lanterns() -> void:
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.18, 0.25, 0.22, 1.0)
	stone_mat.roughness = 0.82
	var cap_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.46, 0.39, 0.24, 1.0)
	cap_mat.roughness = 0.55
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.84, 0.45, 1.0)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.72, 0.28, 1.0)
	core_mat.emission_energy_multiplier = 2.1

	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_texture = BillboardTextureFactory.get_lamp_glow_texture()
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.render_priority = 2

	var corners: Array[Vector3] = [
		Vector3(-COURTYARD_W * 0.5 + 0.48, 0.0, -COURTYARD_D * 0.5 + 0.48),
		Vector3(COURTYARD_W * 0.5 - 0.48, 0.0, -COURTYARD_D * 0.5 + 0.48),
		Vector3(-COURTYARD_W * 0.5 + 0.48, 0.0, COURTYARD_D * 0.5 - 0.42),
		Vector3(COURTYARD_W * 0.5 - 0.48, 0.0, COURTYARD_D * 0.5 - 0.42),
	]
	for idx: int in range(corners.size()):
		var c: Vector3 = corners[idx]
		var lamp: Node3D = Node3D.new()
		lamp.name = "CornerLantern_%d" % idx
		lamp.position = c
		add_child(lamp)
		_add_box_to(lamp, Vector3(0.34, 0.14, 0.34), Vector3(0.0, 0.07, 0.0), stone_mat)
		_add_box_to(lamp, Vector3(0.16, 0.52, 0.16), Vector3(0.0, 0.40, 0.0), stone_mat)
		_add_box_to(lamp, Vector3(0.26, 0.24, 0.26), Vector3(0.0, 0.78, 0.0), core_mat)
		_add_box_to(lamp, Vector3(0.42, 0.10, 0.42), Vector3(0.0, 0.95, 0.0), cap_mat)
		_add_box_to(lamp, Vector3(0.18, 0.09, 0.18), Vector3(0.0, 1.04, 0.0), cap_mat)

		# 地面暖光贴花
		var gm: MeshInstance3D = MeshInstance3D.new()
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(1.9, 1.9)
		gm.mesh = pm
		gm.material_override = glow_mat
		gm.position = Vector3(0.0, Render3DCoord.LAYER_LAMP_GLOW, 0.0)
		lamp.add_child(gm)

		# 无阴影轻量暖点光（gl_compatibility 下 4 盏低半径点光成本很低）
		var ol: OmniLight3D = OmniLight3D.new()
		ol.position = Vector3(0.0, 0.92, 0.0)
		ol.light_color = Color(1.0, 0.76, 0.36, 1.0)
		ol.light_energy = 1.15
		ol.omni_range = 3.5
		ol.omni_attenuation = 1.5
		ol.shadow_enabled = false
		lamp.add_child(ol)


func _build_surrounding_scenery() -> void:
	# 远山墨绿峰峦剪影（环绕北/西北/东北方向）
	var ridge_specs: Array[Array] = [
		[Vector3(0.0, 1.35, -12.8), Vector2(22.0, 9.2), 0.0, 0],
		[Vector3(-10.5, 0.95, -9.8), Vector2(15.0, 7.6), 34.0, 1],
		[Vector3(10.5, 0.95, -9.8), Vector2(15.0, 7.6), -34.0, 2],
		[Vector3(-13.8, -0.2, -1.8), Vector2(13.0, 6.2), 72.0, 1],
		[Vector3(13.8, -0.2, -1.8), Vector2(13.0, 6.2), -72.0, 0],
	]
	for spec: Array in ridge_specs:
		var sp: Sprite3D = Sprite3D.new()
		sp.texture = BillboardTextureFactory.get_mountain_ridge_texture(int(spec[3]))
		sp.pixel_size = 0.042
		sp.position = spec[0] as Vector3
		sp.rotation_degrees = Vector3(0.0, float(spec[2]), 0.0)
		sp.modulate = Color(0.82, 0.92, 0.88, 0.85)
		sp.shaded = false
		sp.double_sided = true
		add_child(sp)

	# 悬崖外围多层圆润苍松剪影（3 种变体 + 错落高低/大小/深浅色调，垂直站立融入山雾）
	var pine_positions: Array[Array] = [
		[Vector3(-6.9, -0.95, -4.6), 0, 1.38, Color(0.84, 0.94, 0.88, 1.0)],
		[Vector3(-7.9, -1.25, -1.6), 1, 1.12, Color(0.70, 0.84, 0.78, 1.0)],
		[Vector3(-6.7, -1.35, 1.8), 2, 0.96, Color(0.62, 0.78, 0.72, 1.0)],
		[Vector3(6.9, -0.95, -4.6), 2, 1.42, Color(0.84, 0.94, 0.88, 1.0)],
		[Vector3(8.0, -1.20, -1.4), 0, 1.15, Color(0.72, 0.86, 0.80, 1.0)],
		[Vector3(6.8, -1.35, 1.9), 1, 0.92, Color(0.60, 0.76, 0.70, 1.0)],
		[Vector3(-4.9, -1.30, -6.1), 1, 1.52, Color(0.76, 0.88, 0.84, 1.0)],
		[Vector3(5.0, -1.30, -6.0), 0, 1.46, Color(0.74, 0.86, 0.82, 1.0)],
		[Vector3(-3.0, -1.55, -7.2), 2, 1.28, Color(0.58, 0.74, 0.68, 1.0)],
		[Vector3(3.1, -1.55, -7.1), 1, 1.24, Color(0.58, 0.74, 0.68, 1.0)],
	]
	for p: Array in pine_positions:
		var pine: Sprite3D = Sprite3D.new()
		var ptex: ImageTexture = BillboardTextureFactory.get_pine_silhouette_texture(int(p[1]))
		var sc: float = float(p[2])
		pine.texture = ptex
		pine.pixel_size = (2.85 * sc) / float(ptex.get_height())
		pine.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		pine.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		pine.centered = true
		pine.modulate = p[3] as Color
		pine.position = (p[0] as Vector3) + Vector3(0.0, 1.42 * sc, 0.0)
		pine.shaded = false
		add_child(pine)

	# 悬崖下方缓慢漂浮的暗绿山雾带
	var mist_mat: StandardMaterial3D = StandardMaterial3D.new()
	mist_mat.albedo_color = Color(0.11, 0.22, 0.19, 0.18)
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.render_priority = -1
	var mist_specs: Array[Array] = [
		[Vector3(-2.0, -1.35, -5.6), Vector2(18.0, 6.0), 0.18, 1.2],
		[Vector3(2.2, -1.65, 5.2), Vector2(17.0, 5.5), 0.14, 1.0],
	]
	for ms: Array in mist_specs:
		var mp: MeshInstance3D = MeshInstance3D.new()
		var qm: PlaneMesh = PlaneMesh.new()
		qm.size = ms[1] as Vector2
		mp.mesh = qm
		mp.material_override = mist_mat
		var base_pos: Vector3 = ms[0] as Vector3
		mp.position = base_pos
		mp.set_meta("base_x", base_pos.x)
		mp.set_meta("speed", float(ms[2]))
		mp.set_meta("amp", float(ms[3]))
		add_child(mp)
		_mist_planes.append(mp)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	_add_box_to(self, size, pos, mat)


func _add_box_to(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
