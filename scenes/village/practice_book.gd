class_name PracticeBook
extends "res://scenes/village/essence_sea.gd"
## 与原图鉴共用图版和搜索框。分页只影响展示，操作通过稳定的蛊 ID 结算。
signal changed
var mode: bool = false
var tab: int = 0
var index: int = 0
var scroll: int = 0
var rows: Array = []
var art_by_id: Dictionary = {}
var notice: String = ""
var p: GuPractice
var t: Dictionary
const PER_PAGE: int = 10


## 从选中图格进入对应蛊的管理页。
func toggle_practice(inner: bool = false) -> void:
	mode = not mode
	search.text = ""
	search.release_focus()
	if mode:
		p = v.practice
		p.reserve = floori(v.power)
		t = p.ui
		for card: Dictionary in catalog.entries:
			art_by_id[p.ids[card.title]] = card
		tab = 1 if inner else 0
		notice = ""
		_refresh(p.ids[cards[picked].title] if not inner and not cards.is_empty() else "")
	else:
		sea.hide()
		search.show()
		_filter("")
	queue_redraw()


func _limit() -> int:
	return SEA_PAGE if tab==1 else PER_PAGE


func _refresh(id: String = "") -> void:
	rows.clear()
	sea.visible = tab==1
	sea_detail = false
	search.visible = tab==0 or (tab==1 and p.bag.size()>SEA_PAGE and v.step>=v.world.abilities.aperture)
	if tab==1 and v.step<v.world.abilities.aperture:
		index = 0
		scroll = 0
		queue_redraw()
		return
	match tab:
		0,1:
			for key: String in p.items:
				var item: Dictionary = p.items[key]
				if tab==1 and not p.bag.has(key):
					continue
				if search.text.strip_edges().is_empty() or search.text.strip_edges() in item.name or search.text.strip_edges() in item.get("alias",""):
					rows.append(key)
			var order: Dictionary = {}
			for card: Dictionary in catalog.entries:
				order[p.ids[card.title]] = order.size()
			rows.sort_custom(func(a: String,bid: String) -> bool:
				if p.items[a].rank!=p.items[bid].rank:
					return p.items[a].rank<p.items[bid].rank
				return order.get(a,999)<order.get(bid,999))
		2: rows = p.book.recipes.duplicate()
		3: rows = p.book.moves.duplicate()
	index = maxi(0,rows.find(id)) if id!="" and tab<2 else 0
	scroll = floori(float(index)/_limit())
	queue_redraw()


func _filter(term: String) -> void:
	if mode:
		_refresh()
	else:
		super._filter(term)


func _turn(to: int) -> void:
	if not mode:
		super._turn(to)
	elif rows.size()>0:
		scroll = clampi(scroll+signi(to-page),0,ceili(float(rows.size())/_limit())-1)
		index = scroll*_limit()
		sea_detail = false
		queue_redraw()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and not search.has_focus() and event.keycode==KEY_H and not enlarged:
		toggle_practice()
		get_viewport().set_input_as_handled()
	else:
		super._input(event)


func _activate(key: String) -> void:
	if key=="switch":
		toggle_practice()
		return
	if not mode or key=="close":
		super._activate(key)
		return
	search.release_focus()
	notice = ""
	var id: String = rows[index] if tab<2 and not rows.is_empty() else ""
	if key=="back_sea":
		sea_detail = false
	elif key.begins_with("tab"):
		tab = key.substr(3).to_int()
		search.text = ""
		_refresh(id)
	elif key.begins_with("row"):
		index = key.substr(3).to_int()
		sea_detail = tab==1
	elif key.begins_with("part"):
		tab = 0
		search.text = ""
		_refresh(key.substr(4))
	elif key in ["prev","next"]:
		_turn(page+(1 if key=="next" else -1))
	elif key=="field":
		if v.spar.active:
			return
		toggle_practice()
		closed.emit()
		navigate.emit(v.forest.cfg.exit if v.in_forest() else (v.world.exit if v.inside else ("patrol" if v.passed() else v.world.arena.field)))
		return
	elif v.step<v.world.abilities.blade:
		notice = t.unlock
	elif not v.passed() and key in ["combine","promote","train","relic","wash","channel","brew","rest"]:
		notice = t.blocked
	elif v.spar.active:
		notice = t.locked
	else:
		var old_day: int = p.day
		var old_stage: int = p.stage
		p.reserve = floori(v.power)
		match key:
			"peak":
				notice = p.build_peak()
			"wash","channel":
				notice = v.wash(key=="channel")
			"brew","rest":
				var start: float = v.hours
				var outcome: String = v.cultivate(key)
				if outcome=="rested":
					notice = t.wall_rested % (v.hours-start)
				elif outcome=="brewed":
					notice = t.wall_brewed
				elif outcome=="full":
					notice = t.wall_full
				else:
					notice = t.wrong if outcome=="wrong_wine" else (t.stone_lock if p.stone else t.power)
			"day":
				var prior_money: int = p.money
				p.tick_day()
				notice = t.time % [p.money-prior_money,p.lost]
				if p.mountain_news!="":
					notice = p.mountain_news
				if tab<2:
					_refresh(id)
			"train","relic":
				if key=="train" and p.crystal():
					tab = 1
					search.text = ""
					_refresh()
					notice = t.wall_timeout
					return
				var prev_marks: int = p.marks.total()
				notice = p.train(key=="relic")
				if old_stage!=p.stage:
					v.power = minf(v.rules.capacity,v.power+v.middle)
					v.middle = 0.0
				if key=="train" and p.lost>0 and notice==p.realm():
					notice += "   "+t.died % p.lost
				if p.marks.total()>prev_marks:
					notice += p.marks.cfg.ui.gain % (p.marks.total()-prev_marks)
			"promote":
				notice = p.manage(key,id)
				if notice==t.ok:
					notice = p.book.border.ui.promoted
			"buy","refine","feed":
				notice = p.manage(key,id)
				if key=="refine" and notice==t.ok:
					v.power = minf(v.rules.capacity-v.middle,p.reserve+fmod(v.power,1.0))
					AudioManager.play("refine_ok")
				elif notice == t.ok:
					AudioManager.play("ui_click")
				else:
					AudioManager.play("refine_fail")
			"combine":
				notice = p.combine(index,tab==3)
				AudioManager.play("refine_ok" if notice == t.ok else "refine_fail")
			_:
				if key.begins_with("slot"):
					notice = p.manage("equip",id,key.substr(4).to_int())
					AudioManager.play("ui_click")
		if key in ["train", "relic", "promote"] and (old_stage != p.stage or notice == p.book.border.ui.promoted or notice == p.realm()):
			AudioManager.play("breakthrough")
		elif key in ["day", "rest", "brew", "wash", "channel", "peak"]:
			AudioManager.play("ui_click")
		if p.day>old_day and key in ["wash","channel","rest"]:
			if p.lost>0:
				notice += " · "+t.died % p.lost
			_refresh(id)
		elif p.day>old_day:
			v.hours += 24*(p.day-old_day)
			if not p.stone:
				v.power = v.rules.capacity-v.middle
			v.healing = 0
			v.cut_target = -1
		p.reserve = floori(v.power)
		changed.emit()
	queue_redraw()


func _draw() -> void:
	if not mode:
		super._draw()
		if not enlarged:
			_button("switch",Rect2(422,34,148,40),v.practice.ui.open)
		return
	_zones.clear()
	if tab==1:
		draw_set_transform(_origin,0,Vector2.ONE*_scale)
		_draw_sea()
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("071713dc"))
	draw_set_transform(_origin,0,Vector2.ONE*_scale)
	draw_rect(Rect2(19,13,1242,694),JADE)
	draw_rect(Rect2(23,17,1234,686),GOLD,false,1)
	draw_rect(Rect2(31,89,1218,606),PAPER)
	_ink(t.title,133,66,35,PAPER,true)
	_button("switch",Rect2(232,34,132,40),t.back)
	_ink(p.realm(),468,61,20,GOLD)
	_ink(t.stock % [p.day,p.money],685,61,16,PAPER)
	if p.years>0:
		_ink(t.years % p.years,958,61,16,GOLD)
	_button("close",Rect2(1105,34,124,40),_ui.back,true)
	for i: int in t.tabs.size():
		_button("tab"+str(i),Rect2(53+i*140,107,128,44),t.tabs[i],tab==i)
	_button("day",Rect2(782,107,196,44),t.day)
	_button("field",Rect2(995,107,224,44),t.field)
	if tab==4:
		_progression()
	else:
		draw_rect(Rect2(560,170,660,397),Color("fff2d5"))
		draw_rect(Rect2(560,170,660,397),EDGE,false,1)
		_list_rows()
		if rows.is_empty():
			_ink(t.none if tab==1 else _ui.blank,888,372,22)
		elif tab<2:
			_item(rows[index])
		else:
			_formula(rows[index])
	draw_line(Vector2(55,582),Vector2(1225,582),EDGE)
	for i: int in 4:
		var label: String = t.empty
		if i<3 and p.slots[i]!="":
			label = p.items[p.slots[i]].name
		if i==3 and p.move>=0:
			label = p.book.moves[p.move].name
		_ink(t.slot % [i+1,label],192+294*i,619,21,JADE,true)
	draw_rect(Rect2(53,638,1170,41),JADE)
	_ink(notice if notice!="" else (t.locked if v.spar.active else t.hot),638,665,18,GOLD)


func _list_rows() -> void:
	for j: int in mini(PER_PAGE,rows.size()-scroll*PER_PAGE):
		var i: int = j+scroll*PER_PAGE
		var title: String
		if tab<2:
			var item: Dictionary = p.items[rows[i]]
			title = p.book.ranks[p.travel_rank() if rows[i]==p.book.border.travel else item.rank]+"  "+item.name
			if p.bag.has(rows[i]):
				title += "  · "+str(p.count(rows[i]))
		elif tab==2:
			title = p.items[rows[i].out].name
			if rows[i].has("quantity"):
				title = t.qty % [title,int(rows[i].quantity)]
		else:
			title = rows[i].name
		var x: float = 54+(j%2)*248
		var y: float = 176+floori(j/2.0)*66
		_button("row"+str(i),Rect2(x,y,238,56),title,index==i)
	var pages: int = maxi(1,ceili(float(rows.size())/PER_PAGE))
	_button("prev",Rect2(54,516,142,44),t.prev,false,scroll>0)
	_ink(_ui.page % [scroll+1,pages],296,546,20)
	_button("next",Rect2(398,516,142,44),t.next,false,scroll+1<pages)


# 无图版的项目使用题名印，不暗示物品类型或复用别的蛊图。
func _name_seal(item: Dictionary) -> void:
	var center: Vector2 = Vector2(703,249)
	var ink: Color = RED if item.rank>=p.b.immortal else JADE
	draw_circle(center,64,ink)
	draw_arc(center,59,0,TAU,96,GOLD,1.5,true)
	draw_arc(center,55,0,TAU,96,GOLD,0.7,true)
	for side: float in [-1.0,1.0]:
		var dot: Vector2 = center+Vector2(78*side,0)
		draw_circle(dot,3,EDGE)
		draw_line(dot,center+Vector2(108*side,0),EDGE,1)
	var title: String = item.name.trim_suffix("仙蛊").trim_suffix("蛊")
	if title.length()>3:
		title = title.right(3)
	_ink(title,center.x,center.y+10,30 if title.length()==3 else 38,PAPER,true)
	_ink(p.book.ranks[item.rank],center.x,center.y+38,16,GOLD)


func _item(id: String) -> void:
	var item: Dictionary = p.items[id]
	var owned: Dictionary = p.bag.get(id,{"raw":0,"bound":0,"food":0})
	if art_by_id.has(id):
		_picture(art_by_id[id],Rect2(575,174,256,150))
	else:
		_name_seal(item)
	var label: String = t.projection if item.get("projection",false) else _ui.sections[item.rank]
	if id==p.book.border.travel:
		label = _ui.sections[p.travel_rank()]
	_ink(label+"  ·  "+item.name,1018,206,25,INK,true)
	_ink(item.get("description",p.book.types[item.effect]),1018,244,18,JADE)
	_ink(item.get("evidence",t.model),1018,269,14,EDGE)
	var cost: String = t.cost2 % 1 if item.rank>=p.b.immortal else t.cost1 % (int(p.b.gu_cost)+int(item.get("extra_cost",0)))
	if item.effect=="wine":
		cost = t.cost1 % int(v.rules.brew_cost)
	if item.effect=="relic" or item.get("passive",false):
		cost = t.passive if item.get("passive",false) else t.cost3
	var path: String = p.marks.cfg.gu[id]
	_ink(cost+"  ·  "+p.marks.cfg.ui.detail % [p.marks.cfg.names[path],p.marks.factor(path,p.sovereign)],1018,293,16,RED)
	var inventory: String = t.counts % [owned.raw,owned.bound,maxi(0,owned.food)]
	if item.has("storage"):
		inventory = t.kept % [owned.raw,owned.bound]
	_ink(inventory,886,340,19)
	_ink(t.binding % [floori(v.power),p.resistance(id)],886,369,16,JADE)
	var diet: String = t.food % item.food
	if item.has("food_pages"):
		diet += "  ·  "+t.food_ref % item.food_pages
	_ink(diet,886,395,14,JADE)
	var stock_days: int = int(item.get("days",p.b.grain))
	var tip: String = t.no_rank % stock_days
	if not item.get("projection",false) and t.stage_hint[item.rank]!="" and not item.has("food_pages"):
		tip = t.rank_hint % [t.stage_hint[item.rank],stock_days]
	if item.has("period"):
		tip = t.confirmed % [item.period,stock_days]
	if p.frozen.has(id):
		tip = t.thaw % int(p.frozen[id])
	elif id==p.book.snack:
		tip = t.snack_ready % [p.slurry,p.slurry_wait]
	elif item.get("weighted",false) and owned.food>0:
		tip = t.weight_tip % [p.physique.get(id,0),p.weight_limit()]
	elif item.get("forge","")=="wolf" and owned.food>0:
		tip = t.wolf_tip % p.temper.get("wolf",0)
	elif item.has("forge") and owned.food>0:
		tip = t.forge_tip % [p.temper.get(item.forge,0),item.steps,p.toughness()]
	elif p.slurry>0 and p.can_substitute(id):
		tip = t.slurry_use % [p.slurry,p.credit]
	elif item.has("annual"):
		tip = t.tunnel_tip % int(item.toll)
	elif item.get("feed_life",false):
		tip = t.life_tip
	elif id==p.book.blood:
		tip = t.blood_tip
	elif item.has("storage"):
		tip = t.brief_left % p.breaths if item.get("brief",false) and p.breaths>0 else item.storage
	elif id==p.book.grass and p.rain_days>0:
		tip = t.rain_left % p.rain_days
	elif item.get("self_feed",false):
		tip = t.auto
	elif owned.food<=0 and p.bag.has(id):
		tip = t.meal % -int(owned.food)+"  ·  "+t.foodhelp
	_ink(tip,886,420,16,RED)
	var actions: Array[String] = ["buy","refine","feed"]
	for i: int in 3:
		var key: String = actions[i]
		var enabled: bool = key=="buy" or (p.bag.has(id) and (key!="feed" or (not item.has("storage") and not item.get("self_feed",false))))
		var price: int = p.price(key,id)
		var caption: String = t[key] % price if price>0 else t[key].get_slice(" ",0)
		if key=="feed" and p.eye_cost(id)>0 and p.jade>=p.eye_cost(id):
			caption = v.world.stone_forest.ui.jade % [p.jade,p.eye_cost(id)]
		if key=="feed" and item.get("bead_feed",false):
			caption = p.book.border.ui.feed
		if key=="feed" and item.get("feed_life",false):
			var meal: String = p.lifespan_meal()
			if meal!="":
				caption = t.life_pay % p.items[meal].name
			else:
				caption = t.life_meal
		if key=="buy" and id==p.book.border.travel and p.count(id)>0 and p.travel_rank()<p.book.border.promotion.rank:
			key = "promote"
			caption = p.book.border.ui.promote % [int(p.book.border.promotion.money),int(p.book.border.promotion.beads)]
		_button(key,Rect2(584+215*i,445,198,47),caption,false,enabled)
		_button("slot"+str(i),Rect2(584+215*i,510,198,47),t.equip % (i+1),p.slots[i]==id,not item.get("passive",false) and item.effect!="relic")


func _formula(row: Dictionary) -> void:
	var combo: bool = tab==3
	var title: String = row.name+"  ·  "+row.source if combo else p.items[row.out].name
	if not combo and row.has("quantity"):
		title = t.qty % [title,int(row.quantity)]
	_ink(title,888,207,21 if combo else 27,INK,true)
	var path: String = p.marks.cfg.moves[row.name] if combo else p.marks.cfg.gu[row.out]
	var hints: Dictionary = p.marks.cfg.ui
	var detail: String = hints.detail % [p.marks.cfg.names[path],p.marks.factor(path,p.sovereign)]
	var note: String = t.combo if combo else row.get("source",t.note)
	if combo and p.marks.cfg.compound.has(row.name):
		var info: Dictionary = p.marks.profile(row,p.sovereign)
		detail = hints.mixed % [info.names,info.loss*100,info.power]
		note = hints.mix_help
		if info.cost>0:
			note = hints.soul_fee % [info.cost,p.marks.counts.get(p.marks.cfg.soul,0)]
	if row.get("field","")=="transport":
		note = hints.actual_load % p.marks.capacity(row,p.sovereign)
	_ink(t.material+"  ·  "+detail,888,238,16,JADE)
	var i: int = 0
	var tier: int = 0
	var spacing: int = mini(55,floori(174.0/row.parts.size()))
	for id: String in row.parts:
		tier = maxi(tier,p.items[id].rank)
		_button("part"+id,Rect2(655,254+i*spacing,474,spacing-4),t.needpart % [p.items[id].name,int(row.parts[id]),p.count(id)],p.count(id)>=row.parts[id])
		i += 1
	var desc: String = row.get("description",p.book.types[row.effect]) if combo else p.items[row.out].get("description",p.book.types[p.items[row.out].effect])
	if combo:
		desc += "   ·   "+(t.cost2 % int(row.get("bead_cost",2)) if tier>=p.b.immortal else t.cost1 % int(p.b.move_cost))+"   "+t.cost4 % int(p.b.mind_cost)
	elif row.material!="":
		desc += "   ·   "+t.support % row.material
	var px: int = 18
	while px>13 and ThemeDB.fallback_font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>630:
		px -= 1
	_ink(desc,888,454,px,RED)
	if row.get("yama",false):
		note = p.book.theft.ui.fee % [p.book.theft.soul_fee,p.book.theft.drain]
	_ink(note,888,481,17)
	_button("combine",Rect2(678,510,420,48),t.select if combo else t.craft % p.price("craft",row.out),true)


func _progression() -> void:
	for i: int in 9:
		var r: Rect2 = Rect2(56+i*130,189,118,98)
		draw_rect(r,JADE if i+1==p.rank else Color("ebd6ac"))
		draw_rect(r,EDGE,false,1)
		var color: Color = GOLD if i+1==p.rank else INK
		_ink(_ui.sections[i+1],r.get_center().x,227,25,color,true)
		_ink(p.book.essence[i+1],r.get_center().x,263,17,color)
	var steps: int = p.book.stages.size() if p.rank<p.b.immortal else int(p.b.immortal_steps)
	_ink(p.realm()+"   "+(str(p.stage+1)+" / "+str(steps) if p.rank<p.b.max_rank else t.end),329,337,23,JADE)
	_ink(t.ess % [p.book.essence[p.rank],p.beads,p.mind],329,378,19)
	_ink(t.victory % [p.wins,p.total],329,410,17)
	_ink(p.marks.cfg.ui.level % [p.marks.cfg.names[p.marks.focus],p.marks.total()],329,436,16,JADE)
	_ink(t.wall_gate if p.crystal() else t.cost % int(p.b.train),329,461,16,RED)
	_button("train",Rect2(93,490,225,54),t.wall_open if p.crystal() else (t.train if p.stage<steps-1 else t.pass),true)
	_button("relic",Rect2(335,490,225,54),t.relic)
	for i: int in 6:
		var line: String = [t.intro,t.time2,t.intro2,t.challenge,t.foodhelp,t.warning][i]
		_ink(line,905,335+i*41,17,INK)


func _draw_sea() -> void:
	_sea_background(p)
	var cfg: Dictionary = p.book.theft
	if not sea_detail and p.rank>=p.book.patrol_gu.rank:
		_ink(cfg.ui.soul % [p.soul,cfg.limit],640,137,16,PAPER)
	if not sea_detail and p.sovereign:
		var line: String = cfg.ui.empty
		if p.prisoner!="":
			var captive: String = p.items[p.prisoner].name
			line = cfg.ui.ready % captive if p.formation else cfg.ui.wait % [captive,p.holding_days]
		draw_rect(Rect2(36,88,366,90),DARK)
		var ridge: PackedVector2Array = [Vector2(43,165),Vector2(70,117),Vector2(78,126),Vector2(95,97),Vector2(143,165)]
		draw_colored_polygon(ridge,Color("306564"))
		draw_polyline(ridge,GOLD,1.5,true)
		draw_arc(Vector2(93,138),20,0,TAU,32,GOLD,2,true)
		if p.prisoner!="":
			draw_circle(Vector2(93,138),7+sin(_clock*3),PAPER)
		_ink(line,265,114,16,GOLD)
		if p.formation:
			_ink(cfg.ui.array,265,151,16,PAPER)
		else:
			_sea_key("peak",Rect2(147,124,243,42),cfg.ui.build % [cfg.stones,cfg.beads])
	if not sea_detail and v.passed() and p.wall_target()>0 and not v.spar.active:
		_sea_key("wash",Rect2(36,102,148,40),t.wall_burst if p.crystal() else t.wall_wash)
		if p.crystal():
			_sea_key("channel",Rect2(196,102,148,40),t.wall_stone)
		else:
			_sea_key("brew",Rect2(196,102,148,40),t.wall_brew)
		_sea_key("rest",Rect2(1096,102,148,40),t.wall_rest)
		var tip: String = t.wall_hint
		if p.crystal():
			tip = t.wall_channel % [p.b.channel_gain,p.b.channel_hours]
		_ink(tip,192,165,15,PAPER)
	if rows.is_empty():
		var message: String = t.none if search.text.is_empty() else _ui.blank
		if v.step<v.world.abilities.aperture:
			message = "尚未开窍 · 完成开窍大典后内视元海"
		_ink(message,640,332,28,PAPER,true)
	elif sea_detail:
		draw_rect(Rect2(560,170,660,397),Color("fff2d5"))
		draw_rect(Rect2(560,170,660,397),GOLD,false,2)
		draw_set_transform(_origin+Vector2(-326,0)*_scale,0,Vector2.ONE*_scale)
		_float_gu(p,art_by_id,rows[index],0,1)
		_zones.erase("row0")
		draw_set_transform(_origin,0,Vector2.ONE*_scale)
		_item(rows[index])
		var equipped: int = p.slots.find(rows[index])
		if equipped>=0:
			_ink(t.slot % [equipped+1,p.items[rows[index]].name],314,489,19,GOLD)
		_sea_key("back_sea",Rect2(230,514,168,42),"返回元海")
	else:
		var count: int = mini(SEA_PAGE,rows.size()-scroll*SEA_PAGE)
		for j: int in count:
			var idx: int = scroll*SEA_PAGE+j
			_float_gu(p,art_by_id,rows[idx],idx,count)
		if rows.size()>SEA_PAGE:
			_sea_key("prev",Rect2(24,334,70,44),t.prev)
			_sea_key("next",Rect2(1186,334,70,44),t.next)
			_ink(_ui.page % [scroll+1,ceili(float(rows.size())/SEA_PAGE)],640,582,18,PAPER)
	var hint: String = notice
	if p.sovereign and not sea_detail and hint=="":
		hint = p.mountain_news if p.mountain_news!="" else cfg.ui.guide
	if hint=="" and not rows.is_empty():
		hint = t.locked if v.spar.active else ("点选蛊虫 · 查看养炼" if not sea_detail else "")
	if p.crystal() and p.wall>0 and notice=="":
		hint = t.wall_timeout
	var px: int = 16
	while px>11 and ThemeDB.fallback_font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>435:
		px -= 1
	_ink(hint,644,628,px,GOLD)
