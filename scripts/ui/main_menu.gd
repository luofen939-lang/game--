class_name MainMenu
extends Control

const GAME_SCENE := "res://scenes/Main.tscn"

@onready var menu_content: Control = %MenuContent
@onready var start_button: Button = %StartButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var settings_panel: SettingsPanel = %SettingsPanel


func _ready() -> void:
	get_tree().paused = false
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null:
		audio_manager.call("stop_level_audio")
		audio_manager.call("request_music", &"main_menu")
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(settings_panel.open_panel)
	quit_button.pressed.connect(_on_quit_pressed)
	_play_intro()
	start_button.grab_focus()


func _on_start_pressed() -> void:
	if not ResourceLoader.exists(GAME_SCENE):
		push_error("第一关入口场景不存在：%s" % GAME_SCENE)
		return
	start_button.disabled = true
	var transition := get_node_or_null("/root/SceneTransition")
	if transition != null and transition.has_method("change_scene"):
		transition.call("change_scene", GAME_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _play_intro() -> void:
	menu_content.modulate.a = 0.0
	menu_content.position.y += 18.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(menu_content, "modulate:a", 1.0, 0.32)
	tween.tween_property(menu_content, "position:y", menu_content.position.y - 18.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
