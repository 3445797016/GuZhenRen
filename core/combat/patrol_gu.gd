extends RefCounted
## 巡守的副蛊与鬼手暂扣物只随本场战斗存在。真正封存后才进入养炼档。
var held: String = ""
var pending: String = ""
var seconds: float = 0.0
var restored: bool = false
var cfg: Dictionary = {}


## 轮换时跳过已持有的仙蛊，未炼、断粮也算持有。
func prepare(p: GuPractice) -> void:
	cfg = p.book.patrol_gu
	if p.rank<cfg.rank:
		return
	for i: int in cfg.pool.size():
		var id: String = cfg.pool[(p.total+i)%cfg.pool.size()]
		if id!=p.prisoner and not p.bag.has(id) and p.items[id].rank<=p.rank:
			held = id
			return
	held = cfg.fallback


## 月刃蓄势时气息外泄，优先抓月光蛊。月光蛊已失则仍可夺副蛊。
func target(p: GuPractice, charging: bool, stripped: bool) -> String:
	if pending!="":
		return ""
	if not stripped and (charging or held==""):
		return p.book.blade
	return held


## 副蛊离身即失效。凡蛊直接入库，仙蛊需要在脱困前另行封存。
func take(p: GuPractice) -> String:
	var id: String = held
	if id=="" or pending!="":
		return p.ui.no_target
	held = ""
	if p.items[id].rank<p.b.immortal:
		return cfg.ui.stored % p.items[id].name if p.claim_patrol(id) else p.ui.missing
	pending = id
	seconds = cfg.window
	return cfg.ui.caught % [p.items[id].name,int(seconds)]


## 仙元不足时可继续等待。重复仙蛊不收费。
func seal(p: GuPractice) -> String:
	if pending=="" or seconds<=0:
		return p.ui.no_target
	if p.sovereign:
		if p.prisoner!="":
			return p.book.theft.ui.busy
		if p.bag.has(pending) or not cfg.pool.has(pending):
			return p.ui.unique
		p.prisoner = pending
		p.holding_days = int(p.book.theft.days)
		p.mountain_news = ""
		pending = ""
		seconds = 0.0
		return p.book.theft.ui.caught % p.items[p.prisoner].name
	if p.beads<cfg.fee:
		return p.ui.immortal
	if not p.claim_patrol(pending):
		return p.ui.unique if p.bag.has(pending) else p.ui.missing
	var result: String = cfg.ui.stored % p.items[pending].name
	p.beads -= int(cfg.fee)
	pending = ""
	seconds = 0.0
	return result


## 脱困后副蛊归还原主，原主的一次性疗伤次数不重置。
func tick(dt: float) -> String:
	if pending=="" or dt<=0:
		return ""
	seconds = maxf(0,seconds-dt)
	if seconds>0:
		return ""
	held = pending
	pending = ""
	return cfg.ui.escaped


## 持有人如故的巡守濒危时回到开战架势，每场至多一次。
func recover(current: int, maximum: int) -> int:
	if held!="" and held==cfg.heal and not restored and current>0 and current<=maximum*cfg.threshold:
		restored = true
		return maximum
	return current


## 持有风驰时增加追击步速。
func pace(base: float) -> float:
	return base*cfg.speed if held!="" and held==cfg.fast else base


## 力气仙蛊增幅拳脚，小光蛊增幅月刃。
func impact(base: int, ranged: bool) -> int:
	if held!="" and held==(cfg.fallback if ranged else cfg.force):
		return ceili(base*cfg.bonus)
	return base
