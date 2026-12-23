class_name BuffInstance
extends RefCounted
## Buff / Debuff 运行时实例（纯逻辑，关联若干 Modifier）。

var id: String = ""
var source: String = ""
var tags: Array[String] = []
var duration_type: String = Modifier.DURATION_TURNS
var remaining: int = 1
var stacks: int = 1
var max_stacks: int = 0
var stack_rule: String = Modifier.STACK_REFRESH
var power_per_turn: float = 0.0
var params: Dictionary = {}
var modifiers: Array[Modifier] = []


## 创建一条 Buff 实例。
static func create(
	p_id: String,
	p_duration_type: String,
	p_remaining: int,
	p_tags: Array[String] = [],
	p_stack_rule: String = Modifier.STACK_REFRESH,
	p_stacks: int = 1,
	p_max_stacks: int = 0,
	p_power_per_turn: float = 0.0,
	p_modifiers: Array[Modifier] = [],
	p_params: Dictionary = {},
	p_source: String = ""
) -> BuffInstance:
	var b: BuffInstance = BuffInstance.new()
	b.id = p_id
	b.duration_type = p_duration_type
	b.remaining = maxi(0, p_remaining)
	b.tags = p_tags.duplicate()
	b.stack_rule = p_stack_rule
	b.stacks = maxi(1, p_stacks)
	b.max_stacks = maxi(0, p_max_stacks)
	b.power_per_turn = p_power_per_turn
	b.params = p_params.duplicate(true)
	b.source = p_source
	for m: Modifier in p_modifiers:
		b.modifiers.append(m.clone())
	return b


## 返回深拷贝。
func clone() -> BuffInstance:
	return BuffInstance.create(
		id,
		duration_type,
		remaining,
		tags,
		stack_rule,
		stacks,
		max_stacks,
		power_per_turn,
		modifiers,
		params,
		source
	)


## 判断是否包含指定标签。
func has_tag(tag: String) -> bool:
	return tags.has(tag)


## 判断是否已过期。
func is_expired() -> bool:
	return duration_type != Modifier.DURATION_PERMANENT and remaining <= 0


## 序列化 BuffInstance。
func to_dict() -> Dictionary:
	var mod_dicts: Array[Dictionary] = []
	for m: Modifier in modifiers:
		mod_dicts.append(m.to_dict())
	return {
		"id": id,
		"source": source,
		"tags": tags.duplicate(),
		"duration_type": duration_type,
		"remaining": remaining,
		"stacks": stacks,
		"max_stacks": max_stacks,
		"stack_rule": stack_rule,
		"power_per_turn": power_per_turn,
		"params": params.duplicate(true),
		"modifiers": mod_dicts,
	}


## 从 Dictionary 恢复 BuffInstance。
static func from_dict(data: Dictionary) -> BuffInstance:
	var parsed_tags: Array[String] = []
	var raw_tags: Variant = data.get("tags", [])
	if raw_tags is Array:
		for t: Variant in (raw_tags as Array):
			parsed_tags.append(str(t))
	var parsed_mods: Array[Modifier] = []
	var raw_mods: Variant = data.get("modifiers", [])
	if raw_mods is Array:
		for entry: Variant in (raw_mods as Array):
			if entry is Dictionary:
				parsed_mods.append(Modifier.from_dict(entry as Dictionary))
	return BuffInstance.create(
		str(data.get("id", "")),
		str(data.get("duration_type", Modifier.DURATION_TURNS)),
		int(data.get("remaining", 0)),
		parsed_tags,
		str(data.get("stack_rule", Modifier.STACK_REFRESH)),
		int(data.get("stacks", 1)),
		int(data.get("max_stacks", 0)),
		float(data.get("power_per_turn", 0.0)),
		parsed_mods,
		data.get("params", {}) as Dictionary if data.get("params", {}) is Dictionary else {},
		str(data.get("source", ""))
	)
