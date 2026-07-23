class_name TutorialTrigger
extends Area2D

signal player_entered(trigger: TutorialTrigger, body: Node2D)

var tutorial_data: TutorialData


func setup(data: TutorialData) -> void:
	tutorial_data = data
	name = "Tutorial_%s" % data.tutorial_id
	position = data.trigger_rect.get_center()
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = data.trigger_rect.size
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body_entered)


func has_player_inside() -> bool:
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group("horse") or body.is_in_group("cow"):
			return true
	return false


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("horse") or body.is_in_group("cow"):
		player_entered.emit(self, body)
