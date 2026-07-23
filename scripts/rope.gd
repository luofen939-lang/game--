class_name Rope
extends Node2D

## 非物理绳索：负责绘制、抓取范围检测和交互提示。
## Rope 作为 Horse 的子节点，因此会自然跟随马的位置。

@export var rope_length := 300.0
@export var grab_width := 90.0
@export_range(0.05, 0.6, 0.01) var deploy_duration := 0.22
@export_range(0.0, 16.0, 0.5) var sway_amount := 5.0
@export_range(1.0, 10.0, 0.25) var sway_speed := 4.0

var owner_horse: Node2D
var hand_anchor: Node2D
var deployment_grace_left := 0.2

var rope_line: Line2D
var grab_area: Area2D
var prompt_label: Label
var deploy_elapsed := 0.0
var sway_elapsed := 0.0
var grab_sway := 0.0
var climber_active := false
var climber_global_position := Vector2.ZERO


func _ready() -> void:
	add_to_group("ropes")
	deployment_grace_left = deploy_duration
	_sync_to_hand()
	_build_line()
	_build_grab_area()
	_build_prompt()
	_play_sound(&"horse_rope_deploy")


func setup(horse: Node2D, anchor: Node2D = null) -> void:
	owner_horse = horse
	hand_anchor = anchor


func _process(delta: float) -> void:
	_sync_to_hand()
	deployment_grace_left = maxf(deployment_grace_left - delta, 0.0)
	_update_rope_visual(delta)
	if prompt_label == null or grab_area == null:
		return

	var cow_nearby := false
	for body in grab_area.get_overlapping_bodies():
		if body.is_in_group("cow") and body.has_method("is_climbing") and not body.is_climbing():
			cow_nearby = true
			break
	prompt_label.visible = cow_nearby and deployment_grace_left <= 0.0


func can_be_grabbed_by(cow: CharacterBody2D) -> bool:
	return deployment_grace_left <= 0.0 and cow != null and grab_area != null and grab_area.overlaps_body(cow)


func get_rope_top() -> Vector2:
	return global_position


func get_climb_target() -> Vector2:
	# 完成攀爬后把牛放在马旁边，避免与绳索或马重叠。
	var side := 1.0
	if owner_horse != null:
		side = -float(owner_horse.get("facing"))
	return get_rope_top() + Vector2(side * 58.0, 4.0)


func set_prompt_visible(value: bool) -> void:
	if prompt_label != null:
		prompt_label.visible = value


func play_grab_feedback() -> void:
	grab_sway = maxf(grab_sway, 10.0)
	var manager := get_node_or_null("/root/EffectManager")
	if manager != null:
		var effect_position := climber_global_position if climber_active else global_position + Vector2(0.0, rope_length)
		manager.call("play_effect", effect_position, &"impact", Color("fff0a8"), 0.28)
		manager.call("shake", 1.8, 0.1)


func set_climber_position(value: Vector2) -> void:
	climber_active = true
	climber_global_position = value


func clear_climber() -> void:
	climber_active = false
	grab_sway = maxf(grab_sway, 4.0)


func _build_line() -> void:
	rope_line = Line2D.new()
	rope_line.name = "RopeLine"
	rope_line.width = 6.0
	rope_line.default_color = Color("d8b36a")
	rope_line.add_point(Vector2(0.0, 2.0))
	rope_line.add_point(Vector2(0.0, 2.0))
	rope_line.add_point(Vector2(0.0, 2.0))
	add_child(rope_line)
	var grip_knot := Polygon2D.new()
	grip_knot.name = "GripKnot"
	grip_knot.polygon = PackedVector2Array([
		Vector2(-4.0, -2.0), Vector2(0.0, -4.0), Vector2(4.0, -2.0),
		Vector2(4.0, 3.0), Vector2(0.0, 5.0), Vector2(-4.0, 3.0),
	])
	grip_knot.color = Color("f3cf7a")
	add_child(grip_knot)


func _update_rope_visual(delta: float) -> void:
	if rope_line == null:
		return
	deploy_elapsed = minf(deploy_elapsed + delta, deploy_duration)
	sway_elapsed += delta
	grab_sway = move_toward(grab_sway, 0.0, 16.0 * delta)
	var deploy_ratio := clampf(deploy_elapsed / maxf(deploy_duration, 0.001), 0.0, 1.0)
	var current_length := lerpf(2.0, rope_length, ease(deploy_ratio, 0.65))
	var climb_influence := 0.0
	if climber_active:
		var local_climber_y := clampf(to_local(climber_global_position).y, 0.0, rope_length)
		climb_influence = 2.5 + 2.5 * (local_climber_y / maxf(rope_length, 1.0))
	var sway := sin(sway_elapsed * sway_speed) * (sway_amount + grab_sway + climb_influence)
	rope_line.set_point_position(0, Vector2(0.0, 2.0))
	rope_line.set_point_position(1, Vector2(sway * 0.42, current_length * 0.52))
	rope_line.set_point_position(2, Vector2(sway, current_length))


func _sync_to_hand() -> void:
	if not is_instance_valid(owner_horse) or not is_instance_valid(hand_anchor):
		return
	# Rope 仍是 Horse 的子节点，但位置每帧取自视觉手部挂点，因此转向和动画时不会回到胸口。
	position = owner_horse.to_local(hand_anchor.global_position)


func _play_sound(event_name: StringName) -> void:
	var manager := get_node_or_null("/root/EffectManager")
	if manager != null:
		manager.call("play_sound", event_name)


func _build_grab_area() -> void:
	grab_area = Area2D.new()
	grab_area.name = "GrabArea"
	grab_area.collision_layer = 0
	grab_area.collision_mask = 2
	grab_area.monitoring = true
	grab_area.position = Vector2(0.0, rope_length * 0.5)

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(grab_width, rope_length)
	collision.shape = shape
	grab_area.add_child(collision)
	add_child(grab_area)


func _build_prompt() -> void:
	prompt_label = Label.new()
	prompt_label.name = "GrabPrompt"
	var service := get_node_or_null("/root/TutorialService")
	var action_label := service.call("get_action_label", &"cow_climb", 2) as String if service != null else "L"
	prompt_label.text = "牛：按住 %s 抓住绳子" % action_label
	prompt_label.position = Vector2(-92.0, rope_length - 52.0)
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color("fff0a8"))
	prompt_label.visible = false
	add_child(prompt_label)
