class_name LocationDef
extends RefCounted
## 节点地图地点定义。


## 邻接边。
class EdgeDef extends RefCounted:
	var location_id: String = ""
	var days: int = 1


## 采集掉落条目。
class DropDef extends RefCounted:
	var kind: String = ""
	var ref_id: String = ""
	var weight: float = 1.0
	var min_count: int = 1
	var max_count: int = 1


## 商店商品条目。
class ShopEntryDef extends RefCounted:
	var kind: String = ""
	var ref_id: String = ""
	var stock: int = 0


var id: String = ""
var name: String = ""
var description: String = ""
var danger_level: int = 0
var is_secret: bool = false
var is_safe_zone: bool = false
var has_market: bool = false
var has_alchemy_room: bool = false
var price_mult: float = 1.0
var map_pos: Vector2 = Vector2.ZERO
var actions: Array[String] = []
var neighbors: Array[EdgeDef] = []
var gather_drops: Array[DropDef] = []
var shop_items: Array[ShopEntryDef] = []
var intel_cost: int = 0
