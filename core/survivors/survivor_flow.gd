class_name SurvivorFlow
extends RefCounted
## 俯视角割草模式的场景流转状态机（纯逻辑，供 Phase 2/3/4 场景控制器接入）。

enum Screen {
	TITLE,
	LOBBY,
	MODE_SELECT,
	CODEX,
	BATTLE_NORMAL,
	BATTLE_ELITE,
	BATTLE_ENDLESS,
	RANGE,
	PAUSE,
	RESULT,
}

signal screen_changed(old_screen: int, new_screen: int, payload: Dictionary)

var current_screen: int = Screen.TITLE
var previous_screen: int = Screen.TITLE
var active_chapter_id: String = "ch_qingmao"
var selected_main_gu_id: String = "lunar_blade_gu"
var active_mode: String = "normal" # normal | elite | endless | range
var last_payload: Dictionary = {}
var return_scene_path: String = ""


## 切换到指定页面/模式；返回是否发生切换。
func transition_to(next_screen: int, payload: Dictionary = {}) -> bool:
	if next_screen == current_screen and payload.is_empty():
		return false
	var old: int = current_screen
	previous_screen = old
	current_screen = next_screen
	last_payload = payload.duplicate(true)
	if payload.has("chapter_id"):
		active_chapter_id = str(payload["chapter_id"])
	if payload.has("main_gu_id"):
		selected_main_gu_id = str(payload["main_gu_id"])
	if payload.has("mode"):
		active_mode = str(payload["mode"])
	if payload.has("return_scene_path"):
		return_scene_path = str(payload["return_scene_path"])
	screen_changed.emit(old, next_screen, last_payload)
	return true


## 快捷进入营地大厅（古月山寨石砖庭院）。
func enter_lobby() -> bool:
	return transition_to(Screen.LOBBY)


## 打开玩法选择面板（试炼之门）。
func open_mode_select(chapter_id: String = "") -> bool:
	var p: Dictionary = {}
	if not chapter_id.is_empty():
		p["chapter_id"] = chapter_id
	return transition_to(Screen.MODE_SELECT, p)


## 打开蛊虫图鉴面板（图鉴石碑）。
func open_codex() -> bool:
	return transition_to(Screen.CODEX)


## 开始指定章节与模式的战斗（或试蛊靶场）。
func start_run(mode: String, chapter_id: String = "ch_qingmao", main_gu_id: String = "", return_path: String = "") -> bool:
	var target: int = Screen.BATTLE_NORMAL
	match mode:
		"elite":
			target = Screen.BATTLE_ELITE
		"endless":
			target = Screen.BATTLE_ENDLESS
		"range":
			target = Screen.RANGE
		_:
			mode = "normal"
			target = Screen.BATTLE_NORMAL
	var p: Dictionary = {"mode": mode, "chapter_id": chapter_id}
	if not main_gu_id.is_empty():
		p["main_gu_id"] = main_gu_id
	if not return_path.is_empty():
		p["return_scene_path"] = return_path
	return transition_to(target, p)


## 暂停当前战斗。
func pause_battle() -> bool:
	if not is_in_battle():
		return false
	return transition_to(Screen.PAUSE)


## 从暂停恢复战斗。
func resume_battle() -> bool:
	if current_screen != Screen.PAUSE:
		return false
	return transition_to(previous_screen)


## 结束本局进入结算界面。
func finish_battle(summary: Dictionary = {}) -> bool:
	return transition_to(Screen.RESULT, summary)


func is_in_battle() -> bool:
	return current_screen in [Screen.BATTLE_NORMAL, Screen.BATTLE_ELITE, Screen.BATTLE_ENDLESS, Screen.RANGE]
