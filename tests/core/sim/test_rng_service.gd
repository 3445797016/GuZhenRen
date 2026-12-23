extends GutTest
## RngService 与 Rng autoload 的确定性、流隔离与序列化测试。


func test_same_seed_produces_identical_sequence() -> void:
	var a: RngService = RngService.new(20261223)
	var b: RngService = RngService.new(20261223)

	var seq_a_int: Array[int] = []
	var seq_b_int: Array[int] = []
	var seq_a_float: Array[float] = []
	var seq_b_float: Array[float] = []

	for _i: int in range(20):
		seq_a_int.append(a.randi_range("world", 1, 1000))
		seq_b_int.append(b.randi_range("world", 1, 1000))
		seq_a_float.append(a.randf("combat"))
		seq_b_float.append(b.randf("combat"))

	assert_eq(seq_a_int, seq_b_int, "同一种子同一随机流应产生完全一致的整数序列")
	assert_eq(seq_a_float, seq_b_float, "同一种子同一随机流应产生完全一致的浮点序列")


func test_different_seeds_diverge() -> void:
	var a: RngService = RngService.new(1001)
	var b: RngService = RngService.new(1002)

	var seq_a: Array[int] = []
	var seq_b: Array[int] = []
	for _i: int in range(10):
		seq_a.append(a.randi_range("world", 0, 100000))
		seq_b.append(b.randi_range("world", 0, 100000))

	assert_ne(seq_a, seq_b, "不同种子应产生不同序列")


func test_streams_do_not_interfere() -> void:
	var baseline: RngService = RngService.new(777)
	var interleaved: RngService = RngService.new(777)

	# 仅推进 combat 流。
	var base_combat: Array[int] = []
	for _i: int in range(15):
		base_combat.append(baseline.randi_range("combat", 0, 9999))

	# 在调用 combat 之间大量穿插其他命名流。
	var mixed_combat: Array[int] = []
	for i: int in range(15):
		interleaved.randi_range("ai", 0, 100)
		if i % 2 == 0:
			interleaved.randf("loot")
			interleaved.chance("event", 0.5)
		mixed_combat.append(interleaved.randi_range("combat", 0, 9999))

	assert_eq(base_combat, mixed_combat, "其他随机流的调用不得影响 combat 流的输出序列")


func test_stream_creation_order_independent() -> void:
	var first_a: RngService = RngService.new(42)
	var first_b: RngService = RngService.new(42)

	var val_a1: int = first_a.randi_range("alpha", 0, 100000)
	var _unused_b1: int = first_a.randi_range("beta", 0, 100000)

	var _unused_b2: int = first_b.randi_range("beta", 0, 100000)
	var val_a2: int = first_b.randi_range("alpha", 0, 100000)

	assert_eq(val_a1, val_a2, "随机流结果应与流创建先后顺序无关")


func test_serialization_roundtrip_via_json_preserves_sequence() -> void:
	var original: RngService = RngService.new(987654321)
	for _i: int in range(7):
		original.randi_range("world", 0, 500)
		original.randf("ai")

	# 经过 JSON 字符串往返，确保 64 位随机状态无精度丢失。
	var json_text: String = JSON.stringify(original.to_dict())
	var parsed: Variant = JSON.parse_string(json_text)
	assert_true(parsed is Dictionary, "序列化结果经 JSON 解析后应为 Dictionary")

	var restored: RngService = RngService.new(0)
	restored.from_dict(parsed as Dictionary)

	var orig_next: Array[int] = []
	var rest_next: Array[int] = []
	for _i: int in range(20):
		orig_next.append(original.randi_range("world", 0, 100000))
		orig_next.append(original.randi_range("ai", 0, 100000))
		rest_next.append(restored.randi_range("world", 0, 100000))
		rest_next.append(restored.randi_range("ai", 0, 100000))

	assert_eq(orig_next, rest_next, "JSON 往返恢复后的后续随机序列必须完全一致")


func test_shuffle_and_weighted_pick_are_deterministic() -> void:
	var a: RngService = RngService.new(555)
	var b: RngService = RngService.new(555)

	var arr_a: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	var arr_b: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	a.shuffle_array("deck", arr_a)
	b.shuffle_array("deck", arr_b)
	assert_eq(arr_a, arr_b, "shuffle_array 在同一种子下应产生相同顺序")

	var weights: Array[float] = [30.0, 40.0, 24.0, 6.0]
	var picks_a: Array[int] = []
	var picks_b: Array[int] = []
	for _i: int in range(12):
		var idx_a: int = a.pick_weighted_index("talent", weights)
		var idx_b: int = b.pick_weighted_index("talent", weights)
		assert_true(idx_a >= 0 and idx_a < weights.size(), "加权抽取下标应越界安全")
		picks_a.append(idx_a)
		picks_b.append(idx_b)
	assert_eq(picks_a, picks_b, "pick_weighted_index 在同一种子下应一致")
	assert_eq(a.pick_weighted_index("talent", [0.0, 0.0]), -1, "全零权重应返回 -1")


func test_rng_autoload_delegates_consistently() -> void:
	Rng.reseed(314159)
	var from_autoload: Array[int] = []
	for _i: int in range(8):
		from_autoload.append(Rng.randi_range("world", 0, 10000))

	var direct: RngService = RngService.new(314159)
	var from_direct: Array[int] = []
	for _i: int in range(8):
		from_direct.append(direct.randi_range("world", 0, 10000))

	assert_eq(from_autoload, from_direct, "Rng autoload 应与同种子 RngService 输出完全一致")
