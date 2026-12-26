class_name TravelRoute
extends RefCounted
## 仅根据已发现的道路规划行程。空路径表示不可达，单节点表示已到达。

var stops: Array[String] = []
var total_days: int = 0
var next_days: int = 0


## 按道路天数求最短路线；同耗时按配置遍历顺序保留先找到的方案。
static func plan(world: WorldState, target_id: String) -> TravelRoute:
	var route: TravelRoute = TravelRoute.new()
	if target_id.is_empty() or not world.is_location_discovered(target_id):
		return route
	var origin: String = world.player.location_id
	var tables: DataTables = world.ctx.tables
	if tables.get_location(origin) == null or tables.get_location(target_id) == null:
		return route

	# 地图规模很小，直接从待选地点中取累计天数最少的一个。
	var pending: Array[String] = [origin]
	var days: Dictionary = {origin: 0}
	var previous: Dictionary = {}
	while not pending.is_empty():
		var current: String = pending[0]
		for candidate: String in pending:
			if int(days[candidate]) < int(days[current]):
				current = candidate
		pending.erase(current)
		if current == target_id:
			route.total_days = int(days[current])
			route.stops.push_front(current)
			while current != origin:
				current = str(previous[current])
				route.stops.push_front(current)
			if route.stops.size() > 1:
				route.next_days = int(days[route.stops[1]])
			return route
		for edge: LocationDef.EdgeDef in tables.get_location(current).neighbors:
			var dest: String = edge.location_id
			if not world.is_location_discovered(dest) or tables.get_location(dest) == null:
				continue
			var cost: int = int(days[current]) + edge.days
			if days.has(dest) and int(days[dest]) <= cost:
				continue
			if not days.has(dest):
				pending.append(dest)
			days[dest] = cost
			previous[dest] = current
	return route
