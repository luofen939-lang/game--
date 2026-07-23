extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	_assert(main_scene != null, "Main.tscn 可加载")
	var main := main_scene.instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await process_frame

	var hud := main.get_node_or_null("GameHUD")
	var manager := main as GameManager
	_assert(hud != null, "GameHUD 已实例化")
	_assert(manager != null, "GameManager 已挂载")
	_assert(hud.get_node_or_null("PauseMenu") != null, "暂停菜单存在")
	_assert(hud.get_node_or_null("ResultOverlay") != null, "结算界面存在")
	_assert(hud.get_node("PauseMenu").get_node_or_null("Center/PanelCard/Margin/Content/CheckpointButton") != null, "暂停菜单提供最近检查点重试")

	var pause_event := InputEventAction.new()
	pause_event.action = "pause_game"
	pause_event.pressed = true
	hud.call("_unhandled_input", pause_event)
	await process_frame
	_assert(paused, "Esc 可暂停游戏")
	_assert(hud.get_node("PauseMenu").visible, "暂停菜单可见")
	hud.call("_resume_game")
	await process_frame
	_assert(not paused, "继续赶路可恢复游戏")

	hud.call("_pause_game")
	hud.call("_open_settings")
	await process_frame
	_assert(paused, "暂停设置不会恢复关卡")
	_assert(hud.get_node("SettingsPanel").visible, "暂停菜单可打开设置")
	hud.get_node("SettingsPanel").call("close_panel")
	await process_frame
	_assert(hud.get_node("PauseMenu").visible, "关闭设置后返回暂停菜单")
	hud.call("_resume_game")

	manager.request_success()
	await process_frame
	_assert(paused, "成功后游戏暂停")
	_assert(hud.get_node("ResultOverlay").visible, "成功结算可见")
	hud.call("_unhandled_input", pause_event)
	_assert(not hud.get_node("PauseMenu").visible, "结算出现后禁止再次打开暂停菜单")
	paused = false
	root.remove_child(main)
	main.queue_free()
	await process_frame

	var failure_main := main_scene.instantiate()
	root.add_child(failure_main)
	current_scene = failure_main
	await process_frame
	await process_frame
	var failure_hud := failure_main.get_node("GameHUD")
	var failure_manager := failure_main as GameManager
	failure_manager.call("_finish_with_failure")
	await process_frame
	_assert(paused, "失败后游戏暂停")
	_assert(failure_hud.get_node("ResultOverlay").visible, "失败结算可见")
	failure_hud.call("_continue_from_checkpoint")
	await process_frame
	_assert(not paused and failure_manager.game_state == GameManager.GameState.RUNNING, "失败后可从最近检查点继续")
	_assert(not failure_hud.get_node("ResultOverlay").visible, "检查点继续会关闭失败结算")

	paused = false
	await _test_settings_persistence()
	print("UI_FLOW_SMOKE_OK")
	quit(0)


func _test_settings_persistence() -> void:
	const SETTINGS_PATH := "user://settings.cfg"
	var absolute_path := ProjectSettings.globalize_path(SETTINGS_PATH)
	var existed_before := FileAccess.file_exists(SETTINGS_PATH)
	var previous := ConfigFile.new()
	if existed_before:
		previous.load(SETTINGS_PATH)

	var settings_scene := load("res://scenes/ui/SettingsPanel.tscn") as PackedScene
	var first_panel := settings_scene.instantiate() as SettingsPanel
	root.add_child(first_panel)
	await process_frame
	first_panel.open_panel()
	first_panel.master_slider.value = 67.0
	first_panel.music_slider.value = 58.0
	first_panel.sfx_slider.value = 79.0
	first_panel.fullscreen_check.button_pressed = false
	first_panel.screen_shake_check.button_pressed = false
	first_panel.tutorial_enabled_check.button_pressed = false
	first_panel.close_panel()
	first_panel.queue_free()
	await process_frame

	var second_panel := settings_scene.instantiate() as SettingsPanel
	root.add_child(second_panel)
	await process_frame
	_assert(is_equal_approx(second_panel.master_slider.value, 67.0), "主音量设置可持久化")
	_assert(is_equal_approx(second_panel.music_slider.value, 58.0), "音乐音量设置可持久化")
	_assert(is_equal_approx(second_panel.sfx_slider.value, 79.0), "音效音量设置可持久化")
	_assert(not second_panel.fullscreen_check.button_pressed, "窗口模式设置可持久化")
	_assert(not second_panel.screen_shake_check.button_pressed, "摄像机震动开关可持久化")
	_assert(not second_panel.tutorial_enabled_check.button_pressed, "教学提示开关可持久化")
	_assert(not bool(root.get_node("TutorialService").call("is_enabled")), "教学开关已应用到教学服务")
	_assert(not bool(root.get_node("EffectManager").get("camera_shake_enabled")), "震动开关已应用到反馈管理器")
	_assert(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Music/SFX 音频总线可用")
	second_panel.queue_free()

	if existed_before:
		previous.save(SETTINGS_PATH)
	else:
		DirAccess.remove_absolute(absolute_path)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	push_error("FAIL: " + message)
	quit(1)
