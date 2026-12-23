class_name GameCalendar
extends RefCounted
## 游戏日历（纯逻辑）：以「天」为最小单位换算年/月/日。

var total_days: int = 1
var days_per_month: int = 30
var months_per_year: int = 12


func _init(p_days_per_month: int = 30, p_months_per_year: int = 12, p_total_days: int = 1) -> void:
	days_per_month = maxi(1, p_days_per_month)
	months_per_year = maxi(1, p_months_per_year)
	total_days = maxi(1, p_total_days)


## 返回当前是本月第几天（1..days_per_month）。
func get_day_of_month() -> int:
	return ((total_days - 1) % days_per_month) + 1


## 返回当前是本年第几个月（1..months_per_year）。
func get_month() -> int:
	return (((total_days - 1) / days_per_month) % months_per_year) + 1


## 返回当前年份（从 1 开始）。
func get_year() -> int:
	return ((total_days - 1) / (days_per_month * months_per_year)) + 1


## 推进一天（tick_day 第 1 步）并通过 ctx 发出日历变化信号。
func tick_day(ctx: SimContext) -> void:
	total_days += 1
	if ctx != null:
		ctx.day_advanced.emit(get_day_of_month(), get_month(), get_year())


## 返回中文格式化日期字符串（供日志/调试使用）。
func format_date() -> String:
	return "第%d年%d月%d日" % [get_year(), get_month(), get_day_of_month()]


## 序列化日历状态。
func to_dict() -> Dictionary:
	return {
		"total_days": total_days,
		"days_per_month": days_per_month,
		"months_per_year": months_per_year,
	}


## 从 Dictionary 恢复日历状态。
func from_dict(data: Dictionary) -> void:
	days_per_month = maxi(1, int(data.get("days_per_month", 30)))
	months_per_year = maxi(1, int(data.get("months_per_year", 12)))
	total_days = maxi(1, int(data.get("total_days", 1)))
