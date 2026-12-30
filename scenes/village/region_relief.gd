extends RefCounted
## 每幅新增景观与原有基座对齐，地面纹理由同一组坐标定位。
const Art = preload("res://scenes/village/landmark_art.gd")
const SHEET_PATHS: Array[String] = [
	"res://assets/art/village/regions/relief_0.webp",
	"res://assets/art/village/regions/relief_1.webp",
	"res://assets/art/village/regions/relief_2.webp",
	"res://assets/art/village/regions/relief_3.webp",
]
static var _sheet_cache: Dictionary = {}
const TYPES: Array[String] = [
	"terrace",
	"yard",
	"karst",
	"court",
	"marble",
	"mist",
	"meadow",
	"gravel",
	"ledge",
	"fissure",
	"silver",
	"marsh",
	"cinder",
	"glacier",
	"sand",
	"soul",
	"oasis",
	"surf",
	"reef",
	"glass",
	"stars",
]


## 四张图集共六十四格，前五十八格为独立景观，末六格为岸边和林下配景。
static func piece(index: int) -> AtlasTexture:
	var bucket: int = floori(index/16.0)
	if not _sheet_cache.has(bucket):
		_sheet_cache[bucket] = load(SHEET_PATHS[bucket]) as Texture2D
	return Art.cell(_sheet_cache[bucket] as Texture2D,index%16)


## 五域地表以主景和次景两个位置为中心。未指定的河湖沿用原来的材质。
static func apply(mat: ShaderMaterial, plan: Dictionary, objects: Array) -> void:
	if not plan.has("vista"):
		return
	var a: Array = objects[plan.vista[1]]
	var b: Array = objects[plan.landmark[1]]
	var relief: Array = plan.relief
	mat.set_shader_parameter("lake_horizon",plan.get("lake_horizon",false))
	mat.set_shader_parameter("landform",TYPES.find(relief[0])+1)
	mat.set_shader_parameter("centres",Vector4(a[1],a[2],b[1],b[2]))
	mat.set_shader_parameter("radii",Vector2(relief[1],relief[2]))
	mat.set_shader_parameter("bearing",deg_to_rad(relief[3]))
	mat.set_shader_parameter("mineral",Color(relief[4]))
