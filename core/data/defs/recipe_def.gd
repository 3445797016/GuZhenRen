class_name RecipeDef
extends RefCounted
## 炼方定义。


## 炼方输入或产出条目。
class EntryDef extends RefCounted:
	var kind: String = ""
	var ref_id: String = ""
	var count: int = 1
	var is_primary: bool = false


var id: String = ""
var name: String = ""
var primary_path: String = ""
var inputs: Array[EntryDef] = []
var outputs: Array[EntryDef] = []
var base_success_rate: float = 0.5
var essence_cost: int = 0
var days_cost: int = 1
var fail_policy: String = "refund_partial"
var dao_mark_reward: int = 0
var known_by_default: bool = false
var unlock_hint: String = ""
var description: String = ""
