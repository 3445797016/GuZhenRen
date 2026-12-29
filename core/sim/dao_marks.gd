extends RefCounted
## 主线永久道痕。总量与倍率由同一份计数派生，成体只改变结算。
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dao_marks.json"))
var focus: String = cfg.first
var counts: Dictionary = {}


## 所有异道也计入传送负担。
func total() -> int:
	var result: int = 0
	for key: String in counts:
		result += int(counts[key])
	return result


## 每次只接受已登记流派的正增量。
func add(path: String, amount: int) -> void:
	if cfg.names.has(path) and amount>0:
		counts[path] = mini(int(cfg.limit),int(counts.get(path,0))+mini(amount,int(cfg.limit)))


## 升仙和每轮成功渡劫按到达的境界落痕。
func trial(rank: int, stage: int) -> void:
	var gain: int = int(cfg.gain[rank])
	add(focus,gain)
	add(cfg.secondary[stage % cfg.secondary.size()],roundi(gain*cfg.portion))


## 同道每千道多一倍基础威能，异道折损为独立平衡参数。
func factor(path: String, sovereign: bool) -> float:
	var same: int = counts.get(path,0)
	var foreign: int = 0 if sovereign else total()-same
	return (1.0+same/float(cfg.unit))/(1.0+foreign/float(cfg.friction))


## 只缩放正值，避免小额效果变为零。
func scale(amount: int, path: String, sovereign: bool) -> int:
	return maxi(1,roundi(amount*factor(path,sovereign))) if amount>0 else amount


## 主修与累计量一起存档。
func snapshot() -> Dictionary:
	return {"focus":focus,"counts":counts.duplicate()}


## 旧档由调用端提供空白快照。拒绝损坏字段，校验完成后再替换。
func restore(raw: Variant) -> bool:
	if not raw is Dictionary or not raw.get("counts") is Dictionary or not raw.get("focus") is String or not cfg.names.has(raw.focus):
		return false
	var clean: Dictionary = {}
	for path: Variant in raw.counts:
		var n: Variant = raw.counts[path]
		if not cfg.names.has(path) or typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0 or n>cfg.limit or int(n)!=n:
			return false
		clean[path] = int(n)
	counts = clean
	focus = raw.focus
	return true


## 只有明确的多主道杀招才另算内耗。兼修的主道相加，其余道痕仍按身体结算。
func profile(row: Dictionary, sovereign: bool) -> Dictionary:
	var primary: String = cfg.moves[row.name]
	var paths: Array = cfg.compound.get(row.name,[primary])
	var same: int = 0
	var names: PackedStringArray = []
	for key: String in paths:
		same += int(counts.get(key,0))
		names.append(cfg.names[key])
	var foreign: int = 0 if sovereign else total()-same
	var power: float = (1.0+same/float(cfg.unit))/(1.0+foreign/float(cfg.friction))
	var loss: float = 0.0
	var cost: int = int(row.get("soul_cost",0))
	if paths.size()>1:
		var relief: float = float(cfg.harmony)/(cfg.harmony+counts.get(cfg.heaven,0))
		loss = cfg.internal_loss*relief
		power *= cfg.combined_base*(1.0-loss)
		cost = ceili(cost*relief)
	return {"names":"＋".join(names),"loss":loss,"power":power,"cost":cost}


## 仅在其他资源和目标都校验通过后扣除。以出招前的道痕确定本次威能。
func pay_soul(cost: int) -> bool:
	if cost<0 or cost>counts.get(cfg.soul,0):
		return false
	if cost>0:
		counts[cfg.soul] -= cost
	return true


## 传送另有承载上限。复合调和只增加可承受的余量，不减免身体负担。
func capacity(row: Dictionary, sovereign: bool) -> int:
	var base: int = int(cfg.carry[row.name])
	if row.name==cfg.assisted_move:
		return base+int(counts.get(cfg.heaven,0)*cfg.assist)
	if not cfg.compound.has(row.name):
		return base
	var info: Dictionary = profile(row,sovereign)
	var gain: float = maxf(0.0,info.power-cfg.combined_base*(1.0-cfg.internal_loss))
	return base+roundi(base*cfg.transport_bonus*minf(gain,cfg.transport_cap))
