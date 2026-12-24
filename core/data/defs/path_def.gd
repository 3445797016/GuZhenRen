class_name PathDef
extends RefCounted
## 流派（道）定义及冲突关系。

var id: String = ""
var name: String = ""
var description: String = ""
var color_hex: String = "#FFFFFF"
var conflict_paths: Array[String] = []
var parent_path: String = ""
