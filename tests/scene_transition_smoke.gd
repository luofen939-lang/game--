extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var transition := root.get_node_or_null("SceneTransition")
	_assert(transition != null, "SceneTransition Autoload 已注册")

	var menu_scene := load("res://scenes/ui/MainMenu.tscn") as PackedScene
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu.get_node("SafeArea/MenuContent/MenuCard/Margin/Buttons/StartButton").emit_signal("pressed")
	await _wait_frames(140)
	_assert(current_scene != null and current_scene.name == "Main", "主菜单可淡出并进入第一关")
	var first_game_instance_id := current_scene.get_instance_id()
	transition.call("reload_current_scene")
	await _wait_frames(140)
	_assert(current_scene != null and current_scene.name == "Main", "第一关可通过统一过渡重新开始")
	_assert(current_scene.get_instance_id() != first_game_instance_id, "重新开始会创建全新的关卡实例")
	var reloaded_manager := current_scene as GameManager
	_assert(reloaded_manager != null and reloaded_manager.get_elapsed_countdown_seconds() < 5, "重开后倒计时状态已重置")

	transition.call("change_scene", "res://scenes/ui/MainMenu.tscn")
	await _wait_frames(140)
	_assert(current_scene != null and current_scene.name == "MainMenu", "游戏可返回主菜单")
	print("SCENE_TRANSITION_SMOKE_OK")
	quit(0)


func _wait_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	push_error("FAIL: " + message)
	quit(1)
