class_name PauseMenu
extends Control

signal resume_requested
signal checkpoint_retry_requested
signal restart_requested
signal settings_requested
signal main_menu_requested

@onready var panel_card: PanelContainer = %PanelCard
@onready var resume_button: Button = %ResumeButton
@onready var checkpoint_button: Button = %CheckpointButton
@onready var restart_button: Button = %RestartButton
@onready var settings_button: Button = %SettingsButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	resume_button.pressed.connect(resume_requested.emit)
	checkpoint_button.pressed.connect(checkpoint_retry_requested.emit)
	restart_button.pressed.connect(restart_requested.emit)
	settings_button.pressed.connect(settings_requested.emit)
	main_menu_button.pressed.connect(main_menu_requested.emit)
	visible = false


func open_menu() -> void:
	visible = true
	panel_card.modulate.a = 0.0
	panel_card.scale = Vector2.ONE * 0.96
	panel_card.pivot_offset = panel_card.size * 0.5
	var tween := create_tween().set_parallel(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(panel_card, "modulate:a", 1.0, 0.14)
	tween.tween_property(panel_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	resume_button.grab_focus()


func close_menu() -> void:
	visible = false
