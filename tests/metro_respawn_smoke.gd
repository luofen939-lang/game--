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
	var horse := main.get_node("Level01/PlayerSpawn/Horse") as CharacterBody2D
	var cow := main.get_node("Level01/PlayerSpawn/Cow") as CharacterBody2D
	var safe_checkpoint := Vector2(4400, 360)
	level.call("_on_checkpoint_body_entered", horse, 4, safe_checkpoint)
	level.call("_on_checkpoint_body_entered", cow, 4, safe_checkpoint)

	horse.global_position = Vector2(4400, 760)
	cow.global_position = Vector2(4400, 760)
	for _index in range(45):
		await physics_frame

	_assert(horse.global_position.y < 430.0, "马重生在地铁固定平台上")
	_assert(cow.global_position.y < 430.0, "牛重生在地铁固定平台上")
	_assert(cow.global_position.x > 4300.0 and cow.global_position.x < 4500.0, "牛不会进入重复掉落循环")
	print("METRO_RESPAWN_SMOKE_OK")
	quit(0)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	push_error("FAIL: " + message)
	quit(1)
