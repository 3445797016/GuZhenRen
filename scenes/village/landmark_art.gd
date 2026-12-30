extends RefCounted
## 五域共用的图集读取和透明度处理，进入西漠时仅生成一次去底后的纹理。
const SHEET_PATHS: Dictionary = {
	"south": "res://assets/art/village/regions/south.webp",
	"central": "res://assets/art/village/regions/central.webp",
	"north": "res://assets/art/village/regions/north.webp",
	"west": "res://assets/art/village/regions/west.webp",
	"east": "res://assets/art/village/regions/east.webp",
}
const VIEW_PATHS: Array[String] = [
	"res://assets/art/village/regions/view_0.webp",
	"res://assets/art/village/regions/view_1.webp",
	"res://assets/art/village/regions/view_2.webp",
	"res://assets/art/village/regions/view_3.webp",
]
static var _sheet_cache: Dictionary = {}
static var _view_cache: Dictionary = {}
static var _west: ImageTexture
static var _first: ImageTexture


## 去掉西漠画件的半透明纸底，保留轮廓的渐变。
static func sheet(region: String) -> Texture2D:
	if not _sheet_cache.has(region):
		_sheet_cache[region] = load(str(SHEET_PATHS[region])) as Texture2D
	var raw: Texture2D = _sheet_cache[region] as Texture2D
	if region != "west":
		return raw
	if _west == null:
		_west = _clear_paper(raw)
	return _west


static func _clear_paper(source: Texture2D) -> ImageTexture:
	var img: Image = source.get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var rgba: PackedByteArray = img.get_data()
	var ramp: PackedByteArray = PackedByteArray()
	for value: int in 256:
		ramp.append(roundi(255.0*smoothstep(187.0,239.0,float(value))))
	for i: int in range(3,rgba.size(),4):
		rgba[i] = ramp[rgba[i]]
	img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,rgba)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## 取出本站独有的画件，按图集编号和行列寻址。
static func piece(index: int) -> AtlasTexture:
	var bucket: int = floori(index/16.0)
	if not _view_cache.has(bucket):
		_view_cache[bucket] = load(VIEW_PATHS[bucket]) as Texture2D
	if index<16:
		if _first == null:
			_first = _clear_paper(_view_cache[0] as Texture2D)
		return cell(_first,index)
	return cell(_view_cache[bucket] as Texture2D,index%16)


## 画件之间留出透明隔离带。
static func cell(sheet_texture: Texture2D, index: int) -> AtlasTexture:
	var size: Vector2 = sheet_texture.get_size()/4.0
	var panel: AtlasTexture = AtlasTexture.new()
	panel.atlas = sheet_texture
	panel.region = Rect2(Vector2(index%4,floori(index/4.0))*size,size).grow(-3)
	panel.filter_clip = true
	return panel
