extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := packed_scene.instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame

	var level := main.get_node("Level01")
	var horse := main.get_node("Level01/PlayerSpawn/Horse") as PlayerBase
	var cow := main.get_node("Level01/PlayerSpawn/Cow") as PlayerBase

	# 牛掉坑时应回到仍站在安全地面的马身边。
	horse.global_position = Vector2(2170, 500)
	horse.velocity = Vector2.ZERO
	for _index in range(12):
		await physics_frame
	cow.set_spawn_position(Vector2(2600, 500))
	level.call("_handle_cooperative_respawn", cow)
	_assert(cow.global_position.is_equal_approx(horse.global_position), "牛掉坑后在马当前位置复活")

	# 马掉坑时先回检查点，并同步覆盖牛的下一次复活位置。
	horse.set_spawn_position(Vector2(1750, 500))
	horse.global_position = Vector2(2000, 760)
	cow.set_spawn_position(Vector2(2600, 500))
	level.call("_handle_cooperative_respawn", horse)
	_assert(horse.global_position.is_equal_approx(Vector2(1750, 500)), "马回到自己的安全检查点")
	_assert(cow.get_spawn_position().is_equal_approx(horse.global_position), "牛的复活点同步为马的位置")

	# 商业街使用独立固定恢复点，不受高处马的位置影响。
	horse.global_position = Vector2(3600, 340)
	cow.global_position = Vector2(3900, 760)
	level.call("_handle_fixed_respawn", cow, Vector2(3100, 500))
	_assert(cow.global_position.is_equal_approx(Vector2(3100, 500)), "商业街牛固定复活在蓝色卡车左侧")
	print("COOPERATIVE_RESPAWN_SMOKE_OK")
	quit(0)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	push_error("FAIL: " + message)
	quit(1)
