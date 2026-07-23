class_name SettingsPanel
extends Control

## 可复用设置面板：管理音量、窗口模式并持久化到 user://settings.cfg。

signal closed

const SETTINGS_PATH := "user://settings.cfg"

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var screen_shake_check: CheckButton = %ScreenShakeCheck
@onready var tutorial_enabled_check: CheckButton = %TutorialEnabledCheck
@onready var reset_tutorial_button: Button = %ResetTutorialButton
@onready var back_button: Button = %BackButton
@onready var panel_card: PanelContainer = %PanelCard

var loading_settings := false
var panel_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_connect_controls()
	_load_settings()
	visible = false


func open_panel() -> void:
	visible = true
	panel_card.modulate.a = 0.0
	panel_card.scale = Vector2.ONE * 0.96
	panel_card.pivot_offset = panel_card.size * 0.5
	if panel_tween != null and panel_tween.is_valid():
		panel_tween.kill()
	panel_tween = create_tween().set_parallel(true)
	panel_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	panel_tween.tween_property(panel_card, "modulate:a", 1.0, 0.16)
	panel_tween.tween_property(panel_card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	back_button.grab_focus()


func close_panel() -> void:
	if not visible:
		return
	_save_settings()
	visible = false
	closed.emit()


func _connect_controls() -> void:
	master_slider.value_changed.connect(_on_volume_changed.bind("Master"))
	music_slider.value_changed.connect(_on_volume_changed.bind("Music"))
	sfx_slider.value_changed.connect(_on_volume_changed.bind("SFX"))
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	screen_shake_check.toggled.connect(_on_screen_shake_toggled)
	tutorial_enabled_check.toggled.connect(_on_tutorial_enabled_toggled)
	reset_tutorial_button.pressed.connect(_on_reset_tutorial_pressed)
	back_button.pressed.connect(close_panel)


func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func _load_settings() -> void:
	loading_settings = true
	var config := ConfigFile.new()
	var load_error := config.load(SETTINGS_PATH)
	master_slider.value = float(config.get_value("audio", "master", 80.0)) if load_error == OK else 80.0
	music_slider.value = float(config.get_value("audio", "music", 75.0)) if load_error == OK else 75.0
	sfx_slider.value = float(config.get_value("audio", "sfx", 85.0)) if load_error == OK else 85.0
	fullscreen_check.button_pressed = bool(config.get_value("display", "fullscreen", false)) if load_error == OK else false
	screen_shake_check.button_pressed = bool(config.get_value("feedback", "screen_shake", true)) if load_error == OK else true
	tutorial_enabled_check.button_pressed = bool(config.get_value("tutorial", "enabled", true)) if load_error == OK else true
	_apply_volume("Master", master_slider.value)
	_apply_volume("Music", music_slider.value)
	_apply_volume("SFX", sfx_slider.value)
	_apply_fullscreen(fullscreen_check.button_pressed)
	_apply_screen_shake(screen_shake_check.button_pressed)
	_apply_tutorial_enabled(tutorial_enabled_check.button_pressed)
	loading_settings = false


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_slider.value)
	config.set_value("audio", "music", music_slider.value)
	config.set_value("audio", "sfx", sfx_slider.value)
	config.set_value("display", "fullscreen", fullscreen_check.button_pressed)
	config.set_value("feedback", "screen_shake", screen_shake_check.button_pressed)
	config.set_value("tutorial", "enabled", tutorial_enabled_check.button_pressed)
	var save_error := config.save(SETTINGS_PATH)
	if save_error != OK:
		push_warning("设置保存失败，错误码：%s" % save_error)


func _on_volume_changed(value: float, bus_name: String) -> void:
	_apply_volume(bus_name, value)
	if not loading_settings:
		_save_settings()


func _apply_volume(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	var linear_value := maxf(value / 100.0, 0.0001)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(linear_value))
	AudioServer.set_bus_mute(bus_index, value <= 0.0)


func _on_fullscreen_toggled(enabled: bool) -> void:
	_apply_fullscreen(enabled)
	if not loading_settings:
		_save_settings()


func _apply_fullscreen(enabled: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)


func _on_screen_shake_toggled(enabled: bool) -> void:
	_apply_screen_shake(enabled)
	if not loading_settings:
		_save_settings()


func _apply_screen_shake(enabled: bool) -> void:
	var effect_manager := get_node_or_null("/root/EffectManager")
	if effect_manager != null and effect_manager.has_method("set_camera_shake_enabled"):
		effect_manager.call("set_camera_shake_enabled", enabled)


func _on_tutorial_enabled_toggled(enabled: bool) -> void:
	_apply_tutorial_enabled(enabled)
	if not loading_settings:
		_save_settings()


func _apply_tutorial_enabled(enabled: bool) -> void:
	var service := get_node_or_null("/root/TutorialService")
	if service != null and service.has_method("set_enabled"):
		service.call("set_enabled", enabled)


func _on_reset_tutorial_pressed() -> void:
	var service := get_node_or_null("/root/TutorialService")
	if service != null and service.has_method("reset_progress"):
		service.call("reset_progress")
	reset_tutorial_button.text = "教学记录已清除"
