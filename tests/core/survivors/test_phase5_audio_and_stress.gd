extends GutTest
## Phase 5 测试：程序化音效单例（静音/音量/节流）、120+敌人/60+投射物同屏压测、低血警示与默认入口冒烟。


func test_audio_manager_procedural_sfx_and_mute_throttle() -> void:
	assert_not_null(AudioManager, "AudioManager 自动加载单例应已注册")
	var names: Array[String] = AudioManager.get_sfx_names()
	for required: String in [
		"ui_click", "cast_moon", "cast_ice", "cast_blood",
		"hit", "crit_hit", "pickup_xp", "level_up",
		"player_hurt", "victory", "defeat",
	]:
		assert_true(names.has(required), "应合成程序化音效：%s" % required)

	var prev_vol: float = AudioManager.get_master_volume()
	AudioManager.set_master_volume(0.0)
	assert_true(AudioManager.is_muted())
	assert_false(AudioManager.play("ui_click"), "静音时不应触发播放")

	AudioManager.set_master_volume(0.75)
	assert_false(AudioManager.is_muted())
	var first_ok: bool = AudioManager.play("hit")
	assert_true(first_ok, "首次播放应成功")
	var second_throttled: bool = AudioManager.play("hit")
	assert_false(second_throttled, "同帧连续播放应被节流防爆音")
	AudioManager.set_master_volume(prev_vol)


func test_low_hp_vignette_and_touch_default() -> void:
	var vig: LowHpVignette = LowHpVignette.new()
	add_child_autofree(vig)
	vig.set_hp_ratio(0.8)
	assert_false(vig.visible)
	vig.set_hp_ratio(0.2)
	assert_true(vig.visible)
	assert_gt(vig.intensity, 0.25)

	var meta: MetaProgress = MetaProgress.new()
	assert_true(bool(meta.settings.get("touch_controls", false)), "默认应开启触控虚拟摇杆以便双端开箱可用")


func test_stress_120_enemies_and_60_projectiles_no_nan_healthy_time() -> void:
	var t0_usec: int = Time.get_ticks_usec()
	var enemy_count: int = 128
	var proj_count: int = 64

	var positions: Array[Vector2] = []
	var radii: Array[float] = []
	var projs: Array[Vector2] = []
	var proj_dirs: Array[Vector2] = []

	for i: int in range(enemy_count):
		var ang: float = float(i) * TAU / float(enemy_count)
		var r: float = 120.0 + float(i % 5) * 32.0
		positions.append(Vector2(cos(ang), sin(ang)) * r)
		radii.append(14.0 if i % 3 != 0 else 18.0)
	for j: int in range(proj_count):
		var ang2: float = float(j) * TAU / float(proj_count)
		projs.append(Vector2.ZERO)
		proj_dirs.append(Vector2(cos(ang2), sin(ang2)))

	var player_pos: Vector2 = Vector2.ZERO
	var dt: float = 1.0 / 60.0
	var hits: int = 0
	for _frame: int in range(15):
		for i: int in range(enemy_count):
			var to_p: Vector2 = player_pos - positions[i]
			var d: float = to_p.length()
			var chase: Vector2 = to_p / d if d > 0.001 else Vector2.ZERO
			var sep: Vector2 = SurvivorCombatMath.compute_separation(i, positions[i], radii[i], positions, radii, 130.0)
			var next_p: Vector2 = positions[i] + (chase * 95.0 + sep) * dt
			assert_false(is_nan(next_p.x) or is_nan(next_p.y), "敌人坐标不得出现 NaN")
			assert_false(is_inf(next_p.x) or is_inf(next_p.y), "敌人坐标不得出现 Inf")
			positions[i] = next_p
		for j: int in range(proj_count):
			projs[j] += proj_dirs[j] * 480.0 * dt
			for i: int in range(enemy_count):
				if projs[j].distance_squared_to(positions[i]) <= 900.0:
					hits += 1

	var elapsed_ms: float = float(Time.get_ticks_usec() - t0_usec) / 1000.0
	assert_gt(hits, 0, "64 枚投射物应命中密集敌群")
	assert_lt(elapsed_ms, 1500.0, "15 帧 128 敌 + 64 投射物压测耗时应健康（实测 %.1f ms）" % elapsed_ms)
	gut.p("压测完成：128 敌 + 64 投射物 × 15 帧，命中 %d 次，总耗时 %.2f ms" % [hits, elapsed_ms])


func test_default_main_scene_and_legacy_scene_instantiate_cleanly() -> void:
	assert_true(ResourceLoader.exists("res://scenes/render3d/lobby_3d.tscn"))
	assert_eq(str(ProjectSettings.get_setting("application/run/main_scene")), "res://scenes/qingmao/qingmao.tscn")
	var lobby: Node = (load("res://scenes/lobby/survivor_lobby.tscn") as PackedScene).instantiate()
	add_child_autofree(lobby)
	var battle: Node = (load("res://scenes/battle/survivor_battle.tscn") as PackedScene).instantiate()
	add_child_autofree(battle)
	var legacy: Node = (load("res://ui/main.tscn") as PackedScene).instantiate()
	add_child_autofree(legacy)
	await get_tree().process_frame
	assert_not_null(lobby)
	assert_not_null(battle)
	assert_not_null(legacy)
