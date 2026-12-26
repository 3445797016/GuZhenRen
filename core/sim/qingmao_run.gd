class_name QingmaoRun
extends RefCounted
## 青茅山卷。存档只记录选择，读档时从初始状态重演，不能直接注入元石或蛊。

const BOOK: String = "res://data/qingmao.json"
const LIMIT: int = 128
var book: Dictionary
var page: String
var stats: Dictionary
var history: Array[int] = []
var shots: int = 0
var wounds: int = 0
var last_hit: float = -10.0
var severed: bool = false
var first_missed: bool = false


func _init(source: Dictionary = {}) -> void:
	book = source
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string(BOOK))
		var balance: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
		book.merge(balance.qingmao)
	_reset()


func _reset() -> void:
	page = book.start
	stats = book.initial.duplicate()
	history.clear()
	shots = 0
	wounds = 0
	last_hit = -10.0
	severed = false
	first_missed = false


## 读取当前场景。
func current() -> Dictionary:
	return book.pages[page]


## 检查选项限制，包含库存上限与消耗。
func allowed(index: int) -> bool:
	var options: Array = current().get("choices", [])
	if index < 0 or index >= options.size() or history.size() >= LIMIT:
		return false
	var option: Dictionary = options[index]
	if option.get("shortage", false) and stats.low >= book.brew_cost:
		return false
	if bool(option.get("rest", false)) and stats.low + stats.high >= book.sea:
		return false
	if not book.pages.has(option.to):
		return false
	for key: String in option.get("requires", {}):
		if stats[key] < option.requires[key]:
			return false
	for key: String in option.get("delta", {}):
		var amount: float = stats[key] + option.delta[key]
		if amount < 0 or amount > book.caps.get(key, INF):
			return false
	return true


## 按配置推进情节。无效操作无副作用。
func choose(index: int) -> bool:
	if not allowed(index):
		return false
	var option: Dictionary = current().choices[index]
	for key: String in option.get("delta", {}):
		stats[key] += option.delta[key]
	if option.get("rest", false):
		stats.low = book.sea - stats.high
	history.append(index)
	page = option.to
	return true


## 考核瞄准点的相对高度。横扫首刃可故意打偏，余下两刃要赶在草人自愈前命中。
func aim_y(seconds: float) -> float:
	var exam: Dictionary = book.exam
	return exam.neck + exam.amplitude * sin(seconds * exam.speed)


## 出手后结算真元与奖励，考核结果只结算一次。
func fire(seconds: float, feint: bool = false) -> bool:
	if page != book.exam.page or seconds < 0.0 or not is_finite(seconds):
		return false
	var exam: Dictionary = book.exam
	shots += 1
	stats.low -= exam.cost
	var hit: bool = not (feint and shots == 1) and absf(aim_y(seconds) - exam.neck) <= exam.radius
	if shots == 1:
		first_missed = not hit
	if hit:
		wounds = wounds + 1 if seconds - last_hit <= exam.heal else 1
		last_hit = seconds
		severed = severed or wounds >= 2
	if shots == int(exam.count):
		var result: int = 0 if severed and first_missed else (1 if severed else 2)
		_finish(result)
	return hit


func _finish(result: int) -> void:
	var exam: Dictionary = book.exam
	page = exam.endings[result]
	stats.stones += exam.allowance + (exam.prize if result != 2 else 0.0)
	history.append(-1 - result)


## 恢复整局或拒绝整个坏档。未打完的三刃从考核开始处重试。
func restore(record: Variant) -> bool:
	if typeof(record) != TYPE_ARRAY or record.size() > LIMIT:
		return false
	var replay: QingmaoRun = QingmaoRun.new(book)
	for value: Variant in record:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value) or value != int(value):
			return false
		var move: int = int(value)
		if move < 0:
			if replay.page != book.exam.page or move < -3:
				return false
			replay.stats.low -= book.exam.cost * book.exam.count
			replay._finish(-1 - move)
		elif not replay.choose(move):
			return false
	_reset()
	page = replay.page
	stats = replay.stats
	history = replay.history
	return true


## 回到上一处决策。考核中撤回只重置这轮出手。
func back() -> void:
	var size: int = history.size() if shots > 0 and page == book.exam.page else maxi(0, history.size() - 1)
	restore(history.slice(0, size))

## 独立版本号。演武场以整轮为检查点，退出后从第一刃开始。
func snapshot() -> Dictionary:
	return {"save_version": 1, "history": history.duplicate()}


## 只接受已知版本。早期无版本记录使用相同的选择序列。
func migrate_save(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var version: Variant = data.get("save_version", 0)
	if typeof(version) not in [TYPE_INT, TYPE_FLOAT] or (version != 0 and version != 1):
		return false
	return restore(data.get("history"))
