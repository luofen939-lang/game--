extends CanvasLayer

## 全局场景切换遮罩。所有菜单、重开和返回操作统一经过这里。

const FADE_DURATION := 0.24

var overlay: ColorRect
var transitioning := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.025, 0.04, 0.07, 0.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)


func change_scene(scene_path: String) -> void:
	if transitioning or not ResourceLoader.exists(scene_path):
		return
	transitioning = true
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0)
	get_tree().paused = false
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("无法切换场景：%s，错误码：%s" % [scene_path, error])
		transitioning = false
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		await _fade_to(0.0)
		return
	await get_tree().process_frame
	await _fade_to(0.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false


func reload_current_scene() -> void:
	var current_scene := get_tree().current_scene
	if current_scene != null and not current_scene.scene_file_path.is_empty():
		change_scene(current_scene.scene_file_path)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(overlay, "color:a", alpha, FADE_DURATION)
	await tween.finished
