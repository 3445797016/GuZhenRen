extends GutTest

const Roads = preload("res://core/sim/five_roads.gd")
const Atlas = preload("res://scenes/village/five_map.gd")


func test_routes_and_sources() -> void:
	var roads: Roads = Roads.new()
	assert_eq(roads.links.size(),50)
	assert_eq(roads.duration(roads.plan("shang")),8)
	assert_eq(roads.links.bubble.eddy,1)
	assert_true(roads.data.sites.bladeplain[4] < roads.data.sites.poison[4])
	assert_true(roads.data.sites.bladeplain[5] < roads.data.sites.ink[5])
	for id: String in roads.links:
		assert_gt(int(roads.data.pages[id]),0)
		var path: Array[String] = roads.plan(id)
		assert_eq(path.back(),id)
		assert_gt(path.size(),0)
		for neighbor: String in roads.links[id]:
			assert_eq(roads.links[id][neighbor],roads.links[neighbor][id])
			assert_true(roads.duration(path)<=roads.duration(roads.plan(neighbor))+roads.links[id][neighbor])
	var legacy: Dictionary = {"at":"shang","days":8,"seen":["home","fork","shang"]}
	assert_true(roads.restore(legacy))
	assert_eq(roads.plan("bubble").back(),"bubble")


func test_detailed_markers_and_zoom() -> void:
	var roads: Roads = Roads.new()
	var atlas: Atlas = Atlas.new()
	add_child_autofree(atlas)
	atlas.open(roads)
	for region: String in roads.data.regions:
		if region=="world":
			continue
		atlas._action(region)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_eq(atlas.region,region)
		var total: int = 0
		for id: String in roads.links:
			if roads.data.sites[id][0]!=region:
				continue
			total += 1
			var point: Vector2 = atlas.marker(id)
			atlas.choose("home" if id!="home" else "bone")
			atlas._hit(point)
			assert_eq(atlas.selected,id)
			assert_true(atlas._buttons.has("site_"+id))
		assert_eq(total,10)
	atlas._sheet("world")
	for id: String in roads.links:
		atlas.zoom = 1.0
		atlas.pan = Vector2.ZERO
		var point: Vector2 = atlas.marker(id)
		atlas.magnify(point,3.0)
		atlas.choose("home" if id!="home" else "bone")
		atlas._hit(point)
		assert_eq(atlas.selected,id)


func test_shortest_routes_between_all_sites() -> void:
	var roads: Roads = Roads.new()
	# 用逐点松弛独立核对每对起点、终点的估算天数。
	for origin: String in roads.links:
		roads.at = origin
		var best: Dictionary = {origin:0}
		for pass_index: int in roads.links.size():
			var changed: bool = false
			for a: String in roads.links:
				if not best.has(a):
					continue
				for b: String in roads.links[a]:
					var via: int = best[a]+roads.links[a][b]
					if via<best.get(b,1000000):
						best[b] = via
						changed = true
			if not changed:
				break
		for target: String in roads.links:
			var route: Array[String] = roads.plan(target)
			assert_eq(roads.duration(route),best.get(target,-1),origin+" / "+target)
