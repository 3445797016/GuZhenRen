class_name GuAtlas
extends RefCounted
## 图谱按原图坐标索引，同名的两幅画仍保留各自的题签与卷次。
const FILE: String = "res://data/gu_atlas.json"
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
var entries: Array[Dictionary] = []


## 从图版行列生成稳定的格子编号，校验图版、题名和地点引用。
func build(places: Dictionary) -> bool:
	entries.clear()
	var ids: Dictionary = {}
	var titles: Dictionary = {}
	for i: int in data.plates.size():
		var plate: Dictionary = data.plates[i]
		if ids.has(plate.id) or not ResourceLoader.exists(plate.source):
			return _invalid("plates[%d].id/source" % i)
		var size_pair: Array = plate.get("size", [1344, 756])
		var bounds: Rect2 = Rect2(0, 0, float(size_pair[0]), float(size_pair[1]))
		ids[plate.id] = true
		for y: int in plate.rows.size():
			var row: Array = plate.rows[y]
			for x: int in row.size():
				var cell: Array = row[x]
				var cell_rank: int = int(cell[5]) if cell.size() == 6 else int(plate.rank)
				if cell.size() not in [5, 6] or str(cell[0]).is_empty() or cell_rank not in range(data.ui.sections.size()):
					return _invalid("plates[%d].rows[%d][%d]" % [i,y,x])
				var rect: Rect2 = Rect2(cell[1],cell[2],cell[3],cell[4])
				if not rect.has_area() or not bounds.encloses(rect):
					return _invalid("plates[%d].rows[%d][%d].region" % [i,y,x])
				entries.append({"id":"%s_%02d_%02d" % [plate.id,y+1,x+1],
						"title":cell[0],"rank":cell_rank,"source":plate.source,
						"region":rect,"plate":i+1,"row":y+1,"column":x+1})
				titles[cell[0]] = true
	if data.has("supplement") and data.supplement is Dictionary and not data.supplement.is_empty():
		var extra: Dictionary = data.supplement.duplicate()
		if ids.has(extra.id) or not ResourceLoader.exists(extra.source) or int(extra.rank) not in range(data.ui.sections.size()):
			return _invalid("supplement")
		extra.rank = int(extra.rank)
		extra.plate = 0
		entries.append(extra)
		titles[extra.title] = true
	for title: String in data.notes:
		if not titles.has(title):
			return _invalid("notes."+title)
	for title: String in data.links:
		var previous: int = -1
		if not titles.has(title):
			return _invalid("links."+title)
		for link: Array in data.links[title]:
			if link.size()!=3 or not places.has(link[1]) or int(link[0])<=previous:
				return _invalid("links."+title)
			previous = int(link[0])
	return true


func _invalid(field: String) -> bool:
	push_error(FILE+" · "+field)
	entries.clear()
	return false


## 有关键词时跨卷查找，清空后返回当前卷。
func lookup(rank: int, query: String = "") -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var term: String = query.strip_edges()
	for entry: Dictionary in entries:
		if (term.is_empty() and entry.rank==rank) or (not term.is_empty() and term in entry.title):
			found.append(entry)
	return found


## 根据已经完成的任务返回提示，不写入存档或推进任务。
func clue(title: String, step: int) -> Dictionary:
	var result: Dictionary = {}
	for link: Array in data.links.get(title,[]):
		if step>=int(link[0]):
			result = {"place":link[1],"status":link[2]}
	return result
