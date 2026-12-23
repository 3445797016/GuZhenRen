class_name ComboDef
extends RefCounted
## 合击定义（包含多个槽位与效果列表）。


## 合击槽位匹配条件。
class SlotDef extends RefCounted:
	var gu_id: String = ""
	var path_id: String = ""
	var path_ids: Array[String] = []
	var tags_all: Array[String] = []
	var tags_any: Array[String] = []
	var min_rank: int = 1


var id: String = ""
var name: String = ""
var description: String = ""
var primary_path: String = ""
var path_mode: String = "primary"
var hybrid_paths: Array[String] = []
var universal_bonus: float = 0.0
var essence_cost_mult: float = 1.0
var flat_essence_cost: int = 0
var slots: Array[SlotDef] = []
var effects: Array[EffectDef] = []
