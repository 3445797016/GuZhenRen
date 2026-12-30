extends RefCounted
## 五域共用的图集读取和透明度处理，进入西漠时仅生成一次去底后的纹理。
const SHEETS: Dictionary = {
	"south": preload("res://assets/art/village/regions/south.webp"),
	"central": preload("res://assets/art/village/regions/central.webp"),
	"north": preload("res://assets/art/village/regions/north.webp"),
	"west": preload("res://assets/art/village/regions/west.webp"),
	"east": preload("res://assets/art/village/regions/east.webp"),
}
const VIEWS: Array[Texture2D] = [
	preload("res://assets/art/village/regions/view_0.webp"),
	preload("res://assets/art/village/regions/view_1.webp"),
	preload("res://assets/art/village/regions/view_2.webp"),
	preload("res://assets/art/village/regions/view_3.webp"),
]
static var _west: ImageTexture
static var _first: ImageTexture


## 去掉西漠画件的半透明纸底，保留轮廓的渐变。
static func sheet(region: String) -> Texture2D:
	if region != "west":
		return SHEETS[region]
	if _west == null:
		_west = _clear_paper(SHEETS.west)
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
	if index<16:
		if _first == null:
			_first = _clear_paper(VIEWS[0])
		return cell(_first,index)
	return cell(VIEWS[floori(index/16.0)],index%16)


## 画件之间留出透明隔离带。
static func cell(sheet_texture: Texture2D, index: int) -> AtlasTexture:
	var size: Vector2 = sheet_texture.get_size()/4.0
	var panel: AtlasTexture = AtlasTexture.new()
	panel.atlas = sheet_texture
	panel.region = Rect2(Vector2(index%4,floori(index/4.0))*size,size).grow(-3)
	panel.filter_clip = true
	return panel
