extends RefCounted
## 各站共享行记，南门坐标始终由 VillageWalk 持有。
const FILE: String = "res://data/south_trails.json"
const BOUNDS: Rect2 = Rect2(-20,-15,40,30)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
const REGIONAL: String = "res://data/regional_trails.json"
var extra: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REGIONAL))
var catalog: Dictionary = {}
var layers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_layers.json"))


## 世界阶段由已交付的章节推导，存档不另存开关。
func era() -> int:
	var phase: int = 0
	for id: String in layers.stages:
		if progress.get(id,0)!=3:
			break
		phase += 1
	return phase


## 判断场景是否还存在，以及前置调查是否齐备。
func available(id: String) -> bool:
	if not layers.sites.has(id) or era()>=layers.sites[id].get("until",99):
		return false
	return _requirements(id,progress)


func _requirements(id: String, record: Dictionary) -> bool:
	for prior: String in layers.sites[id].requires:
		if record.get(prior,0)!=3:
			return false
	return true


## 天地行记只推荐当前时代仍可进入的未完成章节。
func chapter() -> String:
	for id: String in layers.sites:
		if progress.get(id,0)<3 and available(id):
			return id
	return ""


func _visited(id: Variant, visited: Array[String]) -> bool:
	if layers.sites.has(id):
		return visited.has(layers.sites[id].gate)
	return catalog.has(id) and visited.has(id)
var region: String = "south"
var progress: Dictionary = {}
var positions: Dictionary = {}
var site: String = ""
var area: Dictionary
var pos: Vector2
var face: Vector2 = Vector2.UP
var trail: PackedVector2Array = []
var _blocks: Array[Rect2] = []
var _grid: AStarGrid2D = AStarGrid2D.new()


func _init() -> void:
	catalog = data.sites.duplicate()
	catalog.merge(extra.sites)


## 按建筑基座与桥面重建步行网格。
func enter(id: String) -> bool:
	if not catalog.has(id) and not available(id):
		return false
	site = id
	_configure(id)
	trail.clear()
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(-40,-30,80,60)
	_grid.cell_size = Vector2(0.5,0.5)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x: int in range(-40,40):
		for y: int in range(-30,30):
			if not walkable(Vector2(x,y)*0.5):
				_grid.set_point_solid(Vector2i(x,y))
	var pair: Array = positions.get(id,[0,14])
	pos = Vector2(pair[0],pair[1])
	face = Vector2.UP
	return true


func _configure(id: String) -> void:
	area = layers.sites[id] if layers.sites.has(id) else catalog[id]
	region = area.get("region","south")
	_blocks.clear()
	for o: Array in area.objects:
		var half: float = float(o[3])*0.42
		_blocks.append(Rect2(o[1]-half,o[2]-half*0.73,half*2,half*0.73+0.42))


## 小地图按碰撞基座画出建筑和山石。
func footprints() -> Array[Rect2]:
	return _blocks


## 月牙湖的内弧与外弧等径。普通池塘只判断外弧。
static func in_pool(area_data: Dictionary, p: Vector2) -> bool:
	var lake: Array = area_data.pool
	var q: Vector2 = (p-Vector2(lake[0],lake[1]))/Vector2(lake[2],lake[3])
	var cut: float = area_data.get("crescent",0.0)
	return q.length_squared()<1.0 and (cut<=0.0 or (q-Vector2(0,cut)).length_squared()>=1.0)


## 河道只允许从桥上通过。
func walkable(p: Vector2) -> bool:
	if not BOUNDS.has_point(p):
		return false
	if area.get("island",false) and absf(p.y)>=3.0 and Vector2(p.x/19.0,(absf(p.y)-9.0)/7.0).length_squared()>1.0:
		return false
	if area.has("pool") and in_pool(area,p):
		return false
	if area.has("bridge") and absf(p.y)<3.0 and absf(p.x-area.bridge[0])>1.2 and absf(p.x-area.bridge[1])>1.2:
		return false
	for box: Rect2 in _blocks:
		if box.has_point(p):
			return false
	return true


## 按半米网格预览可行走路线，不改变正在行走的目的地。
func preview(p: Vector2) -> PackedVector2Array:
	if not walkable(p) or not _grid.region.has_area():
		return PackedVector2Array()
	var a: Vector2i = Vector2i((pos*2).round()).clamp(Vector2i(-40,-30),Vector2i(39,29))
	var b: Vector2i = Vector2i((p*2).round()).clamp(Vector2i(-40,-30),Vector2i(39,29))
	if _grid.is_point_solid(a):
		for neighbor: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if _grid.is_in_boundsv(a+neighbor) and not _grid.is_point_solid(a+neighbor):
				a += neighbor
				break
	if _grid.is_point_solid(a) or _grid.is_point_solid(b):
		return PackedVector2Array()
	return _grid.get_point_path(a,b)


## 仅在新路线可达时切换目的地，避免误触河面中断寻路。
func path_to(p: Vector2) -> bool:
	var route: PackedVector2Array = preview(p)
	if route.is_empty():
		return false
	trail = route
	return true


## 手动移动取消导航。分步检测，避免疾跑穿墙。
func move(input: Vector2, distance: float) -> Vector2:
	var before: Vector2 = pos
	if not input.is_zero_approx():
		trail.clear()
		var steps: int = maxi(1,ceili(distance/0.12))
		var offset: Vector2 = input.limit_length()*distance/steps
		for i: int in steps:
			if walkable(pos+Vector2(offset.x,0)):
				pos.x += offset.x
			if walkable(pos+Vector2(0,offset.y)):
				pos.y += offset.y
	else:
		while distance>0.00001 and not trail.is_empty():
			var next: Vector2 = pos.move_toward(trail[0],minf(distance,0.12))
			if not walkable(next):
				trail.clear()
				break
			distance -= pos.distance_to(next)
			pos = next
			if pos.is_equal_approx(trail[0]):
				trail.remove_at(0)
	if before!=pos:
		face = before.direction_to(pos)
		positions[site] = [pos.x,pos.y]
	return pos-before


## 返回任务锚点。
func point(i: int) -> Vector2:
	var p: Array = area.points[i]
	return Vector2(p[0],p[1])


## 返回实际可交互的目标。
func nearby() -> int:
	for i: int in area.points.size():
		if pos.distance_to(point(i))<=1.85:
			return i
	return -1


## 已完成的站数，不要求按固定顺序到访。
func completed() -> int:
	var count: int = 0
	for id: String in catalog:
		if catalog[id].get("region","south")==region and progress.get(id,0)==3:
			count += 1
	return count


## 返回尚未完成的下一站。
func suggest() -> String:
	for id: String in catalog:
		if catalog[id].get("region","south")==region and progress.get(id,0)<3:
			return id
	return "home"


## 当前域任务站总数，不计青茅山主村。
func regional_size() -> int:
	var count: int = 0
	for id: String in catalog:
		if catalog[id].get("region","south")==region:
			count += 1
	return count


## 实地调查后返回提示和一次性奖励，重访可回看。
func inspect(choice: int = -1) -> Dictionary:
	var i: int = nearby()
	if i<0:
		return {}
	trail.clear()
	var expected: int = progress.get(site,0)
	var text: String = area.points[i][4]
	var stones: int = 0
	if i>expected:
		text = data.ui.later % area.points[expected][2]
	elif i==expected:
		if i==1 and area.has("options") and choice!=int(area.answer):
			return {"text":area.points[0][4] if choice<0 else extra.ui.retry,"stones":0,"choose":true}
		progress[site] = expected+1
		if expected==2:
			stones = int(area.reward)
			text += data.ui.reward % stones
			if not area.has("gate") and completed()==regional_size():
				var book: Dictionary = extra if area.has("region") else data
				stones += int(book.bonus)
				text += book.ui.summary % int(book.bonus)
	return {"text":text,"stones":stones}


## 仅保存已抵达的站点，导航路径不跨存档。
func snapshot() -> Dictionary:
	return {"progress":progress.duplicate(),"positions":positions.duplicate(true)}


## 用临时对象验证站点与历史足迹，失败不覆盖已有进度。
func restore(raw: Variant, visited: Array[String]) -> bool:
	if not raw is Dictionary or not raw.get("progress") is Dictionary or not raw.get("positions") is Dictionary:
		return false
	var clean: Dictionary = {}
	for id: Variant in raw.progress:
		var n: Variant = raw.progress[id]
		if not _visited(id,visited) or typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0 or n>3 or int(n)!=n:
			return false
		clean[id] = int(n)
	for id: String in clean:
		if layers.sites.has(id) and not _requirements(id,clean):
			return false
	var probe: Variant = get_script().new()
	for id: Variant in raw.positions:
		var pair: Variant = raw.positions[id]
		if not _visited(id,visited) or not pair is Array or pair.size()!=2:
			return false
		for n: Variant in pair:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n):
				return false
		if layers.sites.has(id) and not _requirements(id,clean):
			return false
		probe._configure(id)
		if not probe.walkable(Vector2(pair[0],pair[1])):
			return false
	progress = clean
	positions = raw.positions.duplicate(true)
	return true
