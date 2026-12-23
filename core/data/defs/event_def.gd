class_name EventDef
extends RefCounted
## 世界事件与条件事件定义。


## 事件选项定义。
class ChoiceDef extends RefCounted:
	var id: String = ""
	var label: String = ""
	var requirements: Dictionary = {}
	var outcomes: Dictionary = {}


var id: String = ""
var name: String = ""
var text: String = ""
var trigger_type: String = "fixed"
var trigger_days: Array[int] = []
var window_days: int = 0
var location_ids: Array[String] = []
var involved_npc_ids: Array[String] = []
var conditions: Dictionary = {}
var record_intel: bool = false
var intel_hint: String = ""
var choices: Array[ChoiceDef] = []
