class_name GuDef
extends RefCounted
## 蛊的静态配置定义（与运行时实例 GuInstance 分离）。

var id: String = ""
var name: String = ""
var path_id: String = ""
var rank: int = 1
var tags: Array[String] = []
var essence_cost: int = 1
var daily_hunger: int = 1
var food_item_id: String = ""
var food_restore: int = 40
var alt_food_item_ids: Array[String] = []
var max_starve_days_override: int = 0
var base_price: int = 0
var description: String = ""
var effects: Array[EffectDef] = []
var acquisition_hint: String = ""
var is_special_dormant: bool = false
var is_legend_archive: bool = false
var special_food_text: String = ""
var dormant_refine_max_rank: int = 0
var use_effect: Dictionary = {}
