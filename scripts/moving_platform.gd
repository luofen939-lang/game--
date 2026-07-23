class_name MovingPlatform
extends AnimatableBody2D

## 在两个局部点之间往返的灰盒移动平台。

@export var travel := Vector2(180.0, 0.0)
@export var cycle_seconds := 3.0

var start_position := Vector2.ZERO
var elapsed := 0.0


func _ready() -> void:
	start_position = position
	add_to_group("checkpoint_stateful")


func _physics_process(delta: float) -> void:
	elapsed += delta
	var phase := (1.0 - cos(elapsed * TAU / cycle_seconds)) * 0.5
	position = start_position + travel * phase


func capture_checkpoint_state() -> Dictionary:
	return {"elapsed": elapsed, "position": position}


func restore_checkpoint_state(state: Dictionary) -> void:
	elapsed = float(state.get("elapsed", 0.0))
	position = state.get("position", start_position) as Vector2


func reset_to_initial_state() -> void:
	elapsed = 0.0
	position = start_position
