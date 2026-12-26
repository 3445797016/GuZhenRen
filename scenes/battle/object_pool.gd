class_name ObjectPool
extends RefCounted
## 通用节点对象池：复用敌人、投射物、经验珠与伤害飘字，避免频繁创建/销毁与孤儿节点。

var _parent: Node = null
var _factory: Callable = Callable()
var _idle: Array[Node] = []
var _active: Array[Node] = []


## 初始化对象池并可选预热指定数量的实例。
func setup(parent: Node, factory: Callable, prewarm_count: int = 0) -> void:
	_parent = parent
	_factory = factory
	_idle.clear()
	_active.clear()
	for _i: int in range(maxi(0, prewarm_count)):
		var inst: Node = _create_instance()
		if inst != null:
			_deactivate(inst)
			_idle.append(inst)


## 从池中取出一个可用节点（空闲池为空时自动扩容创建）。
func acquire() -> Node:
	var inst: Node = null
	while not _idle.is_empty():
		var cand: Node = _idle.pop_back() as Node
		if is_instance_valid(cand):
			inst = cand
			break
	if inst == null:
		inst = _create_instance()
	if inst == null:
		return null
	_activate(inst)
	_active.append(inst)
	return inst


## 将活动节点归还至空闲池。
func release(inst: Node) -> void:
	if inst == null or not is_instance_valid(inst):
		return
	var idx: int = _active.find(inst)
	if idx >= 0:
		_active.remove_at(idx)
	_deactivate(inst)
	if not _idle.has(inst):
		_idle.append(inst)


## 一键回收全部活动节点（用于重开局）。
func release_all() -> void:
	for i: int in range(_active.size() - 1, -1, -1):
		var inst: Node = _active[i]
		if is_instance_valid(inst):
			_deactivate(inst)
			_idle.append(inst)
	_active.clear()


## 销毁池内全部节点（用于场景退出清理，防止孤儿节点）。
func dispose_all() -> void:
	for inst: Node in _active:
		if is_instance_valid(inst):
			inst.queue_free()
	for inst: Node in _idle:
		if is_instance_valid(inst):
			inst.queue_free()
	_active.clear()
	_idle.clear()


## 返回当前处于激活状态的节点数组（浅拷贝，便于遍历中安全回收）。
func get_active_items() -> Array[Node]:
	return _active.duplicate()


## 返回对象池统计信息。
func get_stats() -> Dictionary:
	return {
		"active": _active.size(),
		"idle": _idle.size(),
		"total": _active.size() + _idle.size(),
	}


func _create_instance() -> Node:
	if not _factory.is_valid() or _parent == null:
		return null
	var inst: Node = _factory.call() as Node
	if inst == null:
		return null
	_parent.add_child(inst)
	return inst


func _activate(inst: Node) -> void:
	if inst is CanvasItem:
		(inst as CanvasItem).visible = true
	elif inst is Node3D:
		(inst as Node3D).visible = true
	inst.set_process(true)
	if inst.has_method("on_pool_acquire"):
		inst.call("on_pool_acquire")


func _deactivate(inst: Node) -> void:
	if inst.has_method("on_pool_release"):
		inst.call("on_pool_release")
	if inst is CanvasItem:
		(inst as CanvasItem).visible = false
	elif inst is Node3D:
		(inst as Node3D).visible = false
	inst.set_process(false)
