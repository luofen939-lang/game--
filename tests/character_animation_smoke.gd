extends SceneTree

## 角色动画状态、优先级、暂停与碰撞隔离回归测试。

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := packed_scene.instantiate()
	root.add_child(main)
	current_scene = main
	await _wait_physics_frames(8)

	var horse := main.get_node("Level01/PlayerSpawn/Horse") as Horse
	var cow := main.get_node("Level01/PlayerSpawn/Cow") as Cow
	var horse_controller := horse.get_node("AnimationController") as HorseAnimationController
	var cow_controller := cow.get_node("AnimationController") as CowAnimationController
	var horse_player := horse.get_node("AnimationPlayer") as AnimationPlayer
	var cow_player := cow.get_node("AnimationPlayer") as AnimationPlayer
	_assert(horse_controller != null and cow_controller != null, "马和牛均已接入动画控制器")
	_assert(horse.get_node("Visual/FeedbackRoot/FacingRoot/AnimationRoot/Body") is RoundCharacterBody, "马已使用圆润西装身体")
	_assert(cow.get_node("Visual/FeedbackRoot/FacingRoot/AnimationRoot/Body") is RoundCharacterBody, "牛已使用圆润西装身体")
	_assert(horse_controller.get_available_animations().size() == 16, "马的16个要求动画状态已注册")
	_assert(cow_controller.get_available_animations().size() == 21, "牛的21个要求动画状态已注册")
	for animation_name: StringName in horse_controller.get_available_animations():
		_assert(horse_player.has_animation(animation_name), "马动画名可加载：%s" % animation_name)
	for animation_name: StringName in cow_controller.get_available_animations():
		_assert(cow_player.has_animation(animation_name), "牛动画名可加载：%s" % animation_name)

	# 朝向仅修改纯视觉 FacingRoot，不改角色根节点和碰撞形状。
	horse.facing = -1.0
	horse.call("_update_facing_visual")
	var horse_facing_root := horse.get_node("Visual/FeedbackRoot/FacingRoot") as Node2D
	var horse_collision := horse.get_node("CollisionShape2D") as CollisionShape2D
	_assert(horse_facing_root.scale.x < 0.0, "圆润矢量外观可正确转向")
	_assert(horse.scale == Vector2.ONE and horse_collision.scale == Vector2.ONE, "转向不缩放 CharacterBody2D 或碰撞体")

	# 基础状态与落地分类。
	horse_controller.preview_animation(CharacterAnimationController.IDLE)
	_assert(horse_controller.get_current_animation_name() == &"idle", "马可播放 idle")
	horse_controller.preview_animation(CharacterAnimationController.RUN)
	_assert(horse_controller.get_current_animation_name() == &"run", "马可播放 run")
	horse_controller.leave_preview_mode()
	horse.jumped.emit()
	_assert(horse_controller.get_current_animation_name() == &"jump_start", "起跳信号进入 jump_start")
	horse.landed.emit(500.0)
	_assert(horse_controller.get_current_animation_name() == &"land", "普通落地进入 land")
	horse.landed.emit(760.0)
	_assert(horse_controller.get_current_animation_name() == &"heavy_land", "高速落地进入 heavy_land")
	horse_controller.reset_animation_state()
	horse.global_position = Vector2(600.0, 400.0)
	horse.velocity = Vector2(0.0, -260.0)
	await _wait_physics_frames(2)
	_assert(horse_controller.get_current_animation_name() == &"rise", "离地上升时进入 rise")
	horse.velocity.y = 260.0
	await _wait_physics_frames(2)
	_assert(horse_controller.get_current_animation_name() == &"fall", "空中下落时进入 fall")
	horse.reset_to_spawn()
	await _wait_physics_frames(15)

	# 技能序列优先于普通跑步。
	horse.kick_started.emit()
	_assert(horse_controller.get_current_animation_name() == &"kick_windup", "马踢从 kick_windup 开始")
	horse.velocity.x = horse.move_speed
	horse_controller.call("_physics_process", 0.02)
	_assert(horse_controller.get_current_animation_name() == &"kick_windup", "技能动画不被 run 抢占")
	horse_controller.call("_physics_process", 0.04)
	_assert(horse_controller.get_current_animation_name() == &"kick_active", "马踢进入 kick_active")
	horse_controller.call("_physics_process", 0.09)
	_assert(horse_controller.get_current_animation_name() == &"kick_recover", "马踢进入 kick_recover")
	horse_controller.call("_physics_process", 0.16)
	_assert(horse_controller.get_current_animation_name() != &"kick_recover", "马踢恢复后不会卡住")

	cow.horn_started.emit()
	_assert(cow_controller.get_current_animation_name() == &"horn_charge", "牛角从 horn_charge 开始")
	cow_controller.call("_physics_process", 0.05)
	_assert(cow_controller.get_current_animation_name() == &"horn_attack", "牛角进入 horn_attack")
	cow_controller.call("_physics_process", 0.09)
	_assert(cow_controller.get_current_animation_name() == &"horn_recover", "牛角进入 horn_recover")
	cow_controller.call("_physics_process", 0.16)
	_assert(cow_controller.get_current_animation_name() != &"horn_recover", "牛角恢复后不会卡住")

	# 受击、冲撞和绳索状态。
	horse.coop_launched.emit(Vector2(120.0, -790.0), &"horn")
	_assert(horse_controller.get_current_animation_name() == &"launched", "马被顶飞进入 launched")
	cow.coop_launched.emit(Vector2(700.0, -390.0), &"kick")
	_assert(cow_controller.get_current_animation_name() == &"kicked", "牛被踢中进入 kicked")
	cow.charge_started.emit()
	_assert(cow_controller.get_current_animation_name() == &"charge_start", "冲撞从 charge_start 开始")
	cow.charge_time_left = 0.3
	cow_controller.call("_clear_sequence")
	cow_controller.call("_physics_process", 0.01)
	_assert(cow_controller.get_current_animation_name() == &"charge_loop", "实际冲撞期间进入 charge_loop")
	cow.charge_impact.emit(false)
	_assert(cow_controller.get_current_animation_name() == &"wall_hit", "冲撞失败进入 wall_hit")
	cow.rope_grabbed.emit()
	_assert(cow_controller.get_current_animation_name() == &"rope_grab", "抓绳进入 rope_grab")
	cow.rope_climb_finished.emit(true)
	_assert(cow_controller.get_current_animation_name() == &"rope_exit", "离开绳索进入 rope_exit")
	horse.rope_deployed.emit()
	_assert(horse_controller.get_current_animation_name() == &"rope_deploy", "放绳进入 rope_deploy")
	cow.cow_state = Cow.CowState.CLIMBING
	cow_controller.call("_clear_sequence")
	cow_controller.call("_physics_process", 0.01)
	_assert(cow_controller.get_current_animation_name() == &"rope_climb", "爬绳时优先使用 rope_climb 而非 fall")
	cow.cow_state = Cow.CowState.NORMAL
	cow.charge_time_left = 0.0
	horse.horse_state = Horse.HorseState.ROPE_DEPLOYED
	horse_controller.call("_clear_sequence")
	horse_controller.call("_physics_process", 0.01)
	_assert(horse_controller.get_current_animation_name() == &"rope_hold", "绳索已放下时马进入 rope_hold")
	horse.horse_state = Horse.HorseState.NORMAL

	# 失败后冻结在稳定受挫姿态，不再返回普通移动。
	cow_controller.call("_on_failure")
	_assert(cow_controller.get_current_animation_name() == &"stunned", "失败后牛保持 stunned 姿态")
	cow_controller.reset_animation_state()

	# 普通暂停会冻结 AnimationPlayer。
	horse_controller.preview_animation(&"idle")
	await _wait_process_frames(3)
	var position_before_pause := horse_player.current_animation_position
	paused = true
	await _wait_process_frames(5)
	_assert(is_equal_approx(horse_player.current_animation_position, position_before_pause), "暂停时角色动画冻结")
	paused = false
	horse_controller.leave_preview_mode()

	# 胜利优先级最高，且结算暂停后仍保留庆祝播放模式。
	var manager := main as GameManager
	manager.request_success()
	await _wait_process_frames(2)
	_assert(horse_controller.get_current_animation_name() == &"victory", "成功后马进入 victory")
	_assert(cow_controller.get_current_animation_name() == &"victory", "成功后牛进入 victory")
	_assert(horse_player.process_mode == Node.PROCESS_MODE_ALWAYS, "胜利动画可在结算遮罩下继续")
	paused = false

	# 所有动画后物理根和碰撞体仍保持默认变换。
	_assert(horse.scale == Vector2.ONE and horse_collision.scale == Vector2.ONE, "完整动画流程不改变马的碰撞变换")
	var cow_collision := cow.get_node("CollisionShape2D") as CollisionShape2D
	_assert(cow.scale == Vector2.ONE and cow_collision.scale == Vector2.ONE, "完整动画流程不改变牛的碰撞变换")
	var preview_scene := load("res://scenes/debug/CharacterAnimationPreview.tscn") as PackedScene
	_assert(preview_scene != null and preview_scene.can_instantiate(), "角色动画独立预览场景可加载")

	if failed:
		quit(1)
		return
	print("CHARACTER_ANIMATION_SMOKE_OK")
	quit(0)


func _wait_physics_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await physics_frame


func _wait_process_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	failed = true
	push_error("FAIL: " + message)
