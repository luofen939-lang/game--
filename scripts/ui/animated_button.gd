class_name AnimatedButton
extends Button

## 所有商业化按钮的轻量悬停/按下反馈，不在每帧创建 Tween。

var motion_tween: Tween
@export var press_sound: StringName = &"ui_confirm"


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_update_pivot)
	mouse_entered.connect(_animate_to.bind(Vector2.ONE * 1.035, 0.1))
	mouse_entered.connect(_play_ui_sound.bind(&"ui_hover"))
	mouse_exited.connect(_animate_to.bind(Vector2.ONE, 0.12))
	button_down.connect(_animate_to.bind(Vector2.ONE * 0.97, 0.06))
	button_up.connect(_animate_to.bind(Vector2.ONE * 1.02, 0.08))
	pressed.connect(_play_ui_sound.bind(press_sound))
	_update_pivot()


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _animate_to(target_scale: Vector2, duration: float) -> void:
	if motion_tween != null and motion_tween.is_valid():
		motion_tween.kill()
	motion_tween = create_tween()
	motion_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion_tween.tween_property(self, "scale", target_scale, duration)


func _play_ui_sound(event_name: StringName) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_sfx"):
		audio_manager.call("play_sfx", event_name)
