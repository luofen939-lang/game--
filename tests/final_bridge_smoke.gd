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

	var bridge := main.get_node("Level01/Geometry/06_CompanyCampus/BridgeBlock") as PushableObject
	var cow := main.get_node("Level01/PlayerSpawn/Cow") as CharacterBody2D
	_assert(bridge != null, "终点大方块已创建")

	bridge.push_from_horn(1.0)
	_assert(bridge.velocity.x > 0.0, "牛角可以向坑方向推动方块")
	bridge.global_position = Vector2(5900, 660)
	await physics_frame
	await physics_frame
	_assert(bridge.locked_in_pit, "方块掉入坑后锁定")
	_assert(bridge.global_position.is_equal_approx(Vector2(6040, 680)), "方块落在预设桥梁位置")

	cow.global_position = Vector2(6040, 430)
	cow.velocity = Vector2.ZERO
	for _index in range(35):
		await physics_frame
	_assert(cow.global_position.y < 550.0, "牛能够站在桥梁方块顶部")
	print("FINAL_BRIDGE_SMOKE_OK")
	quit(0)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	push_error("FAIL: " + message)
	quit(1)
