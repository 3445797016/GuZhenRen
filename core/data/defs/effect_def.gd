class_name EffectDef
extends RefCounted
## 战斗效果定义（由蛊与合击共用，纯只读数据）。

var type: String = ""
var power: float = 0.0
var target: String = ""
var path: String = ""
var buff_id: String = ""
var stacks: int = 1
var duration: int = 0
var params: Dictionary = {}
