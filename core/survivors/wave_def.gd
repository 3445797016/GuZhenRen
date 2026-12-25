class_name WaveDef
extends RefCounted
## 割草模式波次静态配置定义。

var id: String = ""
var name: String = ""
var duration_sec: float = 30.0
var spawn_interval_sec: float = 1.2
var max_alive: int = 40
var spawns: Array[Dictionary] = [] # [{enemy_id: String, weight: float, burst: int}]
var guaranteed_enemy_ids: Array[String] = [] # 进入波次立即生成的精英/Boss
var hp_scale: float = 1.0
var speed_scale: float = 1.0
var is_endless_loop: bool = false
