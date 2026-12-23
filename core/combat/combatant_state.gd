class_name CombatantState
extends RefCounted
## 战斗参战单位包装状态（护盾、防御姿态与单场饱食度损耗追踪）。

var master: GuMaster = null
var shield: int = 0
var shield_turns: int = 0
var is_defending: bool = false
var non_lethal: bool = false
var gu_satiety_spent: Dictionary = {}


func _init(p_master: GuMaster) -> void:
	master = p_master


## 叠加护盾并刷新持续回合数（永久或 >0 回合）。
func apply_shield(amount: int, duration_turns: int) -> void:
	if amount <= 0:
		return
	shield += amount
	shield_turns = maxi(shield_turns, maxi(1, duration_turns))


## 清除全部护盾，返回被清除的护盾量。
func clear_shield() -> int:
	var old: int = shield
	shield = 0
	shield_turns = 0
	return old


## 回合开始时推进护盾持续时间，到期清空。
func tick_shield_turn() -> bool:
	if shield <= 0:
		return false
	if shield_turns > 0:
		shield_turns -= 1
	if shield_turns <= 0:
		shield = 0
		return true
	return false


## 吸收伤害（护盾先于生命扣除），非致死切磋最低截为 1 HP，返回 {shield_absorbed, hp_lost}。
func absorb_damage(damage: int, ctx: SimContext) -> Dictionary:
	var incoming: int = maxi(0, damage)
	var absorbed: int = mini(shield, incoming)
	shield -= absorbed
	if shield == 0:
		shield_turns = 0
	var hp_lost: int = incoming - absorbed
	if hp_lost > 0:
		var target_hp: int = master.hp - hp_lost
		if non_lethal and target_hp < 1:
			hp_lost = maxi(0, master.hp - 1)
			target_hp = 1
		master.set_hp(target_hp, ctx, "combat_defeat")
	return {"shield_absorbed": absorbed, "hp_lost": hp_lost}


## 扣除参与催动蛊的轻微战斗饱食度（受单场上限约束）。
func consume_combat_satiety(gu_uids: Array[String], tables: DataTables) -> void:
	var b: BalanceDef = tables.get_balance()
	if b.combat_satiety_cost <= 0 or b.combat_satiety_cap_per_battle <= 0:
		return
	for uid: String in gu_uids:
		var inst: GuInstance = master.get_gu_by_uid(uid)
		if inst == null or not inst.alive:
			continue
		var spent: int = int(gu_satiety_spent.get(uid, 0))
		if spent >= b.combat_satiety_cap_per_battle:
			continue
		var delta: int = mini(b.combat_satiety_cost, b.combat_satiety_cap_per_battle - spent)
		inst.satiety = maxi(0, inst.satiety - delta)
		gu_satiety_spent[uid] = spent + delta
