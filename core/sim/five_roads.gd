extends RefCounted
## 路线按旅程日计权。仅结算已抵达的节点，未走完的路段不写入存档。
const HOME: String = "home"
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/five_regions.json"))
var at: String = HOME
var seen: Array[String] = [HOME]
var days: int = 0
var links: Dictionary = {}


func _init() -> void:
	for id: String in data.sites:
		links[id] = {}
	for edge: Array in data.roads:
		links[edge[0]][edge[1]] = int(edge[2])
		links[edge[1]][edge[0]] = int(edge[2])


## 返回含起点与终点的最短路径，不改变角色位置。
func plan(target: String) -> Array[String]:
	var result: Array[String] = []
	if not links.has(target):
		return result
	var costs: Dictionary = {at:0}
	var previous: Dictionary = {}
	var pending: Array = links.keys()
	while not pending.is_empty():
		var best: String = ""
		var low: int = 1000000
		for id: String in pending:
			if costs.get(id,1000000)<low:
				best = id
				low = costs[id]
		if best=="":
			return result
		if best==target:
			while best!=at:
				result.push_front(best)
				best = previous[best]
			result.push_front(at)
			break
		pending.erase(best)
		for id: String in links[best]:
			var cost: int = low+links[best][id]
			if cost<costs.get(id,1000000):
				costs[id] = cost
				previous[id] = best
	return result


## 路线总日数；缺少边则拒绝。
func duration(path: Array[String]) -> int:
	var total: int = 0
	for i: int in range(1,path.size()):
		if not links.get(path[i-1],{}).has(path[i]):
			return -1
		total += int(links[path[i-1]][path[i]])
	return total


## 一次只提交一个相邻站点。
func arrive(id: String) -> bool:
	if not links[at].has(id):
		return false
	days += int(links[at][id])
	at = id
	if not seen.has(id):
		seen.append(id)
	return true


## 导出独立副本。
func snapshot() -> Dictionary:
	return {"at":at,"seen":seen.duplicate(),"days":days}


## 旧档由调用方传入初始快照，损坏数据不修改现状。
func restore(raw: Variant) -> bool:
	if not raw is Dictionary or not raw.get("at") is String or not raw.get("seen") is Array:
		return false
	var n: Variant = raw.get("days")
	if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0 or n>1000000000 or n!=int(n):
		return false
	var found: Array[String] = []
	for id: Variant in raw.seen:
		if not id is String or not links.has(id) or found.has(id):
			return false
		found.append(id)
	if not found.has(HOME) or not found.has(raw.at) or n<found.size()-1:
		return false
	at = raw.at
	seen = found
	days = int(n)
	return true
