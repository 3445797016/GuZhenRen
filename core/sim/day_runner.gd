class_name DayRunner
extends RefCounted
## 固定顺序每日推进器：严格按 GDD 规定的 7 步顺序调用 tick_day(ctx)。


## 推进 1 天，返回当日关键摘要字典。
static func tick_day(master: GuMaster, ctx: SimContext) -> Dictionary:
	var summary: Dictionary = {
		"day": ctx.calendar.total_days,
		"starved_uids": [] as Array[String],
		"died": false,
		"death_cause": "",
	}
	if not master.alive:
		summary["died"] = true
		summary["death_cause"] = master.death_cause
		return summary

	# 1. 日历递增与寿元扣减
	ctx.calendar.tick_day(ctx)
	master.add_lifespan(-1, ctx)

	# 2. 状态与修正值到期
	master.tick_debuffs_day(ctx)
	if ctx.modifier_tick_hook.is_valid():
		ctx.modifier_tick_hook.call(ctx)

	# 3. 本元自然恢复
	var regen: int = master.get_daily_essence_regen(ctx.tables, ctx.is_cultivating_today)
	ctx.is_cultivating_today = false
	if regen > 0:
		master.set_essence(master.essence + regen, ctx)

	# 4. 蛊虫饥饿结算
	var starved: Array[String] = GuLifecycleService.tick_gu_hunger(master, ctx)
	summary["starved_uids"] = starved

	# 5. NPC 效用 AI 与屏幕外模拟（阶段 7 挂载）
	if ctx.ai_tick_hook.is_valid():
		ctx.ai_tick_hook.call(ctx)

	# 6. 世界与地点事件检查（阶段 7 挂载）
	if ctx.event_tick_hook.is_valid():
		ctx.event_tick_hook.call(ctx)

	# 7. 生死与终局检查
	if master.alive and master.lifespan_days <= 0:
		master.alive = false
		master.death_cause = "lifespan_exhausted"
	elif master.alive and master.hp <= 0:
		master.alive = false
		if master.death_cause.is_empty():
			master.death_cause = "hp_depleted"

	summary["day"] = ctx.calendar.total_days
	summary["died"] = not master.alive
	summary["death_cause"] = master.death_cause
	return summary


## 连续推进 N 天，遇到死亡或可选的饿死中断条件立即停止，返回实际推进天数。
static func advance_days(
	master: GuMaster,
	days: int,
	ctx: SimContext,
	stop_on_starved: bool = true
) -> int:
	var advanced: int = 0
	for _i: int in range(maxi(0, days)):
		if not master.alive:
			break
		var summary: Dictionary = tick_day(master, ctx)
		advanced += 1
		if bool(summary["died"]):
			break
		if stop_on_starved and not (summary["starved_uids"] as Array).is_empty():
			break
	return advanced
