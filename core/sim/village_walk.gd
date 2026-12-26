class_name VillageWalk
extends RefCounted
## 山寨步行、任务与存档。平面坐标采用米，渲染时对应世界 XZ 轴。

const FILE: String = "res://data/guyue.json"
var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")).village
var pos: Vector2
var facing: Vector2 = Vector2.DOWN
var inside: bool = false
var step: int = 0
var stones: int = 0
var power: float = 0.0
var strikes: int = 0
var seen: Array[String] = []
var trail: PackedVector2Array = []
var blocks: Array[Rect2] = []
var grid: AStarGrid2D = AStarGrid2D.new()
var _town: Rect2
var _cave: Rect2


func _init() -> void:
	pos = vec(world.spawn)
	_town = _bounds(world.bounds)
	_cave = _bounds(world.cavern)
	for a: Array in world.houses:
		if a[0] == 6:
			continue
		var w: float = a[3] * 0.43
		blocks.append(Rect2(a[1]-w, a[2]-w*0.87, 2*w, w*0.87+0.12).grow(0.24))
	for a: Array in world.blocks:
		blocks.append(Rect2(a[0],a[1],a[2],a[3]).grow(0.22))
	for a: Array in world.props:
		if a[0] in [2.0, 7.0, 8.0, 11.0]:
			blocks.append(Rect2(a[1]-0.33,a[2]-0.55,0.66,0.78))
	for a: Array in world.targets:
		blocks.append(Rect2(vec(a)-Vector2(0.4,0.4), Vector2(0.8,0.8)))
	_build_grid()


static func vec(a: Array) -> Vector2:
	return Vector2(a[0],a[1])


func _bounds(a: Array) -> Rect2:
	return Rect2(vec(a), Vector2(a[2],a[3])-vec(a))


## 边界和障碍由步行与寻路共用。
func walkable(p: Vector2) -> bool:
	if not (_cave if inside else _town).has_point(p):
		return false
	for box: Rect2 in blocks:
		if box.has_point(p):
			return false
	return true


func _build_grid() -> void:
	var area: Rect2 = _cave if inside else _town
	grid.region = Rect2i(area.position*2,area.size*2)
	grid.cell_size = Vector2(0.5,0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for box: Rect2 in blocks:
		for x: int in range(floori(box.position.x*2),ceili(box.end.x*2)+1):
			for z: int in range(floori(box.position.y*2),ceili(box.end.y*2)+1):
				var cell: Vector2i = Vector2i(x,z)
				if grid.is_in_boundsv(cell) and box.has_point(Vector2(cell)*0.5):
					grid.set_point_solid(cell)


func _cell(p: Vector2) -> Vector2i:
	var center: Vector2i = Vector2i((p*2).round())
	var best: Vector2i = Vector2i.MAX
	var dist: float = INF
	for x: int in range(-2,3):
		for y: int in range(-2,3):
			var v: Vector2i = center + Vector2i(x,y)
			if grid.is_in_boundsv(v) and not grid.is_point_solid(v):
				var d: float = p.distance_squared_to(Vector2(v)*0.5)
				if d < dist:
					best = v
					dist = d
	return best


## 寻路失败时取消旧路线。
func route(p: Vector2) -> bool:
	trail.clear()
	var a: Vector2i = _cell(pos)
	var b: Vector2i = _cell(p)
	if a == Vector2i.MAX or b == Vector2i.MAX:
		return false
	trail = grid.get_point_path(a,b)
	return not trail.is_empty()


## 以实际位移推进动画。手动输入接管自动寻路，逐轴滑动并细分防穿墙。
func move(input: Vector2, distance: float) -> Vector2:
	var start: Vector2 = pos
	if not input.is_zero_approx():
		trail.clear()
		var steps: int = maxi(1,ceili(distance / 0.16))
		var delta: Vector2 = input.limit_length() * distance / steps
		for i: int in steps:
			if walkable(pos+Vector2(delta.x,0)):
				pos.x += delta.x
			if walkable(pos+Vector2(0,delta.y)):
				pos.y += delta.y
	else:
		while distance > 0.00001 and not trail.is_empty():
			var next: Vector2 = pos.move_toward(trail[0], minf(0.12,distance))
			if not walkable(next):
				trail.clear()
				break
			distance -= pos.distance_to(next)
			pos = next
			if pos.is_equal_approx(trail[0]):
				trail.remove_at(0)
	var shift: Vector2 = pos-start
	if not shift.is_zero_approx():
		facing = shift.normalized()
	return shift


func point(id: String) -> Vector2:
	return vec(world.places[id].at)


func local(id: String) -> bool:
	return _cave.has_point(point(id)) == inside


## 跨区时指向石梯，任务本身不推进。
func goal() -> String:
	if step >= world.tasks.size():
		return world.exit if inside else ""
	var id: String = world.tasks[step].id
	return id if local(id) else (world.exit if inside else world.gate)


func nearest() -> String:
	var best: String = ""
	var d: float = rules.reach
	for id: String in world.places:
		var dist: float = pos.distance_to(point(id))
		if dist < d:
			best = id
			d = dist
	return best


## 靠近地点才能交互。重复访问只提供当地信息，不重复结算。
func interact() -> String:
	var id: String = nearest()
	if id == "":
		return ""
	trail.clear()
	if not seen.has(id):
		seen.append(id)
	var place: Dictionary = world.places[id]
	var message: String = place.desc
	if step < world.tasks.size() and world.tasks[step].id == id:
		var task: Dictionary = world.tasks[step]
		stones += int(task.cost)
		message = task.note
		step += 1
		if step == world.abilities.aperture:
			power = rules.capacity
	if place.get("entrance",false):
		inside = not inside
		pos = vec(world.entry if inside else world.return_at)
		facing = Vector2.UP if inside else Vector2.DOWN
		_build_grid()
		if not inside:
			message = world.ui.home
	return message


## 月刃自动寻找演武场射程内最近的草人。
func cast() -> int:
	if step < world.abilities.blade or power < rules.cast_cost:
		return -1
	var best: int = -1
	var d: float = rules.range
	for i: int in world.targets.size():
		var dist: float = pos.distance_to(vec(world.targets[i]))
		if dist < d:
			d = dist
			best = i
	if best != -1:
		power -= rules.cast_cost
		facing = pos.direction_to(vec(world.targets[best]))
		if step == world.abilities.trial and strikes < rules.hits:
			strikes += 1
			if strikes == int(rules.hits):
				stones += int(rules.prize)
	return best


func snapshot() -> Dictionary:
	return {"save_version":1, "pos":[pos.x,pos.y], "step":step,"seen":seen.duplicate(),
		"power":power,"strikes":strikes,"inside":inside}


## 从进度重算元石，拒绝非法区域及障碍物内的坐标。
func migrate_save(value: Variant) -> bool:
	if not value is Dictionary or value.get("save_version") != 1:
		return false
	var pair: Variant = value.get("pos")
	if not pair is Array or pair.size()!=2 or not value.get("seen") is Array or not value.get("inside") is bool:
		return false
	for n: Variant in [pair[0],pair[1],value.get("step"),value.get("power"),value.get("strikes")]:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):
			return false
	if value.step < 0 or value.step > world.tasks.size() or int(value.step)!=value.step:
		return false
	if value.strikes < 0 or value.strikes > rules.hits or int(value.strikes)!=value.strikes or (value.strikes>0 and value.step<world.abilities.trial):
		return false
	var prior: bool = inside
	inside = value.inside
	if not walkable(vec(pair)):
		inside = prior
		return false
	pos = vec(pair)
	step = int(value.step)
	strikes = int(value.strikes)
	power = clampf(value.power,0,rules.capacity) if step >= world.abilities.aperture else 0.0
	stones = int(rules.prize) if strikes == int(rules.hits) else 0
	for i: int in step:
		stones += int(world.tasks[i].cost)
	seen.clear()
	for id: Variant in value.seen:
		if id is String and world.places.has(id) and not seen.has(id):
			seen.append(id)
	trail.clear()
	_build_grid()
	return true
