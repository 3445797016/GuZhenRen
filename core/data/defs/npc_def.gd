class_name NpcDef
extends RefCounted
## NPC 静态配置定义。


## NPC 底细（秘密情报）条目。
class SecretDef extends RefCounted:
	var id: String = ""
	var text: String = ""
	var unlocks_recipe_id: String = ""
	var unlocks_location_id: String = ""


var id: String = ""
var name: String = ""
var title: String = ""
var rank: int = 1
var sub_stage: int = 0
var talent_id: String = ""
var primary_path: String = ""
var home_location_id: String = ""
var roam_location_ids: Array[String] = []
var greed: float = 0.5
var caution: float = 0.5
var loyalty: float = 0.5
var ambition: float = 0.5
var initial_gu: Array[String] = []
var initial_items: Dictionary = {}
var initial_stones: int = 0
var initial_dao_marks: Dictionary = {}
var secrets: Array[SecretDef] = []
var initial_affinity: int = 0
var initial_trust: int = 0
var initial_grudge: int = 0
var description: String = ""
