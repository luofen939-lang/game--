extends SceneTree

## 核心反馈回归测试：确认反馈不改变原有技能冲量，且对象池不增长。

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := packed_scene.instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame

	var horse := main.get_node("Level01/PlayerSpawn/Horse") as Horse
	var cow := main.get_node("Level01/PlayerSpawn/Cow") as Cow
	var manager := root.get_node("EffectManager")
	var camera := get_first_node_in_group("feedback_camera") as SharedCamera
	_assert(horse != null and cow != null, "牛马反馈组件已随角色实例化")
	_assert(horse.get_node_or_null("Visual/FeedbackRoot") != null, "马的形变仅作用于视觉根节点")
	_assert(cow.get_node_or_null("Visual/FeedbackRoot") != null, "牛的形变仅作用于视觉根节点")

	# 牛角命中仍保留原型的精确顶飞数值。
	cow.global_position = Vector2(1200.0, 480.0)
	horse.global_position = Vector2(1140.0, 480.0)
	cow.facing = -1.0
	cow.call("_update_horn_position")
	await _wait_physics_frames(3)
	_assert(cow.horn_area.overlaps_body(horse), "牛角检测区能识别面前的马")
	cow.call("_activate_horn")
	_assert(horse.velocity.is_equal_approx(Vector2(-120.0, -790.0)), "牛角顶飞的原有冲量未改变")
	_assert(bool(horse.get_node("Feedback").get("flight_active")), "马进入顶飞拖尾反馈状态")

	# 马踢命中仍保留过坑所需的水平与垂直冲量。
	horse.global_position = Vector2(1600.0, 480.0)
	cow.global_position = Vector2(1660.0, 480.0)
	horse.facing = 1.0
	horse.call("_update_kick_position")
	await _wait_physics_frames(3)
	_assert(horse.kick_area.overlaps_body(cow), "马踢检测区能识别面前的牛")
	horse.call("_activate_kick")
	_assert(cow.velocity.is_equal_approx(Vector2(700.0, -390.0)), "马踢的原有过坑冲量未改变")
	_assert(bool(cow.get_node("Feedback").get("flight_active")), "牛进入被踢拖尾反馈状态")

	# 挥空只做角色动作，不消耗冲击粒子池。
	await _wait_frames(30)
	var active_before_miss: int = manager.get("active_effects").size()
	cow.global_position = Vector2(3000.0, 480.0)
	horse.call("_activate_kick")
	_assert(manager.get("active_effects").size() == active_before_miss, "马踢挥空不播放命中粒子")

	# 重落地使用独立阈值与形变，冲撞则保留原有速度。
	var landing_visual := cow.get_node("Visual/FeedbackRoot") as Node2D
	cow.landed.emit(720.0)
	_assert(landing_visual.scale != Vector2.ONE, "高速落地会触发压缩反馈")
	cow.velocity = Vector2.ZERO
	cow.facing = 1.0
	cow.call("_start_charge")
	_assert(is_equal_approx(cow.velocity.x, 560.0), "冲撞反馈不改变原有冲撞速度")
	_assert(float(cow.get_node("Feedback").get("charge_trail_time")) > 0.0, "冲撞期间启用短速度拖尾")

	# 绳索从顶端短时展开，抓绳反馈不改变检测区。
	var rope := Rope.new()
	main.add_child(rope)
	rope.setup(horse)
	rope.global_position = Vector2(3200.0, 200.0)
	var initial_end_y: float = rope.rope_line.get_point_position(2).y
	rope.call("_process", rope.deploy_duration + 0.01)
	var deployed_end_y: float = rope.rope_line.get_point_position(2).y
	_assert(initial_end_y < 20.0 and deployed_end_y > rope.rope_length * 0.95, "绳索使用短时逐步展开")
	rope.set_climber_position(cow.global_position)
	rope.play_grab_feedback()
	_assert(rope.grab_area != null and rope.grab_area.monitoring, "绳索反馈不影响抓取检测")
	cow.global_position = Vector2(3200.0, 400.0)
	cow.velocity = Vector2.ZERO
	await _wait_physics_frames(3)
	cow.call("_try_grab_rope")
	_assert(cow.is_climbing(), "优化后的绳索仍可被牛抓取")
	cow.call("_finish_climbing", false)

	# 正式放绳使用视觉手部挂点，转向后也不能回到角色胸口。
	var hand_anchor := horse.get_node("Visual/FeedbackRoot/FacingRoot/AnimationRoot/RopeHandAnchor") as Marker2D
	var hand_rope := Rope.new()
	hand_rope.setup(horse, hand_anchor)
	horse.add_child(hand_rope)
	hand_rope.call("_process", 0.01)
	_assert(hand_rope.global_position.distance_to(hand_anchor.global_position) < 0.5, "马绳索起点持续绑定前手挂点")
	hand_rope.queue_free()

	# 震动可取消，且暂停不会在恢复后继续旧震动。
	manager.call("shake", 8.0, 0.4)
	_assert(camera.shake_time_left > 0.0, "统一摄像机震动接口已连接")
	paused = true
	await _wait_frames(2)
	_assert(camera.offset == Vector2.ZERO and is_zero_approx(camera.shake_time_left), "暂停时震动立即清空")
	paused = false

	# 高频触发不会动态增加特效节点。
	var pooled_child_count := manager.get_child_count()
	for index in range(60):
		manager.call("play_effect", Vector2(200.0 + index, 300.0), &"impact", Color.WHITE, 0.5)
	_assert(manager.get_child_count() == pooled_child_count, "高频冲击只复用预建对象池")

	# 掉坑复位后清理形变和拖尾。
	cow.reset_to_spawn()
	var cow_visual := cow.get_node("Visual/FeedbackRoot") as Node2D
	var cow_trail := cow.get_node("Feedback/Trail") as Line2D
	_assert(cow_visual.scale == Vector2.ONE and is_zero_approx(cow_visual.rotation), "角色复位后视觉恢复默认")
	_assert(cow_trail.get_point_count() == 0, "角色复位后拖尾已清空")

	if failed:
		quit(1)
		return
	print("FEEDBACK_SYSTEM_SMOKE_OK")
	quit(0)


func _wait_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await process_frame


func _wait_physics_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await physics_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	failed = true
	push_error("FAIL: " + message)
