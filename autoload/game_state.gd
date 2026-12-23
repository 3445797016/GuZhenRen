extends Node
## 全局运行时状态单例（阶段 1 空壳；阶段 3/7/8 接入模拟与存档/轮回流程）。

var world_seed: int = 0
var is_run_active: bool = false


## 重置壳状态到初始值。
func reset_shell() -> void:
	world_seed = 0
	is_run_active = false
