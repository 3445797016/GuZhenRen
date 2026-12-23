extends Control
## 空主界面占位脚本（阶段 2 增加配置校验错误展示，阶段 9 接入完整 UI）。

@onready var _error_label: Label = $ErrorPanel/ErrorLabel
@onready var _error_panel: Control = $ErrorPanel


func _ready() -> void:
	EventBus.data_validation_failed.connect(_on_data_validation_failed)
	if not DataDB.is_loaded() and not DataDB.get_last_errors().is_empty():
		_show_errors(DataDB.get_last_errors())
	else:
		_error_panel.visible = false


func _on_data_validation_failed(errors: Array[String]) -> void:
	_show_errors(errors)


func _show_errors(errors: Array[String]) -> void:
	_error_panel.visible = true
	_error_label.text = "\n".join(errors)
