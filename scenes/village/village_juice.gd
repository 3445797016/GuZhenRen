class_name VillageJuice
extends RefCounted
## 古月山寨相机震屏与纯视觉顿帧状态机（纯视觉计算，不影响模拟逻辑与确定性 Rng）。

const MAX_SHAKE: float = 1.0
const MAX_HITSTOP: float = 0.09
const SHAKE_DECAY: float = 3.8
const SHAKE_AMP_MAX: float = 0.42

var hitstop: float = 0.0
var shake: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_val: int = 20261230) -> void:
	_rng.seed = seed_val


## 叠加震屏强度与纯视觉顿帧时长（自动限制在安全上限内）。
func trigger(shake_amount: float, hitstop_sec: float = 0.0) -> void:
	shake = clampf(maxf(shake, shake_amount), 0.0, MAX_SHAKE)
	hitstop = clampf(maxf(hitstop, hitstop_sec), 0.0, MAX_HITSTOP)


## 推进震屏衰减并将偏移应用到相机 h_offset / v_offset。
func step_shake(cam: Camera3D, dt: float) -> void:
	if shake <= 0.005:
		shake = 0.0
		if cam != null:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		return
	var amp: float = shake * shake * SHAKE_AMP_MAX
	if cam != null:
		cam.h_offset = _rng.randf_range(-amp, amp)
		cam.v_offset = _rng.randf_range(-amp, amp)
	shake = maxf(0.0, shake - maxf(0.0, dt) * SHAKE_DECAY)


## 消费本帧纯视觉顿帧；返回 true 表示当前帧处于顿帧定格中。
func consume_hitstop(dt: float) -> bool:
	if hitstop <= 0.0:
		return false
	hitstop = maxf(0.0, hitstop - maxf(0.0, dt))
	return true


## 立即清空震屏与顿帧并把相机偏移归零。
func reset(cam: Camera3D) -> void:
	shake = 0.0
	hitstop = 0.0
	if cam != null:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
