extends RefCounted
## 每站两张新画件，每座桥独立取格。格边的透明带防止缩小时串色。
const SCENE_PATHS: Array[String] = [
	"res://assets/art/village/regions/place0.webp",
	"res://assets/art/village/regions/place1.webp",
	"res://assets/art/village/regions/place2.webp",
	"res://assets/art/village/regions/place3.webp",
]
const PLANT_PATHS: Array[String] = [
	"res://assets/art/village/regions/grove0.webp",
	"res://assets/art/village/regions/grove1.webp",
	"res://assets/art/village/regions/grove2.webp",
	"res://assets/art/village/regions/grove3.webp",
]
const CROSSING_PATHS: Array[String] = [
	"res://assets/art/village/regions/span0.webp",
	"res://assets/art/village/regions/span1.webp",
	"res://assets/art/village/regions/span2.webp",
]
static var _cache: Dictionary = {}


static func _sheet_at(paths: Array[String], idx: int) -> Texture2D:
	var path: String = paths[idx]
	if not _cache.has(path):
		_cache[path] = load(path) as Texture2D
	return _cache[path] as Texture2D


## 建筑及植物按站编号，桥梁按两岸通行点编号（按需懒加载单张图集）。
static func cell_from(kind: String, index: int) -> AtlasTexture:
	var is_cross: bool = kind == "crossings"
	var cols: int = 5 if is_cross else 4
	var paths: Array[String] = CROSSING_PATHS if is_cross else (PLANT_PATHS if kind == "plants" else SCENE_PATHS)
	var sprite: AtlasTexture = AtlasTexture.new()
	sprite.atlas = _sheet_at(paths, floori(index/(4.0*cols)))
	var unit: Vector2 = sprite.atlas.get_size()/Vector2(cols,4)
	sprite.region = Rect2(Vector2(index%cols,floori(float(index)/cols)%4)*unit,unit).grow(-4)
	sprite.filter_clip = true
	return sprite


## 建筑及植物按站编号，桥梁按两岸通行点编号。
static func cell(sheets: Array[Texture2D], index: int) -> AtlasTexture:
	var cols: int = 5 if sheets.size() == 3 else 4
	var sprite: AtlasTexture = AtlasTexture.new()
	sprite.atlas = sheets[floori(index/(4.0*cols))]
	var unit: Vector2 = sprite.atlas.get_size()/Vector2(cols,4)
	sprite.region = Rect2(Vector2(index%cols,floori(float(index)/cols)%4)*unit,unit).grow(-4)
	sprite.filter_clip = true
	return sprite


## 桥面随地面倾角，延长至河岸外，两侧留栏杆和绳索空间。
static func bridge(parent: Node3D, x: float, index: int, sun: Color) -> void:
	var deck: Sprite3D = Sprite3D.new()
	deck.texture = cell_from("crossings", index)
	deck.name = "Crossing%d"%index
	deck.rotation.x = -PI/2.0+atan(VillageArt.SLOPE)
	deck.position = VillageArt.at(Vector2(x,0),0.025)
	deck.pixel_size = 1.0
	var width: float = 3.55
	if index in [3,6,8,13,20,22,30,34]:
		width = 4.1
	deck.scale = Vector3(width/deck.texture.get_width(),7.84/deck.texture.get_height(),1.0)
	deck.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	deck.render_priority = -127
	deck.modulate = sun.lerp(Color.WHITE,0.30)
	parent.add_child(deck)


## 将枝叶、屋脊的透明轮廓沿坡面向右下方投影。光越散，影子越短。
static func cast_on_ground(parent: Node3D, source: Sprite3D, p: Vector2, length: float) -> Sprite3D:
	var cast: Sprite3D = Sprite3D.new()
	cast.texture = source.texture
	cast.pixel_size = source.pixel_size
	cast.flip_h = source.flip_h
	cast.texture_filter = source.texture_filter
	cast.offset = source.offset
	cast.position = VillageArt.at(p,0.019)
	var ray: Vector3 = Vector3(0.32,-0.49*VillageArt.SLOPE,0.49)*length
	cast.basis = Basis(Vector3.RIGHT,ray,Vector3.RIGHT.cross(ray).normalized())
	cast.render_priority = -126
	cast.modulate = Color(0.065,0.083,0.119,0.22)
	parent.add_child(cast)
	return cast
