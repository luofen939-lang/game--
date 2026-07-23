class_name CharacterFeedback
extends Node2D

## 只操作 Visual/FeedbackRoot，不缩放 CharacterBody2D 或碰撞体。

@export_category("角色反馈")
@export var role_name: StringName = &"horse"
@export_range(0.0, 2.0, 0.05) var squash_strength := 1.0
@export_range(200.0, 900.0, 10.0) var light_landing_threshold := 360.0
@export_range(300.0, 1200.0, 10.0) var heavy_landing_threshold := 650.0
@export_range(0.0, 2.0, 0.05) var landing_weight := 1.0
@export var trail_color := Color(1.0, 0.75, 0.3, 0.42)

@onready var actor: PlayerBase = get_parent() as PlayerBase
@onready var visual_root: Node2D = get_node("../Visual/FeedbackRoot") as Node2D
@onready var trail: Line2D = $Trail

var visual_tween: Tween
var flight_active := false
var climbing_active := false
var visual_lock_time := 0.0
var climb_phase := 0.0
var charge_trail_time := 0.0


func _ready() -> void:
	trail.default_color = trail_color
	if actor != null:
		actor.jumped.connect(_on_jumped)
		actor.landed.connect(_on_landed)
		actor.wall_impacted.connect(_on_wall_impacted)


func _physics_process(delta: float) -> void:
	visual_lock_time = maxf(visual_lock_time - delta, 0.0)
	charge_trail_time = maxf(charge_trail_time - delta, 0.0)
	if climbing_active:
		climb_phase += delta * 11.0
		var pulse := sin(climb_phase) * 0.045 * _get_squash_multiplier()
		visual_root.scale = Vector2(1.0 + pulse, 1.0 - pulse)
		visual_root.rotation = sin(climb_phase * 0.5) * 0.025
		return

	if flight_active and actor != null and not actor.is_on_floor():
		_update_flight_visual()
		_update_trail()
	elif flight_active and actor != null and actor.is_on_floor():
		flight_active = false
		trail.clear_points()
	elif charge_trail_time > 0.0 and actor != null:
		_update_trail()
	elif not flight_active and trail.get_point_count() > 0:
		trail.clear_points()


func play_attack(attack_kind: StringName, facing: float, hit: bool) -> void:
	_kill_visual_tween()
	visual_lock_time = 0.22
	visual_root.rotation = -facing * (0.09 if attack_kind == &"kick" else 0.055)
	visual_root.scale = _deform(Vector2(0.9, 1.08))
	visual_tween = create_tween()
	visual_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var strike_scale := _deform(Vector2(1.22, 0.82) if hit else Vector2(1.1, 0.9))
	visual_tween.tween_property(visual_root, "scale", strike_scale, 0.07)
	visual_tween.parallel().tween_property(visual_root, "rotation", facing * 0.06, 0.07)
	visual_tween.tween_property(visual_root, "scale", Vector2.ONE, 0.13)
	visual_tween.parallel().tween_property(visual_root, "rotation", 0.0, 0.13)
	var windup_event := &"horse_kick_windup" if attack_kind == &"kick" else &"cow_horn_charge"
	_play_sound(windup_event)
	if not hit:
		_play_sound(&"horse_kick_miss" if attack_kind == &"kick" else &"cow_horn_miss")


func play_launch(force: Vector2, launch_kind: StringName) -> void:
	flight_active = true
	trail.clear_points()
	play_directional_hit(force)
	var manager := _get_effect_manager()
	if manager == null:
		return
	var feedback_multiplier := _get_skill_feedback_multiplier(launch_kind)
	var strength := (0.8 if launch_kind == &"kick" else 0.58) * feedback_multiplier
	var color := Color("ff9a5a") if launch_kind == &"kick" else Color("ffe36e")
	manager.call("play_effect", actor.global_position, &"impact", color, strength)
	manager.call("shake", (8.0 if launch_kind == &"kick" else 5.0) * feedback_multiplier, 0.2)
	manager.call("play_sound", &"horse_kick_hit" if launch_kind == &"kick" else &"cow_horn_hit")
	manager.call("play_sound", &"cow_kicked" if launch_kind == &"kick" else &"horse_launched")


func play_directional_hit(force: Vector2) -> void:
	_kill_visual_tween()
	visual_lock_time = 0.18
	var horizontal_force := absf(force.x) >= absf(force.y)
	visual_root.scale = _deform(Vector2(1.3, 0.72) if horizontal_force else Vector2(0.76, 1.28))
	visual_root.rotation = clampf(force.x / 2200.0, -0.18, 0.18)
	visual_tween = create_tween()
	visual_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	visual_tween.tween_property(visual_root, "scale", Vector2.ONE, 0.2)
	visual_tween.parallel().tween_property(visual_root, "rotation", 0.0, 0.2)


func play_charge_start(facing: float) -> void:
	_kill_visual_tween()
	visual_lock_time = 0.42
	charge_trail_time = 0.42
	trail.clear_points()
	visual_root.scale = _deform(Vector2(1.13, 0.86))
	visual_root.rotation = facing * 0.1
	visual_tween = create_tween()
	visual_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	visual_tween.tween_property(visual_root, "scale", _deform(Vector2(1.22, 0.8)), 0.12)
	visual_tween.tween_property(visual_root, "scale", Vector2.ONE, 0.3)
	visual_tween.parallel().tween_property(visual_root, "rotation", 0.0, 0.3)
	_play_world_effect(&"dust", Color("c7b99b"), 0.35)
	var manager := _get_effect_manager()
	if manager != null and manager.has_method("start_sound_loop"):
		manager.call("start_sound_loop", &"cow_charge_loop")


func play_charge_impact(hit_object: bool) -> void:
	play_directional_hit(Vector2(-actor.facing * 500.0, 0.0))
	_play_world_effect(&"impact", Color("ffd05d") if hit_object else Color("b8c0cc"), 0.75 if hit_object else 0.45)
	_request_shake(7.0 if hit_object else 4.0, 0.18)
	var manager := _get_effect_manager()
	if manager != null and manager.has_method("stop_sound_loop"):
		manager.call("stop_sound_loop", &"cow_charge_loop")
	_play_sound(&"cow_charge_impact" if hit_object else &"cow_wall_hit")


func play_rope_grab() -> void:
	play_directional_hit(Vector2(0.0, -180.0))
	_request_shake(2.0, 0.1)
	_play_sound(&"cow_rope_grab")


func set_climbing(active: bool) -> void:
	climbing_active = active
	if not active:
		_kill_visual_tween()


func play_rope_finish() -> void:
	set_climbing(false)
	_play_landing_feedback(light_landing_threshold + 10.0, false)


func _on_jumped() -> void:
	_kill_visual_tween()
	visual_lock_time = 0.16
	visual_root.scale = _deform(Vector2(0.82, 1.2))
	visual_tween = create_tween()
	visual_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	visual_tween.tween_property(visual_root, "scale", Vector2.ONE, 0.16)
	_play_sound(StringName("%s_jump" % role_name))


func _on_landed(impact_speed: float) -> void:
	flight_active = false
	trail.clear_points()
	if impact_speed < light_landing_threshold:
		return
	var heavy := impact_speed >= _get_heavy_landing_threshold()
	_play_landing_feedback(impact_speed, heavy)


func _play_landing_feedback(impact_speed: float, heavy: bool) -> void:
	_kill_visual_tween()
	var weight := landing_weight * (1.0 if heavy else 0.55)
	visual_root.scale = _deform(Vector2(1.0 + 0.22 * weight, 1.0 - 0.2 * weight))
	visual_tween = create_tween()
	visual_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	visual_tween.tween_property(visual_root, "scale", Vector2.ONE, 0.2 if heavy else 0.13)
	_play_world_effect(&"landing", Color("b7a98d"), 0.85 if heavy else 0.38)
	_request_shake(4.5 * landing_weight if heavy else 1.4, 0.14 if heavy else 0.08)
	_play_sound(StringName("%s_%s_land" % [role_name, "heavy" if heavy else "light"]))


func _on_wall_impacted(impact_speed: float) -> void:
	if impact_speed < 300.0:
		return
	# 冲撞状态由 Cow 播放专用撞墙反馈，避免同一帧叠加两次粒子和震动。
	if actor.has_method("is_charging") and bool(actor.call("is_charging")):
		return
	play_directional_hit(Vector2(-actor.velocity.x, 0.0))
	_play_world_effect(&"impact", Color("d7e0e8"), 0.58)
	_request_shake(4.0, 0.14)
	_play_sound(StringName("%s_wall_hit" % role_name))


func _update_flight_visual() -> void:
	if actor == null or visual_lock_time > 0.0:
		return
	if actor.velocity.y < -120.0:
		visual_root.scale = _deform(Vector2(0.9, 1.12))
	elif actor.velocity.y > 150.0:
		visual_root.scale = _deform(Vector2(0.96, 1.06))
	else:
		visual_root.scale = _deform(Vector2(1.08, 0.92))
	visual_root.rotation = clampf(actor.velocity.x / 2800.0, -0.2, 0.2)


func _update_trail() -> void:
	var manager := _get_effect_manager()
	if manager != null and not bool(manager.get("trails_enabled")):
		trail.clear_points()
		return
	trail.add_point(actor.global_position)
	while trail.get_point_count() > 9:
		trail.remove_point(0)


func _play_world_effect(kind: StringName, color: Color, strength: float) -> void:
	var manager := _get_effect_manager()
	if manager != null:
		manager.call("play_effect", actor.global_position + Vector2(0.0, 28.0), kind, color, strength)


func _request_shake(strength: float, duration: float) -> void:
	var manager := _get_effect_manager()
	if manager != null:
		manager.call("shake", strength, duration)


func _play_sound(event_name: StringName) -> void:
	var manager := _get_effect_manager()
	if manager != null:
		manager.call("play_sound", event_name)


func _get_effect_manager() -> Node:
	return get_node_or_null("/root/EffectManager")


func reset_feedback() -> void:
	flight_active = false
	climbing_active = false
	charge_trail_time = 0.0
	visual_lock_time = 0.0
	trail.clear_points()
	_kill_visual_tween()


func _get_squash_multiplier() -> float:
	var manager := _get_effect_manager()
	var global_multiplier := 1.0
	if manager != null:
		global_multiplier = float(manager.get("squash_multiplier"))
	return squash_strength * global_multiplier


func _get_skill_feedback_multiplier(skill_kind: StringName) -> float:
	var manager := _get_effect_manager()
	if manager == null:
		return 1.0
	if skill_kind == &"kick":
		return float(manager.get("kick_feedback_multiplier"))
	return float(manager.get("horn_feedback_multiplier"))


func _get_heavy_landing_threshold() -> float:
	var manager := _get_effect_manager()
	if manager == null:
		return heavy_landing_threshold
	var global_threshold := float(manager.get("heavy_landing_threshold"))
	return minf(heavy_landing_threshold, global_threshold / maxf(landing_weight, 0.5))


func _deform(target_scale: Vector2) -> Vector2:
	return Vector2.ONE + (target_scale - Vector2.ONE) * _get_squash_multiplier()


func _kill_visual_tween() -> void:
	if visual_tween != null and visual_tween.is_valid():
		visual_tween.kill()
	_reset_visual()


func _reset_visual() -> void:
	visual_root.scale = Vector2.ONE
	visual_root.rotation = 0.0
