class_name ResultOverlay
extends Control

signal replay_requested
signal checkpoint_retry_requested
signal main_menu_requested

@onready var panel_card: PanelContainer = %PanelCard
@onready var result_title: Label = %ResultTitle
@onready var result_subtitle: Label = %ResultSubtitle
@onready var result_stats: Label = %ResultStats
@onready var replay_button: Button = %ReplayButton
@onready var checkpoint_button: Button = %CheckpointButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var action_buttons: VBoxContainer = %ActionButtons

var shown := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	replay_button.pressed.connect(replay_requested.emit)
	checkpoint_button.pressed.connect(checkpoint_retry_requested.emit)
	main_menu_button.pressed.connect(main_menu_requested.emit)
	visible = false


func show_success(manager: GameManager) -> void:
	if shown:
		return
	result_title.text = "打卡成功！"
	result_title.add_theme_color_override("font_color", Color("8ce58b"))
	result_subtitle.text = "今天也是优秀的牛马搭子"
	_fill_stats(manager, "本关完成：准时打卡")
	replay_button.text = "再玩一次"
	checkpoint_button.visible = false
	_show_animated()


func show_failure(manager: GameManager) -> void:
	if shown:
		return
	result_title.text = "迟到啦！"
	result_title.add_theme_color_override("font_color", Color("ff7468"))
	result_subtitle.text = "老板已经站在公司门口等你们了"
	_fill_stats(manager, "本关完成：迟到扣工资")
	replay_button.text = "重新赶路"
	checkpoint_button.visible = true
	_show_animated()


func _fill_stats(manager: GameManager, status_text: String) -> void:
	var elapsed := manager.get_elapsed_countdown_seconds()
	var remaining := manager.get_remaining_game_seconds()
	result_stats.text = "到达用时：%02d:%02d\n剩余时间：%02d:%02d\n%s" % [
		int(elapsed / 60), elapsed % 60,
		int(remaining / 60), remaining % 60,
		status_text,
	]


func _show_animated() -> void:
	shown = true
	visible = true
	panel_card.modulate.a = 0.0
	panel_card.scale = Vector2.ONE * 0.78
	action_buttons.modulate.a = 0.0
	panel_card.pivot_offset = panel_card.size * 0.5
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel_card, "modulate:a", 1.0, 0.16)
	tween.parallel().tween_property(panel_card, "scale", Vector2.ONE, 0.32)
	tween.tween_interval(0.12)
	tween.tween_property(action_buttons, "modulate:a", 1.0, 0.18)
	replay_button.grab_focus()


func hide_and_reset() -> void:
	shown = false
	visible = false
	checkpoint_button.visible = false
