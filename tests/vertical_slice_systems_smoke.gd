extends SceneTree

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate() as GameManager
	root.add_child(main)
	current_scene = main
	await _wait_frames(5)

	var audio := root.get_node("AudioManager") as GameAudioManager
	_assert(audio != null and audio.music_players.size() == 2 and audio.ambience_players.size() == 2, "统一音频管理器使用固定双播放器淡入池")
	for bus_name in ["Master", "Music", "SFX", "CharacterSFX", "EnvironmentSFX", "UI"]:
		_assert(AudioServer.get_bus_index(bus_name) >= 0, "音频总线存在：%s" % bus_name)
	audio.request_music(&"level_normal")
	audio.request_music(&"level_normal")
	_assert(audio.current_music_state == &"level_normal", "重复请求不会叠加音乐状态")
	_assert(audio.music_players.any(func(player: AudioStreamPlayer) -> bool: return player.playing), "普通关卡音乐播放器正在播放")
	_assert(audio.has_audio_asset(&"horse_kick_hit"), "马后踢命中音效已实际加载")
	audio.play_sfx(&"horse_kick_hit")
	var character_pool := audio.sfx_pools.get(&"CharacterSFX", []) as Array[AudioStreamPlayer]
	_assert(character_pool.any(func(player: AudioStreamPlayer) -> bool: return player.playing), "马后踢命中音效播放器正在播放")
	_assert(audio.sound_library.size() == 33, "33个角色和UI音效已全部加载")
	_assert(audio.music_library.size() == 3, "菜单、普通和紧张音乐已全部加载")
	_assert(audio.ambience_library.size() == 6, "六个区域环境循环已全部加载")

	var level := main.get_node("Level01") as LongLevel
	var horse := main.get_node("Level01/PlayerSpawn/Horse") as Horse
	var cow := main.get_node("Level01/PlayerSpawn/Cow") as Cow
	var director := level.get_node("TutorialDirector") as TutorialDirector
	var service := root.get_node("TutorialService") as TutorialServiceManager
	_assert(director.triggers.size() == 6, "六阶段教学由独立数据资源生成")
	_assert(not service.get_action_label(&"horse_jump", 1).is_empty(), "键盘提示从 Input Map 动态读取")
	_assert(_has_joy_binding(&"horse_jump", 0) and _has_joy_binding(&"cow_jump", 1), "双手柄映射已分别绑定到玩家1和玩家2")

	var progress_path := TutorialServiceManager.PROGRESS_PATH
	var progress_existed := FileAccess.file_exists(progress_path)
	var previous_progress := ConfigFile.new()
	if progress_existed:
		previous_progress.load(progress_path)
	service.reset_progress()
	cow.horn_active.emit(true)
	_assert(service.is_completed(&"horn"), "教学完成监听真实牛角命中信号")

	var checkpoints := level.get_node("CheckpointManager") as CheckpointManager
	_assert(checkpoints.get_child_count() == 6, "第一关创建六个双人检查点")
	main.elapsed_countdown_seconds = 123.0
	checkpoints.register_checkpoint_body(horse, 1)
	checkpoints.register_checkpoint_body(cow, 1)
	_assert(checkpoints.get_active_checkpoint_index() == 1, "牛马同时到达后才激活检查点")
	var truck := level.get_node("Geometry/04_CommercialStreet/TrafficTruck") as PushableObject
	var saved_truck_position := truck.global_position
	truck.global_position += Vector2(400.0, 200.0)
	_assert(checkpoints.restore_checkpoint(), "可从最近检查点恢复")
	_assert(truck.global_position.is_equal_approx(saved_truck_position), "关键可推动物体恢复检查点快照")
	_assert(absf(main.elapsed_countdown_seconds - 123.0) < 2.0, "检查点恢复保留当时剩余时间")
	_assert(get_nodes_in_group("horse").size() == 1 and get_nodes_in_group("cow").size() == 1, "检查点重试不会重复实例化角色")
	await checkpoints.rescue_player(cow, Vector2(835.0, 500.0))
	_assert(cow.global_position.is_equal_approx(Vector2(835.0, 500.0)) and cow.velocity == Vector2.ZERO, "单角色掉坑救援清除速度并回到安全点")

	var logger := root.get_node("PlaytestLogger") as PlaytestLoggerManager
	logger.set_logging_enabled(true)
	logger.start_session()
	logger.set_region("住宅街")
	logger.record_skill(&"horn", true)
	logger.log_event("player_fell", {"role": "cow"})
	logger.finish_session("test", 321)
	_assert(FileAccess.file_exists(logger.last_json_path) and FileAccess.file_exists(logger.last_summary_path), "试玩结束生成独立JSON与Markdown摘要")
	var json_text := FileAccess.get_file_as_string(logger.last_json_path)
	_assert(not json_text.contains("email") and not json_text.contains("ip_address") and not json_text.contains("device_id"), "试玩日志不包含个人识别信息")

	_cleanup_file(logger.last_json_path)
	_cleanup_file(logger.last_summary_path)
	if progress_existed:
		previous_progress.save(progress_path)
	else:
		_cleanup_file(progress_path)
	audio.stop_all_audio()

	if failed:
		quit(1)
		return
	print("VERTICAL_SLICE_SYSTEMS_SMOKE_OK")
	quit(0)


func _has_joy_binding(action: StringName, device: int) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if (event is InputEventJoypadButton or event is InputEventJoypadMotion) and event.device == device:
			return true
	return false


func _cleanup_file(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	failed = true
	push_error("FAIL: " + message)
