class_name Modifier
extends RefCounted
## 通用属性修正值（纯逻辑，可序列化）。

const OP_FLAT: String = "flat"
const OP_PERCENT_ADD: String = "percent_add"
const OP_MULTIPLY: String = "multiply"
const OP_OVERRIDE: String = "override"

const DURATION_PERMANENT: String = "permanent"
const DURATION_TURNS: String = "turns"
const DURATION_DAYS: String = "days"

const STACK_STACK: String = "stack"
const STACK_HIGHEST: String = "highest"
const STACK_REFRESH: String = "refresh"

var id: String = ""
var stat: String = ""
var op: String = OP_FLAT
var value: float = 0.0
var source: String = ""
var duration_type: String = DURATION_PERMANENT
var remaining: int = 0
var stack_rule: String = STACK_STACK
var tags: Array[String] = []
var priority: int = 0


## 创建一条修正值记录。
static func create(
	p_stat: String,
	p_op: String,
	p_value: float,
	p_source: String = "",
	p_duration_type: String = DURATION_PERMANENT,
	p_remaining: int = 0,
	p_stack_rule: String = STACK_STACK,
	p_tags: Array[String] = [],
	p_id: String = "",
	p_priority: int = 0
) -> Modifier:
	var m: Modifier = Modifier.new()
	m.stat = p_stat
	m.op = p_op
	m.value = p_value
	m.source = p_source
	m.duration_type = p_duration_type
	m.remaining = maxi(0, p_remaining)
	m.stack_rule = p_stack_rule
	m.tags = p_tags.duplicate()
	m.id = p_id
	m.priority = p_priority
	return m


## 返回修正值深拷贝。
func clone() -> Modifier:
	return Modifier.create(stat, op, value, source, duration_type, remaining, stack_rule, tags, id, priority)


## 返回判断是否已过期（永久修正值永不过期）。
func is_expired() -> bool:
	return duration_type != DURATION_PERMANENT and remaining <= 0


## 推进指定类型的持续时间（turns 或 days），返回本次是否恰好到期。
func tick_duration(kind: String) -> bool:
	if duration_type != kind:
		return false
	if remaining > 0:
		remaining -= 1
	return remaining <= 0


## 判断是否包含指定标签。
func has_tag(tag: String) -> bool:
	return tags.has(tag)


## 序列化修正值为 Dictionary。
func to_dict() -> Dictionary:
	return {
		"id": id,
		"stat": stat,
		"op": op,
		"value": value,
		"source": source,
		"duration_type": duration_type,
		"remaining": remaining,
		"stack_rule": stack_rule,
		"tags": tags.duplicate(),
		"priority": priority,
	}


## 从 Dictionary 反序列化恢复修正值。
static func from_dict(data: Dictionary) -> Modifier:
	var parsed_tags: Array[String] = []
	var raw_tags: Variant = data.get("tags", [])
	if raw_tags is Array:
		for item: Variant in (raw_tags as Array):
			parsed_tags.append(str(item))
	return Modifier.create(
		str(data.get("stat", "")),
		str(data.get("op", OP_FLAT)),
		float(data.get("value", 0.0)),
		str(data.get("source", "")),
		str(data.get("duration_type", DURATION_PERMANENT)),
		int(data.get("remaining", 0)),
		str(data.get("stack_rule", STACK_STACK)),
		parsed_tags,
		str(data.get("id", "")),
		int(data.get("priority", 0))
	)
