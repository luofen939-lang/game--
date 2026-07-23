class_name TimerDisplay
extends PanelContainer

## 仅显示 GameManager 提供的剩余时间；不复制计时逻辑。

@onready var time_label: Label = %TimeLabel
@onready var progress_bar: ProgressBar = %TimeProgress

var total_seconds := 1
var final_warning_seconds := 10
var warning_tween: Tween


func _ready() -> void:
	pivot_offset = size * 0.5
	resized.connect(func() -> void: pivot_offset = size * 0.5)


func bind_manager(manager: GameManager) -> void:
	total_seconds = maxi(manager.get_total_countdown_seconds(), 1)
	final_warning_seconds = manager.get_final_warning_threshold()
	progress_bar.max_value = total_seconds
	manager.time_changed.connect(_on_time_changed)
	manager.game_won.connect(stop_warning)
	manager.game_lost.connect(stop_warning)
	_on_time_changed(manager.get_remaining_game_seconds())


func _on_time_changed(remaining_seconds: int) -> void:
	var minutes := int(remaining_seconds / 60)
	var seconds := remaining_seconds % 60
	time_label.text = "%02d:%02d" % [minutes, seconds]
	progress_bar.value = remaining_seconds

	if remaining_seconds <= final_warning_seconds and remaining_seconds > 0:
		time_label.add_theme_color_override("font_color", Color("ff6f61"))
		_start_final_warning()
		_play_countdown_warning()
	elif remaining_seconds < 60:
		time_label.add_theme_color_override("font_color", Color("ff9a52"))
		stop_warning()
	else:
		time_label.add_theme_color_override("font_color", Color("ffd66a"))
		stop_warning()


func _start_final_warning() -> void:
	if warning_tween != null and warning_tween.is_valid():
		return
	warning_tween = create_tween().set_loops()
	warning_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	warning_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	warning_tween.tween_property(self, "scale", Vector2.ONE * 1.035, 0.28)
	warning_tween.tween_property(self, "scale", Vector2.ONE, 0.28)


func stop_warning() -> void:
	if warning_tween != null and warning_tween.is_valid():
		warning_tween.kill()
	warning_tween = null
	scale = Vector2.ONE


func _play_countdown_warning() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_sfx"):
		audio_manager.call("play_sfx", &"ui_countdown_warning")
