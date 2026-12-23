extends Node
## 配置数据库单例（阶段 1 空壳；阶段 2 接入 JSON 加载校验与类型化查询）。

var _loaded: bool = false


## 返回配置数据是否已完成加载。
func is_loaded() -> bool:
	return _loaded


## 清空已加载的配置数据。
func clear() -> void:
	_loaded = false
