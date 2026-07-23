class_name GameHUD
extends CanvasLayer

const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

@onready var timer_display: TimerDisplay = %TimerDisplay
@onready var horse_state_label: Label = %HorseState
@onready var cow_state_label: Label = %CowState
@onready var objective_text: Label = %ObjectiveText
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var result_overlay: ResultOverlay = %ResultOverlay
@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var tutorial_overlay: TutorialOverlay = %TutorialOverlay
@onready var checkpoint_toast: PanelContainer = %CheckpointToast
@onready var checkpoint_label: Label = %CheckpointLabel

var manager: GameManager
var result_active := false
var settings_from_pause := false
var checkpoint_manager: CheckpointManager
var checkpoint_toast_tween: Tween
var retry_hold_seconds := 0.0
var retry_hold_triggered := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_menu.resume_requested.connect(_resume_game)
	pause_menu.checkpoint_retry_requested.connect(_continue_from_checkpoint)
	pause_menu.restart_requested.connect(_restart_game)
	pause_menu.settings_requested.connect(_open_settings)
	pause_menu.main_menu_requested.connect(_return_to_menu)
	result_overlay.replay_requested.connect(_restart_game)
	result_overlay.checkpoint_retry_requested.connect(_continue_from_checkpoint)
	result_overlay.main_menu_requested.connect(_return_to_menu)
	settings_panel.closed.connect(_on_settings_closed)
	checkpoint_toast.visible = false


func _process(delta: float) -> void:
	if result_active or get_tree().paused or checkpoint_manager == null:
		retry_hold_seconds = 0.0
		retry_hold_triggered = false
		return
	if Input.is_action_pressed("retry_checkpoint"):
		retry_hold_seconds += delta
		if retry_hold_seconds >= 1.2 and not retry_hold_triggered:
			retry_hold_triggered = true
			_continue_from_checkpoint()
	else:
		retry_hold_seconds = 0.0
		retry_hold_triggered = false


func bind_manager(game_manager: GameManager) -> void:
	manager = game_manager
	timer_display.bind_manager(game_manager)
	game_manager.game_won.connect(_on_game_won)
	game_manager.game_lost.connect(_on_game_lost)


func bind_company(company: CompanyArea) -> void:
	company.horse_arrival_changed.connect(_on_horse_arrival_changed)
	company.cow_arrival_changed.connect(_on_cow_arrival_changed)
	_on_horse_arrival_changed(company.horse_inside)
	_on_cow_arrival_changed(company.cow_inside)


func bind_level(level: Node) -> void:
	if level.has_signal("objective_changed"):
		level.connect("objective_changed", _on_objective_changed)
	var director := level.get_node_or_null("TutorialDirector") as TutorialDirector
	if director != null:
		tutorial_overlay.bind_director(director)
	checkpoint_manager = level.get_node_or_null("CheckpointManager") as CheckpointManager
	if checkpoint_manager != null:
		checkpoint_manager.checkpoint_activated.connect(_on_checkpoint_activated)
		checkpoint_manager.checkpoint_waiting.connect(_on_checkpoint_waiting)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause_game") or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if result_active:
		return
	if settings_panel.visible:
		settings_panel.close_panel()
	elif pause_menu.visible:
		_resume_game()
	else:
		_pause_game()


func _pause_game() -> void:
	if result_active or pause_menu.visible:
		return
	get_tree().paused = true
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null:
		audio_manager.call("play_sfx", &"ui_pause")
	var logger := get_node_or_null("/root/PlaytestLogger")
	if logger != null:
		logger.call("log_event", "game_paused")
	pause_menu.open_menu()


func _resume_game() -> void:
	pause_menu.close_menu()
	settings_panel.visible = false
	get_tree().paused = false


func _restart_game() -> void:
	pause_menu.close_menu()
	var transition := get_node_or_null("/root/SceneTransition")
	if transition != null and transition.has_method("reload_current_scene"):
		transition.call("reload_current_scene")


func _continue_from_checkpoint() -> void:
	if checkpoint_manager == null:
		return
	pause_menu.close_menu()
	settings_panel.visible = false
	result_overlay.hide_and_reset()
	result_active = false
	if checkpoint_manager.restore_checkpoint():
		get_tree().paused = false


func _open_settings() -> void:
	settings_from_pause = true
	pause_menu.close_menu()
	settings_panel.open_panel()


func _on_settings_closed() -> void:
	if settings_from_pause and not result_active:
		settings_from_pause = false
		pause_menu.open_menu()


func _return_to_menu() -> void:
	pause_menu.close_menu()
	var logger := get_node_or_null("/root/PlaytestLogger")
	if logger != null and bool(logger.get("session_active")):
		logger.call("finish_session", "returned_to_menu", manager.get_remaining_game_seconds() if manager != null else 0)
	var transition := get_node_or_null("/root/SceneTransition")
	if transition != null and transition.has_method("change_scene"):
		transition.call("change_scene", MAIN_MENU_SCENE)


func _on_game_won() -> void:
	if result_active or manager == null:
		return
	result_active = true
	pause_menu.close_menu()
	result_overlay.show_success(manager)


func _on_game_lost() -> void:
	if result_active or manager == null:
		return
	result_active = true
	pause_menu.close_menu()
	result_overlay.show_failure(manager)


func _on_horse_arrival_changed(arrived: bool) -> void:
	horse_state_label.text = "已到达" if arrived else "赶路中"
	horse_state_label.add_theme_color_override("font_color", Color("8ce58b") if arrived else Color("d8c19d"))


func _on_cow_arrival_changed(arrived: bool) -> void:
	cow_state_label.text = "已到达" if arrived else "赶路中"
	cow_state_label.add_theme_color_override("font_color", Color("8ce58b") if arrived else Color("e8e6dd"))


func _on_objective_changed(new_objective: String) -> void:
	objective_text.text = new_objective


func _on_checkpoint_activated(_index: int, checkpoint_name: String) -> void:
	_show_checkpoint_toast("检查点已激活 · %s" % checkpoint_name, Color("8ce58b"))


func _on_checkpoint_waiting(checkpoint_name: String, waiting_for: String) -> void:
	_show_checkpoint_toast("%s：等待%s这位打工搭子" % [checkpoint_name, waiting_for], Color("ffd66a"))


func _show_checkpoint_toast(message: String, color: Color) -> void:
	checkpoint_label.text = message
	checkpoint_label.add_theme_color_override("font_color", color)
	checkpoint_toast.visible = true
	checkpoint_toast.modulate.a = 1.0
	if checkpoint_toast_tween != null and checkpoint_toast_tween.is_valid():
		checkpoint_toast_tween.kill()
	checkpoint_toast_tween = create_tween()
	checkpoint_toast_tween.tween_interval(1.6)
	checkpoint_toast_tween.tween_property(checkpoint_toast, "modulate:a", 0.0, 0.25)
	checkpoint_toast_tween.tween_callback(func() -> void: checkpoint_toast.visible = false)
