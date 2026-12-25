class_name EnemyDef
extends RefCounted
## 割草模式敌人静态配置定义（与运行时实体分离）。

var id: String = ""
var name: String = ""
var glyph: String = "兽"
var tier: String = "normal" # normal | elite | boss | dummy
var max_hp: int = 30
var move_speed: float = 90.0
var contact_damage: int = 6
var xp_drop: int = 10
var stone_drop: int = 1
var radius: float = 16.0
var color_hex: String = "#C0392B"
var knockback_resist: float = 0.0
var description: String = ""
