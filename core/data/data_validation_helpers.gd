class_name DataValidationHelpers
extends RefCounted
## 配置校验通用工具：类型检查、JSON 整数转换、范围校验与统一错误格式。

const VALID_EFFECT_TYPES: Array[String] = [
	"damage",
	"heal",
	"shield",
	"apply_buff",
	"drain_essence",
	"restore_essence",
	"dispel",
	"life_steal",
]
const VALID_EFFECT_TARGETS: Array[String] = ["enemy", "self"]

var errors: Array[String] = []
var _seen_ids: Dictionary = {}
var _snake_regex: RegEx = RegEx.new()
var _color_regex: RegEx = RegEx.new()


func _init() -> void:
	_snake_regex.compile("^[a-z][a-z0-9_]*$")
	_color_regex.compile("^#[0-9A-Fa-f]{6}$")


## 追加一条标准格式的配置错误：[文件名] 条目id.字段路径: 问题描述。
func add_error(file_name: String, entry_id: String, field_path: String, message: String) -> void:
	var id_part: String = entry_id if not entry_id.is_empty() else "<root>"
	if field_path.is_empty():
		errors.append("[%s] %s: %s" % [file_name, id_part, message])
	else:
		errors.append("[%s] %s.%s: %s" % [file_name, id_part, field_path, message])


## 判断字符串是否为小写 snake_case。
func is_snake_case(value: String) -> bool:
	return not value.is_empty() and _snake_regex.search(value) != null


## 判断字符串是否为 #RRGGBB 格式颜色码。
func is_hex_color(value: String) -> bool:
	return _color_regex.search(value) != null


## 校验并登记条目的全局唯一 id；若无效或重复则记录错误并仍尽量返回字符串。
func validate_entry_id(file_name: String, index: int, entry: Dictionary) -> String:
	var fallback_id: String = "[%d]" % index
	if not entry.has("id"):
		add_error(file_name, fallback_id, "id", "缺少必填字段")
		return fallback_id
	var raw_id: Variant = entry["id"]
	if not (raw_id is String):
		add_error(file_name, fallback_id, "id", "类型错误，期望 String")
		return fallback_id
	var entry_id: String = raw_id as String
	if not is_snake_case(entry_id):
		add_error(file_name, entry_id, "id", "id \"%s\" 必须是小写 snake_case" % entry_id)
		return entry_id
	if _seen_ids.has(entry_id):
		var prev_file: String = str(_seen_ids[entry_id])
		add_error(file_name, entry_id, "id", "id \"%s\" 重复（已存在于 %s）" % [entry_id, prev_file])
		return ""
	_seen_ids[entry_id] = file_name
	return entry_id


## 校验必填非空或可空字符串字段。
func require_string(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	allow_empty: bool = false,
	prefix: String = ""
) -> String:
	var path: String = _join_path(prefix, key)
	if not dict.has(key):
		add_error(file_name, entry_id, path, "缺少必填字段")
		return ""
	var val: Variant = dict[key]
	if not (val is String):
		add_error(file_name, entry_id, path, "类型错误，期望 String")
		return ""
	var text: String = val as String
	if not allow_empty and text.strip_edges().is_empty():
		add_error(file_name, entry_id, path, "字符串不能为空")
	return text


## 读取可选字符串字段。
func optional_string(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	default_val: String = "",
	prefix: String = ""
) -> String:
	if not dict.has(key):
		return default_val
	var val: Variant = dict[key]
	if not (val is String):
		add_error(file_name, entry_id, _join_path(prefix, key), "类型错误，期望 String")
		return default_val
	return val as String


## 校验必填整数字段（JSON 中的整值 float 会自动转换为 int，带小数则报错）。
func require_int(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	min_val: int,
	max_val: int,
	prefix: String = ""
) -> int:
	var path: String = _join_path(prefix, key)
	if not dict.has(key):
		add_error(file_name, entry_id, path, "缺少必填字段")
		return min_val
	return _convert_int(file_name, entry_id, path, dict[key], min_val, max_val)


## 读取可选整数字段。
func optional_int(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	default_val: int,
	min_val: int,
	max_val: int,
	prefix: String = ""
) -> int:
	if not dict.has(key):
		return default_val
	return _convert_int(file_name, entry_id, _join_path(prefix, key), dict[key], min_val, max_val)


## 校验必填浮点字段。
func require_float(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	min_val: float,
	max_val: float,
	exclusive_min: bool = false,
	prefix: String = ""
) -> float:
	var path: String = _join_path(prefix, key)
	if not dict.has(key):
		add_error(file_name, entry_id, path, "缺少必填字段")
		return min_val
	return _convert_float(file_name, entry_id, path, dict[key], min_val, max_val, exclusive_min)


## 读取可选浮点字段。
func optional_float(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	default_val: float,
	min_val: float,
	max_val: float,
	exclusive_min: bool = false,
	prefix: String = ""
) -> float:
	if not dict.has(key):
		return default_val
	return _convert_float(file_name, entry_id, _join_path(prefix, key), dict[key], min_val, max_val, exclusive_min)


## 校验必填布尔字段。
func require_bool(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	prefix: String = ""
) -> bool:
	var path: String = _join_path(prefix, key)
	if not dict.has(key):
		add_error(file_name, entry_id, path, "缺少必填字段")
		return false
	var val: Variant = dict[key]
	if not (val is bool):
		add_error(file_name, entry_id, path, "类型错误，期望 bool")
		return false
	return val as bool


## 读取可选布尔字段。
func optional_bool(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	default_val: bool = false,
	prefix: String = ""
) -> bool:
	if not dict.has(key):
		return default_val
	var val: Variant = dict[key]
	if not (val is bool):
		add_error(file_name, entry_id, _join_path(prefix, key), "类型错误，期望 bool")
		return default_val
	return val as bool


## 校验必填数组字段。
func require_array(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	min_size: int = 0,
	prefix: String = ""
) -> Array:
	var path: String = _join_path(prefix, key)
	if not dict.has(key):
		add_error(file_name, entry_id, path, "缺少必填字段")
		return []
	var val: Variant = dict[key]
	if not (val is Array):
		add_error(file_name, entry_id, path, "类型错误，期望 Array")
		return []
	var arr: Array = val as Array
	if arr.size() < min_size:
		add_error(file_name, entry_id, path, "数组长度不能小于 %d" % min_size)
	return arr


## 读取可选数组字段。
func optional_array(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	prefix: String = ""
) -> Array:
	if not dict.has(key):
		return []
	var val: Variant = dict[key]
	if not (val is Array):
		add_error(file_name, entry_id, _join_path(prefix, key), "类型错误，期望 Array")
		return []
	return val as Array


## 校验必填字典字段。
func require_dict(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	prefix: String = ""
) -> Dictionary:
	var path: String = _join_path(prefix, key)
	if not dict.has(key):
		add_error(file_name, entry_id, path, "缺少必填字段")
		return {}
	var val: Variant = dict[key]
	if not (val is Dictionary):
		add_error(file_name, entry_id, path, "类型错误，期望 Object/Dictionary")
		return {}
	return val as Dictionary


## 读取可选字典字段。
func optional_dict(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	prefix: String = ""
) -> Dictionary:
	if not dict.has(key):
		return {}
	var val: Variant = dict[key]
	if not (val is Dictionary):
		add_error(file_name, entry_id, _join_path(prefix, key), "类型错误，期望 Object/Dictionary")
		return {}
	return val as Dictionary


## 将字符串数组校验并提取为 Array[String]。
func parse_string_array(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	required: bool,
	min_size: int = 0,
	prefix: String = ""
) -> Array[String]:
	var raw: Array = require_array(file_name, entry_id, dict, key, min_size, prefix) if required else optional_array(file_name, entry_id, dict, key, prefix)
	var out: Array[String] = []
	var base_path: String = _join_path(prefix, key)
	for i: int in range(raw.size()):
		if not (raw[i] is String):
			add_error(file_name, entry_id, "%s[%d]" % [base_path, i], "类型错误，期望 String")
			continue
		var s: String = raw[i] as String
		if s.strip_edges().is_empty():
			add_error(file_name, entry_id, "%s[%d]" % [base_path, i], "字符串不能为空")
			continue
		out.append(s)
	return out


## 校验并将整数组提取为 Array[int]。
func parse_int_array(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	expected_len: int,
	min_val: int,
	max_val: int,
	prefix: String = ""
) -> Array[int]:
	var raw: Array = require_array(file_name, entry_id, dict, key, 0, prefix)
	var path: String = _join_path(prefix, key)
	if expected_len > 0 and raw.size() != expected_len:
		add_error(file_name, entry_id, path, "数组长度必须为 %d，实际为 %d" % [expected_len, raw.size()])
	var out: Array[int] = []
	for i: int in range(raw.size()):
		out.append(_convert_int(file_name, entry_id, "%s[%d]" % [path, i], raw[i], min_val, max_val))
	return out


## 校验并将浮点数组提取为 Array[float]。
func parse_float_array(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String,
	expected_len: int,
	min_val: float,
	max_val: float,
	exclusive_min: bool = false,
	prefix: String = ""
) -> Array[float]:
	var raw: Array = require_array(file_name, entry_id, dict, key, 0, prefix)
	var path: String = _join_path(prefix, key)
	if expected_len > 0 and raw.size() != expected_len:
		add_error(file_name, entry_id, path, "数组长度必须为 %d，实际为 %d" % [expected_len, raw.size()])
	var out: Array[float] = []
	for i: int in range(raw.size()):
		out.append(_convert_float(file_name, entry_id, "%s[%d]" % [path, i], raw[i], min_val, max_val, exclusive_min))
	return out


## 校验并解析战斗效果数组（供 gu.json 与 combos.json 复用）。
func parse_effect_list(
	file_name: String,
	entry_id: String,
	dict: Dictionary,
	key: String
) -> Array[EffectDef]:
	var raw: Array = require_array(file_name, entry_id, dict, key, 1)
	var out: Array[EffectDef] = []
	for i: int in range(raw.size()):
		var ep: String = "%s[%d]" % [key, i]
		if not (raw[i] is Dictionary):
			add_error(file_name, entry_id, ep, "类型错误，期望 Object")
			continue
		var ed: Dictionary = raw[i] as Dictionary
		var eff: EffectDef = EffectDef.new()
		eff.type = require_string(file_name, entry_id, ed, "type", false, ep)
		if not eff.type.is_empty() and not VALID_EFFECT_TYPES.has(eff.type):
			add_error(file_name, entry_id, _join_path(ep, "type"), "未知效果类型 \"%s\"" % eff.type)
		eff.power = require_float(file_name, entry_id, ed, "power", 0.0, 99999.0, false, ep)
		eff.target = optional_string(file_name, entry_id, ed, "target", "", ep)
		if not eff.target.is_empty() and not VALID_EFFECT_TARGETS.has(eff.target):
			add_error(file_name, entry_id, _join_path(ep, "target"), "目标必须是 enemy 或 self")
		eff.path = optional_string(file_name, entry_id, ed, "path", "", ep)
		eff.buff_id = optional_string(file_name, entry_id, ed, "buff_id", "", ep)
		if eff.type == "apply_buff" and not is_snake_case(eff.buff_id):
			add_error(file_name, entry_id, _join_path(ep, "buff_id"), "apply_buff 必须提供合法的 snake_case buff_id")
		eff.stacks = optional_int(file_name, entry_id, ed, "stacks", 1, 1, 99, ep)
		eff.duration = optional_int(file_name, entry_id, ed, "duration", 0, 0, 99, ep)
		eff.params = optional_dict(file_name, entry_id, ed, "params", ep)
		out.append(eff)
	return out


func _convert_int(
	file_name: String,
	entry_id: String,
	path: String,
	val: Variant,
	min_val: int,
	max_val: int
) -> int:
	var result: int = min_val
	if val is int:
		result = val as int
	elif val is float:
		var f: float = val as float
		if is_nan(f) or is_inf(f) or f != floor(f):
			add_error(file_name, entry_id, path, "期望整数，实际为小数 %s" % str(f))
			return min_val
		result = int(f)
	else:
		add_error(file_name, entry_id, path, "类型错误，期望 int")
		return min_val
	if result < min_val or result > max_val:
		add_error(file_name, entry_id, path, "取值 %d 超出范围 [%d, %d]" % [result, min_val, max_val])
	return result


func _convert_float(
	file_name: String,
	entry_id: String,
	path: String,
	val: Variant,
	min_val: float,
	max_val: float,
	exclusive_min: bool
) -> float:
	var result: float = min_val
	if val is float:
		result = val as float
	elif val is int:
		result = float(val as int)
	else:
		add_error(file_name, entry_id, path, "类型错误，期望 float")
		return min_val
	if is_nan(result) or is_inf(result):
		add_error(file_name, entry_id, path, "数值无效（NaN/Inf）")
		return min_val
	var below_min: bool = (result <= min_val) if exclusive_min else (result < min_val)
	if below_min or result > max_val:
		var lb: String = "(" if exclusive_min else "["
		add_error(file_name, entry_id, path, "取值 %s 超出范围 %s%s, %s]" % [str(result), lb, str(min_val), str(max_val)])
	return result


func _join_path(prefix: String, key: String) -> String:
	if prefix.is_empty():
		return key
	return "%s.%s" % [prefix, key]
