extends RefCounted
## 花酒遗藏图集。首猴和侧翼的影子在地面沿模拟落点移动。
const ATLAS: Texture2D = preload("res://assets/art/village/hd/stone_forest.webp")
const Pack = preload("res://core/combat/jade_pack.gd")
const Forest = preload("res://core/sim/stone_forest.gd")
var parts: Array[AtlasTexture] = []
var rock: Sprite3D
var bloom: Sprite3D
var seal: Sprite3D
var gate: Sprite3D
var bands: Array[Array] = []
var drops: Array[Sprite3D] = []
var pillars: Array[Sprite3D] = []


func _prop(art: VillageArt, cell: int, pos: Vector2, width: float) -> Sprite3D:
	var item: Sprite3D = art._billboard(parts[cell],pos,width)
	art.occluders.append(item)
	art._shadow(pos,width*1.2)
	return item


## 只在村落建立时创建画件，切换场景和读档时复用。
func build(art: VillageArt, w: Dictionary) -> void:
	var cfg: Dictionary = w.stone_forest
	for i: int in 9:
		var part: AtlasTexture = AtlasTexture.new()
		part.atlas = ATLAS
		part.region = Rect2((i%3)*418+1,floori(i/3.0)*418+1,416,416)
		part.filter_clip = true
		parts.append(part)
	var tunnel: Vector2 = VillageWalk.vec(w.places[cfg.entrance].at)
	rock = art._billboard(parts[0],tunnel+Vector2(0.2,-1.5),3.4)
	art.occluders.append(rock)
	var altar: Vector2 = VillageWalk.vec(w.places[cfg.flower].at)+Vector2(0,-1.6)
	bloom = art._billboard(parts[2],altar,2.85)
	var threshold: Vector2 = VillageWalk.vec(w.places[cfg.door].at)+Vector2(0,-1.2)
	gate = _prop(art,1,threshold,5.2)
	seal = art._billboard(parts[0],threshold+Vector2(0,0.08),3.2)
	_prop(art,0,VillageWalk.vec(w.places[cfg.exit].at)+Vector2(3.1,0.5),3.3)
	for row: Array in cfg.ridges:
		var count: int = ceili(row[2]/3.2)
		for j: int in count:
			var base: Vector2 = Vector2(row[0]+(j+0.5)*row[2]/count,row[1]+row[3])
			var item: Sprite3D = _prop(art,5 if j%2==0 else 0,base,row[2]/count*1.55)
			item.flip_h = j%2==1
			item.modulate = Color("8ba4a9")
	for side: int in 2:
		for j: int in 11:
			var edge: Vector2 = Vector2(cfg.bounds[side*2]+(1.4 if side else -1.4),58+j*3+sin(5*j))
			var cliff: Sprite3D = _prop(art,0 if j%3==0 else 5,edge,6.2+sin(j))
			cliff.flip_h = (side+j)%2==0
			cliff.modulate = Color("668992")
		for j: int in 10:
			var edge: Vector2 = Vector2(24+j*3.6,cfg.bounds[1+side*2]+(4.2 if side else -0.5))
			var cliff: Sprite3D = _prop(art,5 if j%3==1 else 4,edge,6.5+cos(j))
			cliff.flip_h = j%2==0
			cliff.modulate = Color("587682")
	for row: Array in cfg.columns:
		var site: Vector2 = VillageWalk.vec(row)
		var spire: Sprite3D = _prop(art,3,site,row[2])
		spire.flip_h = bands.size()%2==1
		spire.position.y += 0.38
		spire.scale.y = 1.15
		pillars.append(spire)
		var secondary: Sprite3D = _prop(art,4,site+Vector2(-1.1,-0.48),row[2]*0.76)
		secondary.position.y += 2.55
		secondary.modulate = Color("72919b")
		var group: Array[Sprite3D] = []
		for j: int in 3:
			group.append(art._billboard(parts[6],site,1.75 if j==0 else 1.4))
			group.append(art._shadow(site,1.7))
		bands.append(group)
		drops.append(art._billboard(parts[8],site,1.55))


## 石化时先留灰色轮廓，碎裂后才显现玉眼。
func sync(art: VillageArt, v: VillageWalk) -> void:
	var f: Forest = v.forest
	rock.visible = v.relic==v.world.inheritance.size() and f.stage==Forest.Step.SEALED
	if not v.in_forest():
		return
	bloom.visible = not f.taken
	seal.visible = f.stage==Forest.Step.CHAMBER
	gate.visible = v.pos.y>=f.cfg.threshold-0.4
	var time: float = Time.get_ticks_msec()*0.001
	for i: int in bands.size():
		var empty: bool = int(f.cleared.get(i,0))==v.practice.day or f.loot.has(i)
		var glow: float = 0.12*sin(time*4.0+i) if not empty else -0.36
		pillars[i].modulate = Color(0.85+glow,1.02+glow,1.06+glow,pillars[i].modulate.a)
		var drop: Sprite3D = drops[i]
		drop.visible = f.loot.has(i)
		if drop.visible:
			var row: Dictionary = f.loot[i]
			var statue: bool = row.wait>0
			drop.texture = parts[6 if statue else 8]
			drop.modulate = Color("788080") if statue else Color.WHITE
			drop.position = VillageArt.at(row.at,0.04)
			drop.render_priority = art._order(row.at.y)+2
		var pack: Pack = f.active.get(i)
		var offsets: Array[Vector2] = []
		if pack!=null:
			offsets = pack.offsets()
		for j: int in 3:
			var ape: Sprite3D = bands[i][j*2]
			var shadow: Sprite3D = bands[i][j*2+1]
			ape.visible = j<offsets.size()
			shadow.visible = ape.visible
			if not ape.visible:
				continue
			var pos: Vector2 = pack.position+offsets[j]
			ape.texture = parts[7 if pack.phase=="leap" else 6]
			ape.flip_h = pack.target.x>pack.origin.x
			ape.position = VillageArt.at(pos,0.05+pack.height*1.84)
			shadow.position = VillageArt.at(pos,0.04)
			ape.render_priority = art._order(pos.y)+2
			ape.modulate = Color("ffc4a4") if pack.phase=="warn" else Color.WHITE
