class_name TutorialServiceManager
extends Node

## 教学持久化与输入设备提示。只保存匿名教学完成ID。

signal enabled_changed(enabled: bool)
signal progress_reset
signal input_family_changed(player_index: int, family: StringName)

const PROGRESS_PATH := "user://tutorial_progress.cfg"
const HORSE_ACTIONS: Array[StringName] = [&"horse_left", &"horse_right", &"horse_jump", &"horse_kick", &"rope_interact"]
const COW_ACTIONS: Array[StringName] = [&"cow_left", &"cow_right", &"cow_jump", &"cow_horn", &"cow_charge", &"cow_climb"]

var tutorials_enabled := true
var completed: Dictionary = {}
var input_family := {1: &"keyboard", 2: &"keyboard"}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_progress()
	_ensure_gamepad_bindings()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		var player_index := 1 if event.device <= 0 else 2
		_set_input_family(player_index, &"gamepad")
		return
	if not event is InputEventKey:
		return
	for action: StringName in HORSE_ACTIONS:
		if event.is_action(action):
			_set_input_family(1, &"keyboard")
			return
	for action: StringName in COW_ACTIONS:
		if event.is_action(action):
			_set_input_family(2, &"keyboard")
			return


func set_enabled(enabled: bool) -> void:
	if tutorials_enabled == enabled:
		return
	tutorials_enabled = enabled
	enabled_changed.emit(enabled)


func is_enabled() -> bool:
	return tutorials_enabled


func is_completed(tutorial_id: StringName) -> bool:
	return bool(completed.get(tutorial_id, false))


func mark_completed(tutorial_id: StringName) -> void:
	if tutorial_id.is_empty() or is_completed(tutorial_id):
		return
	completed[tutorial_id] = true
	_save_progress()


func reset_progress() -> void:
	completed.clear()
	_save_progress()
	progress_reset.emit()


func get_action_label(action: StringName, player_index: int) -> String:
	var family := input_family.get(player_index, &"keyboard") as StringName
	var events := InputMap.action_get_events(action)
	if family == &"gamepad":
		for event: InputEvent in events:
			if event is InputEventJoypadButton:
				return _joy_button_label((event as InputEventJoypadButton).button_index)
			if event is InputEventJoypadMotion:
				return "左摇杆"
	for event: InputEvent in events:
		if event is InputEventKey:
			return _key_label(event as InputEventKey)
	return String(action)


func get_player_family(player_index: int) -> StringName:
	return input_family.get(player_index, &"keyboard") as StringName


func _set_input_family(player_index: int, family: StringName) -> void:
	if input_family.get(player_index, &"keyboard") == family:
		return
	input_family[player_index] = family
	input_family_changed.emit(player_index, family)


func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(PROGRESS_PATH) != OK:
		return
	var stored: Variant = config.get_value("progress", "completed", [])
	if stored is Array:
		for id_value: Variant in stored:
			completed[StringName(String(id_value))] = true


func _save_progress() -> void:
	var config := ConfigFile.new()
	var ids: Array[String] = []
	for tutorial_id: Variant in completed.keys():
		ids.append(String(tutorial_id))
	config.set_value("progress", "completed", ids)
	var error := config.save(PROGRESS_PATH)
	if error != OK:
		push_warning("教学进度保存失败，错误码：%s" % error)


func _ensure_gamepad_bindings() -> void:
	# 玩家1使用0号手柄，玩家2使用1号手柄；键盘原有映射保持不变。
	_add_axis_binding(&"horse_left", 0, JOY_AXIS_LEFT_X, -1.0)
	_add_axis_binding(&"horse_right", 0, JOY_AXIS_LEFT_X, 1.0)
	_add_button_binding(&"horse_jump", 0, JOY_BUTTON_A)
	_add_button_binding(&"horse_kick", 0, JOY_BUTTON_X)
	_add_button_binding(&"rope_interact", 0, JOY_BUTTON_Y)
	_add_axis_binding(&"cow_left", 1, JOY_AXIS_LEFT_X, -1.0)
	_add_axis_binding(&"cow_right", 1, JOY_AXIS_LEFT_X, 1.0)
	_add_button_binding(&"cow_jump", 1, JOY_BUTTON_A)
	_add_button_binding(&"cow_horn", 1, JOY_BUTTON_X)
	_add_button_binding(&"cow_charge", 1, JOY_BUTTON_B)
	_add_button_binding(&"cow_climb", 1, JOY_BUTTON_Y)
	_add_button_binding(&"pause_game", -1, JOY_BUTTON_START)
	_ensure_retry_action()


func _ensure_retry_action() -> void:
	if not InputMap.has_action(&"retry_checkpoint"):
		InputMap.add_action(&"retry_checkpoint")
	var has_key := false
	for existing: InputEvent in InputMap.action_get_events(&"retry_checkpoint"):
		if existing is InputEventKey and (existing as InputEventKey).physical_keycode == KEY_T:
			has_key = true
	if not has_key:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEY_T
		InputMap.action_add_event(&"retry_checkpoint", key_event)
	_add_button_binding(&"retry_checkpoint", -1, JOY_BUTTON_BACK)


func _add_button_binding(action: StringName, device: int, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing is InputEventJoypadButton and existing.device == device and (existing as InputEventJoypadButton).button_index == button:
			return
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	InputMap.action_add_event(action, event)


func _add_axis_binding(action: StringName, device: int, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action):
		return
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing is InputEventJoypadMotion and existing.device == device and (existing as InputEventJoypadMotion).axis == axis and is_equal_approx((existing as InputEventJoypadMotion).axis_value, axis_value):
			return
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = axis_value
	InputMap.action_add_event(action, event)


func _key_label(event: InputEventKey) -> String:
	match event.physical_keycode:
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
		KEY_SPACE:
			return "Space"
	return OS.get_keycode_string(event.physical_keycode)


func _joy_button_label(button: JoyButton) -> String:
	match button:
		JOY_BUTTON_A:
			return "手柄 A"
		JOY_BUTTON_B:
			return "手柄 B"
		JOY_BUTTON_X:
			return "手柄 X"
		JOY_BUTTON_Y:
			return "手柄 Y"
		JOY_BUTTON_START:
			return "手柄 Menu"
	return "手柄键 %d" % button
