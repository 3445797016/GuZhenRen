class_name VillageMapView
extends RefCounted
## 古月山寨 / 地下溶洞 水墨舆图渲染器：使用手绘卷轴底图、微缩建筑与草木精灵、柔和溪流、指南针、朱印与悬停详情栏。

const VILLAGE_BG: Texture2D = preload("res://assets/art/village/village_map_bg.png")
const CAVERN_BG: Texture2D = preload("res://assets/art/village/cavern_map_bg.png")
const TOWN_SHEET: Texture2D = preload("res://assets/art/village/town.png")
const PROPS_SHEET: Texture2D = preload("res://assets/art/village/props.png")
const HERO_SHEET: Texture2D = preload("res://assets/art/village/fang.png")

const GOLD: Color = Color("ffda8e")
const IVORY: Color = Color("fff6d9")
const JADE: Color = Color("99e9ce")
const INK_BG: Color = Color("0c1917f0")
const EDGE: Color = Color("c9a567d8")
const SEAL_RED: Color = Color("b2382bdd")

var _pieces: Dictionary = {}
var _smooth_stream: PackedVector2Array = []


## 在 VillageHud 的 _draw() 上下文中绘制完整水墨舆图，并回填可点击热区表 hot。
func draw_map(hud: VillageHud, hot: Dictionary, frame_time: float) -> void:
	var v: VillageWalk = hud.v
	var ui: Dictionary = hud.ui
	var sz: Vector2 = hud.size
	var mouse: Vector2 = hud.get_local_mouse_position()

	# 1. 全屏墨绿遮罩与双层古风卷轴外框。
	hud.draw_rect(Rect2(Vector2.ZERO, sz), Color("050e0cd2"))
	var panel_sz: Vector2 = Vector2(minf(1168.0, sz.x - 36.0), minf(660.0, sz.y - 30.0))
	var left: Vector2 = (sz - panel_sz) * 0.5
	var panel_rect: Rect2 = Rect2(left, panel_sz)
	hud._panel(panel_rect, Color("0b1815fa"), EDGE)
	hud.draw_rect(panel_rect.grow(-5.0), Color("c9a56744"), false, 1.0)

	# 2. 顶部卷首栏（标题、提示、五域舆图、南疆舆图切换与关闭按钮）。
	var head_h: float = 62.0
	hud.draw_rect(Rect2(left + Vector2(6, 6), Vector2(panel_sz.x - 12.0, head_h - 6.0)), Color("091513e8"))
	hud.draw_line(left + Vector2(12, head_h), left + Vector2(panel_sz.x - 12.0, head_h), Color("c9a56766"), 1.2)
	hud._text(ui.cave_name if v.inside else ui.map_title, left + Vector2(28, 44), 25, GOLD, false, true)
	hud._text(ui.tips, left + Vector2(252, 42), 13, JADE)
	_btn(hud, hot, mouse, "_regions", str(v.roads.data.ui.open), left + Vector2(panel_sz.x - 398.0, 34), 140.0, GOLD, 34.0, 14)
	_btn(hud, hot, mouse, "_map_tab_world", str(ui.get("map_tab_world", "南疆舆图 · 出寨远行")), left + Vector2(panel_sz.x - 224.0, 34), 188.0, JADE, 34.0, 14)
	_btn(hud, hot, mouse, "_map", ui.back, left + Vector2(panel_sz.x - 68.0, 34), 104.0, IVORY, 34.0, 14)

	# 3. 中央水墨卷轴画心区域。
	var foot_h: float = 64.0
	var map_rect: Rect2 = Rect2(left + Vector2(14, head_h + 6.0), Vector2(panel_sz.x - 28.0, panel_sz.y - head_h - foot_h - 12.0))
	var bg_tex: Texture2D = CAVERN_BG if v.inside else VILLAGE_BG
	hud.draw_texture_rect(bg_tex, map_rect, false, Color(0.95, 0.96, 0.92, 0.96) if not v.inside else Color(0.93, 0.98, 0.96, 0.97))
	hud.draw_rect(map_rect, Color("0a171422"))
	hud.draw_rect(map_rect, Color("8d754bb8"), false, 1.5)
	_draw_corner_ornaments(hud, map_rect)

	# 4. 道路、广场石板、南寨石墙、弯曲山溪、山下猎径与瀑布灵光。
	if not v.inside:
		_draw_village_terrain(hud, v, map_rect, frame_time)
	else:
		_draw_cavern_terrain(hud, v, map_rect, frame_time)

	# 5. 当前正在行走的寻路珠点。
	if not v.trail.is_empty():
		for i: int in range(0, v.trail.size(), 2):
			var pt: Vector2 = _to_map(v.trail[i], v.inside, map_rect)
			hud.draw_circle(pt, 3.0, Color("ffe28ce0"))
		hud.draw_arc(_to_map(v.trail[-1], v.inside, map_rect), 9.0, 0.0, TAU, 20, GOLD, 2.0, true)

	# 6. 深度排序的手绘微缩建筑、竹林、古木、草人靶与月兰花海。
	var goal_id: String = hud._focus_site()
	var hovered_id: String = _find_hovered_place(v, map_rect, mouse)
	_draw_miniatures(hud, v, map_rect, goal_id, hovered_id, frame_time)

	# 7. 朱红篆印与微型指南针。
	_draw_seal_and_compass(hud, map_rect, v.inside)

	# 8. 地标铭牌按钮（精准避让且保持全部原热区 ID 不变）。
	_draw_place_labels(hud, hot, v, map_rect, mouse, goal_id, frame_time)

	# 9. 玩家方源头像定位标（置顶显示，永不被地名牌遮挡）。
	_draw_player_pin(hud, v, map_rect, frame_time)

	# 10. 底部卷尾栏：足迹统计、图例与动态地标详情卡。
	var foot_rect: Rect2 = Rect2(left + Vector2(14, map_rect.end.y + 6.0), Vector2(panel_sz.x - 28.0, foot_h - 12.0))
	_draw_footer(hud, v, ui, foot_rect, hovered_id, goal_id)


func _to_map(p: Vector2, inside: bool, map_rect: Rect2) -> Vector2:
	var scale_x: float = map_rect.size.x / (79.0 if not inside else 34.0)
	var scale_y: float = map_rect.size.y / (73.0 if not inside else 26.5)
	var center: Vector2 = Vector2(1.5, 6.5) if not inside else Vector2(0.0, 80.5)
	var offset: Vector2 = Vector2(-6.0, 6.0) if not inside else Vector2(0.0, 6.0)
	return (p - center) * Vector2(scale_x, scale_y) + map_rect.get_center() + offset


func _clamp_in_map(pt: Vector2, map_rect: Rect2, margin: float = 12.0) -> Vector2:
	return Vector2(
		clampf(pt.x, map_rect.position.x + margin, map_rect.end.x - margin),
		clampf(pt.y, map_rect.position.y + margin, map_rect.end.y - margin)
	)


func _draw_village_terrain(hud: VillageHud, v: VillageWalk, map_rect: Rect2, frame_time: float) -> void:
	# 广场与演武场石砖铺地。
	for plaza: Array in [[Vector2(0.0, 2.0), Vector2(13.0, 7.0)], [Vector2(19.0, 10.0), Vector2(11.0, 11.5)], [Vector2(-21.0, 11.0), Vector2(8.0, 5.5)]]:
		var c: Vector2 = _to_map(plaza[0] as Vector2, false, map_rect)
		var w: float = (plaza[1] as Vector2).x * (map_rect.size.x / 79.0)
		var h: float = (plaza[1] as Vector2).y * (map_rect.size.y / 73.0)
		var r: Rect2 = Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))
		hud.draw_rect(r, Color("c4b68c6e"))
		hud.draw_rect(r, Color("5a4e3688"), false, 1.2)

	# 双遍绘制石板街巷（过滤宽广场占位段、严控端点不溢出画框，路口自然融合无叠色块）。
	var road_segs: Array[Array] = []
	for a: Array in v.world.paths:
		if float(a[1]) <= 50.0 and float(a[4]) < 7.0:
			var p1: Vector2 = _clamp_in_map(_to_map(Vector2(a[0], a[1]), false, map_rect), map_rect, 12.0)
			var p2: Vector2 = _clamp_in_map(_to_map(Vector2(a[2], a[3]), false, map_rect), map_rect, 12.0)
			road_segs.append([p1, p2, float(a[4])])
	for seg: Array in road_segs:
		var p1: Vector2 = seg[0] as Vector2
		var p2: Vector2 = seg[1] as Vector2
		var w_out: float = clampf(float(seg[2]) * 2.7 + 4.0, 7.0, 18.0)
		hud.draw_line(p1, p2, Color("3c33229e"), w_out, true)
		hud.draw_circle(p1, w_out * 0.48, Color("3c33229e"))
		hud.draw_circle(p2, w_out * 0.48, Color("3c33229e"))
	for seg: Array in road_segs:
		var p1: Vector2 = seg[0] as Vector2
		var p2: Vector2 = seg[1] as Vector2
		var w_in: float = clampf(float(seg[2]) * 2.3, 4.5, 14.0)
		hud.draw_line(p1, p2, Color("d4c69ed8"), w_in, true)
		hud.draw_circle(p1, w_in * 0.48, Color("d4c69ed8"))
		hud.draw_circle(p2, w_in * 0.48, Color("d4c69ed8"))
		hud.draw_line(p1, p2, Color("efe4c25e"), maxf(1.2, w_in * 0.28), true)

	# 兽皮图标记的山下猎径虚线。
	if v.hunt >= 3:
		var hunt_pts: PackedVector2Array = []
		for hid: String in ["gate", "hamlet", "camp", "tracks"]:
			hunt_pts.append(_clamp_in_map(_to_map(v.point(hid), false, map_rect), map_rect, 12.0))
		for hi: int in range(hunt_pts.size() - 1):
			hud.draw_dashed_line(hunt_pts[hi], hunt_pts[hi + 1], Color("e7af74e6"), 2.4, 6.0)

	# 南寨门两侧石筑寨墙。
	for blk: Array in v.world.blocks:
		var a: Vector2 = _clamp_in_map(_to_map(Vector2(blk[0], blk[1]), false, map_rect), map_rect, 12.0)
		var b: Vector2 = _clamp_in_map(_to_map(Vector2(float(blk[0]) + float(blk[2]), float(blk[1]) + float(blk[3])), false, map_rect), map_rect, 12.0)
		var wr: Rect2 = Rect2(a, Vector2(maxf(4.0, b.x - a.x), maxf(5.0, b.y - a.y)))
		hud.draw_rect(wr, Color("464338dd"))
		hud.draw_rect(Rect2(wr.position, Vector2(wr.size.x, 2.0)), Color("9d957dcc"))

	# 平滑弯曲的山溪与动态水波。
	if _smooth_stream.is_empty():
		var raw: PackedVector2Array = []
		for pt: Array in v.world.stream:
			raw.append(VillageWalk.vec(pt))
		_smooth_stream = _chaikin_smooth(raw, 2)
	var stream_pts: PackedVector2Array = []
	for sp: Vector2 in _smooth_stream:
		stream_pts.append(_clamp_in_map(_to_map(sp, false, map_rect), map_rect, 10.0))
	if stream_pts.size() >= 2:
		hud.draw_polyline(stream_pts, Color("1d47415c"), 18.0, true)
		hud.draw_polyline(stream_pts, Color("317672d4"), 11.0, true)
		hud.draw_polyline(stream_pts, Color("8ee3d78c"), 3.6, true)
		var pulse_idx: int = int(fmod(frame_time * 7.0, float(stream_pts.size() - 1)))
		for k: int in range(0, stream_pts.size() - 1, 3):
			var idx: int = (k + pulse_idx) % (stream_pts.size() - 1)
			hud.draw_line(stream_pts[idx], stream_pts[idx + 1], Color("d9fff8a6"), 2.2, true)

	# 瀑后石缝处的水帘瀑布灵雾。
	var wf: Vector2 = _clamp_in_map(_to_map(VillageWalk.vec(v.world.waterfall), false, map_rect), map_rect, 18.0)
	var wave: float = 0.5 + 0.5 * sin(frame_time * 3.4)
	hud.draw_circle(wf, 17.0 + wave * 4.0, Color("9ef5eb36"))
	hud.draw_circle(wf, 9.0 + wave * 2.0, Color("d4fffa66"))
	hud.draw_arc(wf, 13.0 + wave * 5.0, 0.0, TAU, 24, Color("c6fff888"), 1.6, true)


func _draw_cavern_terrain(hud: VillageHud, v: VillageWalk, map_rect: Rect2, frame_time: float) -> void:
	# 地下溶洞改绘灵泉汀步石阶，不遮挡手绘水墨岩洞细节。
	var p1: Vector2 = _to_map(v.point("stairs"), true, map_rect)
	var p2: Vector2 = _to_map(v.point("spring"), true, map_rect)
	var steps: int = 11
	for i: int in range(1, steps):
		var t: float = float(i) / float(steps)
		var pt: Vector2 = p1.lerp(p2, t) + Vector2(sin(t * PI * 2.0) * 14.0, 0.0)
		hud.draw_circle(pt + Vector2(0.0, 2.0), 8.5, Color("091a1866"))
		hud.draw_circle(pt, 7.2, Color("c8c0a2c8"))
		hud.draw_arc(pt, 7.2, 0.0, TAU, 16, Color("ffda8e88"), 1.2, true)
	var sp: Vector2 = _to_map(v.point("spring"), true, map_rect)
	var glow: float = 0.5 + 0.5 * sin(frame_time * 2.6)
	hud.draw_circle(sp, 66.0 + glow * 10.0, Color("5ce1be28"))
	hud.draw_circle(sp, 38.0 + glow * 6.0, Color("9af7df42"))
	hud.draw_arc(sp, 46.0 + glow * 8.0, 0.0, TAU, 36, Color("ffda8e72"), 1.8, true)


func _draw_miniatures(hud: VillageHud, v: VillageWalk, map_rect: Rect2, goal_id: String, hovered_id: String, frame_time: float) -> void:
	var sprites: Array[Dictionary] = []
	if not v.inside:
		# 1. 全部 32 座手绘古建微缩图（来自 town.png 3x3 透明图集）。
		for h: Array in v.world.houses:
			var sid: int = int(h[0])
			var wp: Vector2 = Vector2(float(h[1]), float(h[2]))
			var w_px: float = clampf(float(h[3]) * 7.0, 32.0, 74.0)
			if sid == 0:
				w_px = 84.0
			elif sid == 6:
				w_px = 64.0
			sprites.append({"z": wp.y, "pos": _to_map(wp, false, map_rect), "town": true, "id": sid, "w": w_px})

		# 1b. 山脚猎户茅屋与林间猎营帐篷微缩图（来自 hd/hunt.png）。
		for oh: Array in v.world.get("outskirts", []):
			var oid: int = int(oh[0])
			var owp: Vector2 = Vector2(float(oh[1]), float(oh[2]))
			var ow_px: float = clampf(float(oh[3]) * 8.2, 32.0, 52.0)
			sprites.append({"z": owp.y, "pos": _to_map(owp, false, map_rect), "hunt": true, "id": oid, "w": ow_px})

		# 1c. 年中考核阶段显露的树屋/猪王/藏袋/考棚微缩图（来自 hd/midyear.webp）。
		for mp: Array in v.world.get("midyear", {}).get("props", []):
			var mid: String = str(mp[0])
			if not v.revealed(mid) or not v.world.places.has(mid):
				continue
			var mwp: Vector2 = v.point(mid) - Vector2(0.0, float(mp[6]) * 0.4)
			if mp.size() > 7:
				mwp.x += float(mp[7]) * 0.5
			var mw_px: float = clampf(float(mp[5]) * 7.8, 28.0, 58.0)
			sprites.append({"z": mwp.y, "pos": _to_map(mwp, false, map_rect), "midyear": true, "rect": Rect2(mp[1], mp[2], mp[3], mp[4]), "key": "mid_" + mid, "w": mw_px})

		# 2. 场景内的竹丛、古树、桃花树、山石与月石碑（来自 props.png）。
		for pr: Array in v.world.props:
			var pid: int = int(pr[0])
			var wp: Vector2 = Vector2(float(pr[1]), float(pr[2]))
			if wp.y > 50.0 or pid not in [0, 1, 2, 3, 7]:
				continue
			var w_px: float = clampf(float(pr[3]) * 4.5, 18.0, 38.0)
			sprites.append({"z": wp.y, "pos": _to_map(wp, false, map_rect), "town": false, "id": pid, "w": w_px})

		# 3. 青矛竹林补充竹海意象、演武场补充草人靶微缩图。
		for bpt: Vector2 in [Vector2(15.5, -21.0), Vector2(18.0, -21.5), Vector2(21.2, -19.8), Vector2(16.2, -18.2), Vector2(24.0, -17.5)]:
			sprites.append({"z": bpt.y, "pos": _to_map(bpt, false, map_rect), "town": false, "id": 0, "w": 32.0})
		for tgt: Array in v.world.targets:
			var tw: Vector2 = VillageWalk.vec(tgt)
			sprites.append({"z": tw.y, "pos": _to_map(tw, false, map_rect), "town": false, "id": 10, "w": 16.0})
	else:
		# 地下溶洞月兰花海与月石碑。
		for ox: float in [-4.5, -2.0, 0.0, 2.2, 4.6]:
			var wp: Vector2 = Vector2(ox, 73.2 + sin(ox) * 1.4)
			sprites.append({"z": wp.y, "pos": _to_map(wp, true, map_rect), "town": false, "id": 6, "w": 34.0})
		sprites.append({"z": 71.0, "pos": _to_map(Vector2(0.0, 71.0), true, map_rect), "town": false, "id": 7, "w": 38.0})

	sprites.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["z"]) < float(b["z"]))

	# 目标 / 悬停地点的地面金色光环。
	for highlight_id: String in [goal_id, hovered_id]:
		if highlight_id.is_empty() or not v.world.places.has(highlight_id) or not v.local(highlight_id) or not v.revealed(highlight_id):
			continue
		var hp: Vector2 = _to_map(v.point(highlight_id), v.inside, map_rect)
		var pulse: float = 0.5 + 0.5 * sin(frame_time * 4.2)
		var is_goal: bool = highlight_id == goal_id
		var col: Color = Color("ffda8e44") if is_goal else Color("99e9ce44")
		hud.draw_circle(hp, (22.0 if is_goal else 18.0) + pulse * 5.0, col)
		hud.draw_arc(hp, (22.0 if is_goal else 18.0) + pulse * 5.0, 0.0, TAU, 28, GOLD if is_goal else JADE, 2.0, true)

	for item: Dictionary in sprites:
		var tex: Texture2D
		if bool(item.get("midyear", false)):
			tex = _midyear_piece(str(item["key"]), item["rect"] as Rect2)
		elif bool(item.get("hunt", false)):
			tex = _hunt_piece(int(item["id"]))
		else:
			tex = _piece(int(item["id"]), bool(item["town"]))
		var pos: Vector2 = item["pos"] as Vector2
		var w: float = float(item["w"])
		var h: float = w * float(tex.get_height()) / maxf(1.0, float(tex.get_width()))
		var top_y: float = maxf(map_rect.position.y + 4.0, pos.y - h * 0.82)
		var draw_rect: Rect2 = Rect2(pos.x - w * 0.5, top_y, w, h)
		if not map_rect.intersects(draw_rect):
			continue
		# 柔和接触阴影。
		hud.draw_set_transform(Vector2(pos.x, top_y + h * 0.84), 0.0, Vector2(1.0, 0.38))
		hud.draw_circle(Vector2.ZERO, w * 0.36, Color(0.06, 0.09, 0.07, 0.32))
		hud.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		hud.draw_texture_rect(tex, draw_rect, false, Color(0.96, 0.95, 0.90, 0.96))


func _draw_place_labels(hud: VillageHud, hot: Dictionary, v: VillageWalk, map_rect: Rect2, mouse: Vector2, goal_id: String, frame_time: float) -> void:
	for id: String in v.world.places:
		if not v.local(id) or not v.revealed(id):
			continue
		var base: Vector2 = _to_map(v.point(id), v.inside, map_rect)
		var name_text: String = str(v.world.places[id].name)
		var is_goal: bool = id == goal_id
		var is_seen: bool = v.seen.has(id)
		var pin_col: Color = GOLD if is_goal else (JADE if is_seen else IVORY)

		# 坐标点钉子。
		hud.draw_circle(base, 4.5, Color("091614"))
		hud.draw_circle(base, 2.8, pin_col)

		# 紧凑古风铭牌（位于建筑下方微偏，避免遮挡主体飞檐，同时避免相邻两处与出生点头像重叠）。
		var label_pos: Vector2 = _label_pos(id, base, map_rect)

		var w: float = maxf(54.0, float(name_text.length()) * 14.5 + 20.0)
		var h: float = 26.0
		var r: Rect2 = Rect2(label_pos - Vector2(w, h) * 0.5, Vector2(w, h))
		hot[id] = r
		var hovered: bool = r.has_point(mouse)
		var bg: Color = Color("24423af7") if hovered else (Color("241e10f0") if is_goal else Color("0d1c19e6"))
		var border: Color = GOLD if (is_goal or hovered) else (Color("67bca0cc") if is_seen else Color("a89368b8"))
		hud._panel(r, bg, border)
		hud._text(name_text, label_pos + Vector2(0.0, 5.2), 14, pin_col, true)
		if is_goal:
			var bob: float = sin(frame_time * 4.5) * 2.5
			var tip: Vector2 = Vector2(label_pos.x, r.position.y - 4.0 + bob)
			hud.draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, -7), tip + Vector2(5, -7), tip]), GOLD)


func _draw_player_pin(hud: VillageHud, v: VillageWalk, map_rect: Rect2, frame_time: float) -> void:
	var p: Vector2 = _to_map(v.pos, v.inside, map_rect)
	var pulse: float = 0.5 + 0.5 * sin(frame_time * 4.0)
	hud.draw_circle(p, 16.0 + pulse * 4.0, Color("7ef2cf38"))
	hud.draw_circle(p, 13.5, Color("091b18f2"))
	hud.draw_arc(p, 13.5, 0.0, TAU, 28, GOLD, 2.2, true)
	hud.draw_texture_rect_region(HERO_SHEET, Rect2(p - Vector2(10.0, 10.0), Vector2(20.0, 20.0)), Rect2(138, 8, 98, 98))


func _draw_seal_and_compass(hud: VillageHud, map_rect: Rect2, inside: bool) -> void:
	# 左上朱红方印。
	var sr: Rect2 = Rect2(map_rect.position + Vector2(18, 16), Vector2(44, 44))
	hud.draw_rect(sr, Color("8e261c28"))
	hud.draw_rect(sr, SEAL_RED, false, 2.0)
	hud.draw_rect(sr.grow(-3.0), Color("b2382b88"), false, 1.0)
	hud._text("灵泉" if inside else "青茅", sr.position + Vector2(22, 19), 13, Color("e65a4b"), true, true)
	hud._text("溶洞" if inside else "古月", sr.position + Vector2(22, 36), 13, Color("e65a4b"), true, true)

	# 左下古风指南针。
	var cc: Vector2 = Vector2(map_rect.position.x + 42.0, map_rect.end.y - 40.0)
	hud.draw_circle(cc, 22.0, Color("0d1c19c8"))
	hud.draw_arc(cc, 22.0, 0.0, TAU, 28, Color("c9a567b8"), 1.4, true)
	hud.draw_colored_polygon(PackedVector2Array([cc + Vector2(0, -16), cc + Vector2(4, 0), cc + Vector2(-4, 0)]), Color("d65a47"))
	hud.draw_colored_polygon(PackedVector2Array([cc + Vector2(0, 16), cc + Vector2(4, 0), cc + Vector2(-4, 0)]), Color("9fb8ad"))
	hud.draw_line(cc + Vector2(-14, 0), cc + Vector2(14, 0), Color("c9a56788"), 1.2, true)
	hud._text("北", cc + Vector2(0, -25), 11, GOLD, true)
	hud._text("南", cc + Vector2(0, 34), 11, IVORY, true)


func _draw_footer(hud: VillageHud, v: VillageWalk, ui: Dictionary, foot_rect: Rect2, hovered_id: String, goal_id: String) -> void:
	hud._panel(foot_rect, Color("091614eb"), Color("c9a56777"))
	hud._text(ui.site % [v.seen.size(), v.world.places.size()], foot_rect.position + Vector2(16, 22), 15, JADE)
	hud._text("● 自身位置    ◆ 当前目标    ● 已探地标", foot_rect.position + Vector2(16, 42), 12, Color("c6beaa"))

	var focus_id: String = hovered_id
	if focus_id.is_empty():
		focus_id = goal_id if (not goal_id.is_empty() and v.world.places.has(goal_id)) else v.nearest()
	if not focus_id.is_empty() and v.world.places.has(focus_id):
		var place: Dictionary = v.world.places[focus_id]
		var dist_m: int = ceili(v.pos.distance_to(v.point(focus_id)))
		var badge: String = "当前目标" if focus_id == goal_id else ("已探访" if v.seen.has(focus_id) else "未探访")
		var line1: String = "【%s】  ·  距此 %d 米  ·  %s" % [str(place.name), dist_m, badge]
		var line2: String = str(place.desc)
		var sep_x: float = foot_rect.position.x + 292.0
		hud.draw_line(Vector2(sep_x, foot_rect.position.y + 8), Vector2(sep_x, foot_rect.end.y - 8), Color("c9a56744"), 1.0)
		hud._text(line1, Vector2(sep_x + 16.0, foot_rect.position.y + 22.0), 15, GOLD)
		hud._text(line2, Vector2(sep_x + 16.0, foot_rect.position.y + 43.0), 13, IVORY)
	else:
		hud._text(ui.map_hint, foot_rect.position + Vector2(320, 32), 14, IVORY)


func _draw_corner_ornaments(hud: VillageHud, r: Rect2) -> void:
	var len_c: float = 16.0
	var col: Color = Color("e3c278cc")
	var pts: Array[Array] = [
		[r.position, Vector2(1, 0), Vector2(0, 1)],
		[Vector2(r.end.x, r.position.y), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, -1)],
		[r.end, Vector2(-1, 0), Vector2(0, -1)],
	]
	for c: Array in pts:
		var o: Vector2 = c[0] as Vector2
		hud.draw_line(o, o + (c[1] as Vector2) * len_c, col, 2.2)
		hud.draw_line(o, o + (c[2] as Vector2) * len_c, col, 2.2)


func _btn(hud: VillageHud, hot: Dictionary, mouse: Vector2, id: String, text: String, at: Vector2, w: float, col: Color, h: float, px: int) -> void:
	var r: Rect2 = Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h))
	hot[id] = r
	hud._panel(r, Color("244139f5") if r.has_point(mouse) else INK_BG, col if col == GOLD else EDGE)
	hud._text(text, at + Vector2(0.0, float(px) * 0.35), px, col, true)


func _label_pos(id: String, base: Vector2, map_rect: Rect2) -> Vector2:
	var label_pos: Vector2 = base + Vector2(0.0, 14.0)
	if id == "hall":
		label_pos = base + Vector2(0.0, -76.0)
	elif id == "room":
		label_pos += Vector2(-8.0, -4.0)
	elif id == "shop":
		label_pos += Vector2(10.0, 8.0)
	elif id == "grotto":
		label_pos += Vector2(-18.0, 10.0)
	elif id == "king_pass":
		label_pos += Vector2(0.0, -24.0)
	elif id == "red_circle":
		label_pos += Vector2(0.0, -10.0)
	label_pos.x = clampf(label_pos.x, map_rect.position.x + 48.0, map_rect.end.x - 48.0)
	label_pos.y = clampf(label_pos.y, map_rect.position.y + 20.0, map_rect.end.y - 18.0)
	return label_pos


func _find_hovered_place(v: VillageWalk, map_rect: Rect2, mouse: Vector2) -> String:
	for id: String in v.world.places:
		if not v.local(id) or not v.revealed(id):
			continue
		var base: Vector2 = _to_map(v.point(id), v.inside, map_rect)
		var label_pos: Vector2 = _label_pos(id, base, map_rect)
		var w: float = maxf(54.0, float(str(v.world.places[id].name).length()) * 14.5 + 20.0)
		if Rect2(label_pos - Vector2(w, 26.0) * 0.5, Vector2(w, 26.0)).has_point(mouse):
			return id
	return ""


func _hunt_piece(id: int) -> Texture2D:
	var key: int = 100 + id
	if not _pieces.has(key):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = VillageArt.HUNT
		atlas.region = VillageArt.FOREST[clampi(id, 0, VillageArt.FOREST.size() - 1)]
		atlas.filter_clip = true
		_pieces[key] = atlas
	return _pieces[key] as Texture2D


func _midyear_piece(key: String, region: Rect2) -> Texture2D:
	if not _pieces.has(key):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = VillageArt.MIDYEAR
		atlas.region = region
		atlas.filter_clip = true
		_pieces[key] = atlas
	return _pieces[key] as Texture2D


func _piece(id: int, town: bool) -> Texture2D:
	var key: int = id + (20 if town else 0)
	if not _pieces.has(key):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = TOWN_SHEET if town else PROPS_SHEET
		var cols: int = 3 if town else 4
		var rows: Array[int] = VillageArt.TOWN_ROWS if town else VillageArt.ROWS
		var w: float = float(atlas.atlas.get_width()) / float(cols)
		var row: int = floori(float(id) / float(cols))
		atlas.region = Rect2(w * float(id % cols) + 3.0, float(rows[row]) + 2.0, w - 6.0, float(rows[row + 1] - rows[row]) - 4.0)
		atlas.filter_clip = true
		_pieces[key] = atlas
	return _pieces[key] as Texture2D


func _chaikin_smooth(pts: PackedVector2Array, iterations: int) -> PackedVector2Array:
	var cur: PackedVector2Array = pts
	for _it: int in iterations:
		if cur.size() < 3:
			break
		var nxt: PackedVector2Array = PackedVector2Array([cur[0]])
		for i: int in range(cur.size() - 1):
			var a: Vector2 = cur[i]
			var b: Vector2 = cur[i + 1]
			nxt.append(a.lerp(b, 0.25))
			nxt.append(a.lerp(b, 0.75))
		nxt.append(cur[-1])
		cur = nxt
	return cur
