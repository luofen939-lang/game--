class_name SharedCamera
extends Camera2D

## 双人共享摄像机：跟随两名玩家的中点，并在分离时轻微缩放。

@export var world_width := 6800.0
@export var camera_height_center := 324.0
@export var follow_speed := 5.0
@export_range(0.0, 2.0, 0.05) var local_shake_multiplier := 1.0

var shake_strength := 0.0
var shake_time_left := 0.0
var shake_duration := 0.0
var shake_rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("feedback_camera")
	shake_rng.randomize()
	position = Vector2(576.0, camera_height_center)
	enabled = true


func _process(delta: float) -> void:
	if get_tree().paused:
		# 暂停、成功或失败时不保留待播放的震动。
		cancel_shake()
		return

	var horses := get_tree().get_nodes_in_group("horse")
	var cows := get_tree().get_nodes_in_group("cow")
	if horses.is_empty() or cows.is_empty():
		return

	var horse := horses[0] as Node2D
	var cow := cows[0] as Node2D
	var midpoint := (horse.global_position + cow.global_position) * 0.5
	midpoint.x = clampf(midpoint.x, 576.0, world_width - 576.0)
	midpoint.y = clampf(midpoint.y, 250.0, 420.0)
	global_position = global_position.lerp(midpoint, 1.0 - exp(-follow_speed * delta))

	var separation := horse.global_position.distance_to(cow.global_position)
	var target_zoom_value := clampf(1.0 - separation / 2600.0, 0.72, 1.0)
	var target_zoom := Vector2.ONE * target_zoom_value
	zoom = zoom.lerp(target_zoom, 1.0 - exp(-3.0 * delta))
	_update_shake(delta)


func shake(strength: float, duration: float) -> void:
	shake_strength = maxf(shake_strength, strength * local_shake_multiplier)
	shake_time_left = maxf(shake_time_left, duration)
	shake_duration = maxf(shake_duration, duration)


func cancel_shake() -> void:
	shake_strength = 0.0
	shake_time_left = 0.0
	shake_duration = 0.0
	offset = Vector2.ZERO


func _update_shake(delta: float) -> void:
	if shake_time_left <= 0.0:
		offset = Vector2.ZERO
		return
	shake_time_left = maxf(shake_time_left - delta, 0.0)
	var decay := shake_time_left / maxf(shake_duration, 0.001)
	var current_strength := shake_strength * decay
	offset = Vector2(
		shake_rng.randf_range(-current_strength, current_strength),
		shake_rng.randf_range(-current_strength, current_strength)
	)
	if shake_time_left <= 0.0:
		cancel_shake()
