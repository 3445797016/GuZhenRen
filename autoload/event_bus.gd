extends Node
## 全局事件总线：集中定义所有跨层信号，用于 core 状态变化与 UI 解耦。

# --- 时间与寿元 ---
signal day_advanced(day: int, month: int, year: int)
signal lifespan_changed(remaining_days: int)

# --- 角色属性与境界 ---
signal essence_changed(current: int, max_value: int)
signal hp_changed(current: int, max_value: int)
signal spirit_stones_changed(amount: int)
signal reputation_changed(value: int)
signal rank_up(new_rank: int, new_sub_stage: int)
signal cultivation_failed(reason: String)
signal dao_mark_changed(path_id: String, total: int)

# --- 蛊生命周期 ---
signal gu_acquired(gu_uid: String, gu_id: String)
signal gu_refined(gu_uid: String, gu_id: String)
signal gu_fed(gu_uid: String, new_satiety: int)
signal gu_starving(gu_uid: String, starve_days: int)
signal gu_starved(gu_uid: String, gu_id: String)

# --- 修正值与 Buff ---
signal buff_applied(target_id: String, buff_id: String)
signal buff_expired(target_id: String, buff_id: String)
signal stats_dirty(target_id: String)

# --- 战斗 ---
signal combat_started(enemy_id: String)
signal combat_log_added(entry: Dictionary)
signal combat_ended(victory: bool, enemy_id: String)

# --- 炼方与世界 ---
signal recipe_learned(recipe_id: String)
signal recipe_attempted(recipe_id: String, success: bool)
signal location_changed(location_id: String)
signal event_triggered(event_id: String)

# --- NPC 与关系 ---
signal npc_relation_changed(npc_id: String, affinity: int, trust: int, grudge: int)
signal npc_betrayed(npc_id: String, action_type: String)

# --- 情报与轮回 ---
signal intel_unlocked(intel_type: String, intel_id: String)
signal rebirth_triggered(cause: String, new_intel_count: int)
signal victory_reached(ending_id: String)

# --- 系统提示与校验 ---
signal log_message(text: String, level: String)
signal data_validation_failed(errors: Array[String])
