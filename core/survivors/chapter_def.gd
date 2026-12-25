class_name ChapterDef
extends RefCounted
## 割草模式章节静态配置定义。

var id: String = ""
var order: int = 1
var name: String = ""
var subtitle: String = ""
var description: String = ""
var bg_path: String = ""
var recommended_rank: int = 1
var unlock_chapter_id: String = ""
var normal_wave_ids: Array[String] = []
var elite_wave_ids: Array[String] = []
var endless_wave_ids: Array[String] = []
var reward_stones_normal: int = 60
var reward_stones_elite: int = 140
var unlock_gu_on_clear: Array[String] = []
