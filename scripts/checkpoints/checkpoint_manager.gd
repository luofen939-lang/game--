class_name CheckpointManager
extends Node2D

## 双人检查点、关键机关快照和单角色救援入口。

signal checkpoint_waiting(checkpoint_name: String, waiting_for: String)
signal checkpoint_activated(index: int, checkpoint_name: String)
signal player_rescued(role: StringName, checkpoint_index: int)
signal checkpoint_restored(index: int)

const CHECKPOINTS := [
	{"name": "家门口", "area": Rect2(20, 300, 260, 330), "horse": Vector2(100, 500), "cow": Vector2(185, 500)},
	{"name": "老城区入口", "area": Rect2(680, 300, 250, 330), "horse": Vector2(760, 500), "cow": Vector2(835, 500)},
	{"name": "施工区入口", "area": Rect2(1680, 300, 250, 350), "horse": Vector2(1750, 500), "cow": Vector2(1830, 500)},
	{"name": "商业街入口", "area": Rect2(2980, 300, 300, 350), "horse": Vector2(3060, 500), "cow": Vector2(3140, 500)},
	{"name": "地铁站入口", "area": Rect2(4320, 210, 320, 360), "horse": Vector2(4400, 360), "cow": Vector2(4480, 360)},
	{"name": "公司园区入口", "area": Rect2(5280, 300, 330, 350), "horse": Vector2(5370, 500), "cow": Vector2(5450, 500)},
]

var active_checkpoint := 0
var snapshot: Dictionary = {}
var overlaps: Dictionary = {}
var horse: Horse
var cow: Cow
var level: LongLevel
var game_manager: GameManager
var rescue_locks: Dictionary = {}
var checkpoint_overrides: Dictionary = {}
var activated_indices: Dictionary = {}


func _ready() -> void:
	add_to_group("checkpoint_manager")
	_build_triggers()
	_initialize.call_deferred()


func _initialize() -> void:
	level = get_parent() as LongLevel
	horse = get_tree().get_first_node_in_group("horse") as Horse
	cow = get_tree().get_first_node_in_group("cow") as Cow
	game_manager = get_tree().current_scene as GameManager
	if horse == null or cow == null:
		return
	_activate_checkpoint(0, true)


func _build_triggers() -> void:
	for index in range(CHECKPOINTS.size()):
		var definition: Dictionary = CHECKPOINTS[index]
		var rect := definition["area"] as Rect2
		var area := Area2D.new()
		area.name = "Checkpoint%02d" % index
		area.position = rect.get_center()
		area.collision_layer = 0
		area.collision_mask = 2
		area.monitoring = true
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collision.shape = shape
		area.add_child(collision)
		area.body_entered.connect(_on_body_entered.bind(index))
		area.body_exited.connect(_on_body_exited.bind(index))
		add_child(area)
		overlaps[index] = {"horse": false, "cow": false}


func _on_body_entered(body: Node2D, index: int) -> void:
	register_checkpoint_body(body, index)


func _on_body_exited(body: Node2D, index: int) -> void:
	if body.is_in_group("horse"):
		overlaps[index]["horse"] = false
	elif body.is_in_group("cow"):
		overlaps[index]["cow"] = false


func register_checkpoint_body(body: Node2D, index: int, override_position: Vector2 = Vector2.INF) -> void:
	if index < 0 or index >= CHECKPOINTS.size():
		return
	if override_position != Vector2.INF:
		checkpoint_overrides[index] = {
			"horse": override_position + Vector2(-35.0, 0.0),
			"cow": override_position + Vector2(35.0, 0.0),
		}
	if body.is_in_group("horse"):
		overlaps[index]["horse"] = true
	elif body.is_in_group("cow"):
		overlaps[index]["cow"] = true
	else:
		return
	if activated_indices.has(index) and index <= active_checkpoint:
		return
	if overlaps[index]["horse"] and overlaps[index]["cow"]:
		if index > active_checkpoint or not activated_indices.has(index):
			_activate_checkpoint(index)
	else:
		checkpoint_waiting.emit(String(CHECKPOINTS[index]["name"]), "牛" if overlaps[index]["horse"] else "马")


func rescue_player(player: PlayerBase, fixed_position: Vector2 = Vector2.INF) -> void:
	if player == null or rescue_locks.has(player.get_instance_id()):
		return
	rescue_locks[player.get_instance_id()] = true
	var role := &"horse" if player.is_in_group("horse") else &"cow"
	_log("player_fell", {"role": String(role), "checkpoint": active_checkpoint})
	player.visible = false
	await get_tree().create_timer(0.12, false, true, true).timeout
	var safe_position := fixed_position
	if safe_position == Vector2.INF:
		var safe_positions := _get_safe_positions(active_checkpoint)
		safe_position = safe_positions["horse"] as Vector2 if role == &"horse" else safe_positions["cow"] as Vector2
	player.reset_to_position(safe_position)
	player.visible = true
	rescue_locks.erase(player.get_instance_id())
	player_rescued.emit(role, active_checkpoint)
	_log("player_respawned", {"role": String(role), "checkpoint": active_checkpoint})


func restore_checkpoint() -> bool:
	if snapshot.is_empty() or horse == null or cow == null:
		return false
	for path_value: Variant in snapshot.get("objects", {}).keys():
		var object := level.get_node_or_null(NodePath(String(path_value)))
		if object != null and object.has_method("restore_checkpoint_state"):
			object.call("restore_checkpoint_state", snapshot["objects"][path_value])
	horse.reset_to_position(snapshot["horse_position"] as Vector2)
	cow.reset_to_position(snapshot["cow_position"] as Vector2)
	if horse.has_method("restore_checkpoint_state"):
		horse.call("restore_checkpoint_state", snapshot.get("horse_state", {}))
	if cow.has_method("restore_checkpoint_state"):
		cow.call("restore_checkpoint_state", snapshot.get("cow_state", {}))
	if game_manager != null:
		game_manager.restore_countdown_snapshot(float(snapshot.get("elapsed_seconds", 0.0)))
	get_tree().paused = false
	checkpoint_restored.emit(active_checkpoint)
	_log("checkpoint_retry", {"checkpoint": active_checkpoint})
	return true


func get_active_checkpoint_index() -> int:
	return active_checkpoint


func get_active_checkpoint_name() -> String:
	return String(CHECKPOINTS[active_checkpoint]["name"])


func _activate_checkpoint(index: int, silent: bool = false) -> void:
	active_checkpoint = index
	var definition: Dictionary = CHECKPOINTS[index]
	var safe_positions := _get_safe_positions(index)
	activated_indices[index] = true
	if horse != null:
		horse.set_spawn_position(safe_positions["horse"] as Vector2)
	if cow != null:
		cow.set_spawn_position(safe_positions["cow"] as Vector2)
	_capture_snapshot()
	if not silent:
		checkpoint_activated.emit(index, String(definition["name"]))
		_play_checkpoint_feedback()
		_log("checkpoint_activated", {"checkpoint": index, "name": String(definition["name"])})


func _capture_snapshot() -> void:
	if horse == null or cow == null:
		return
	var object_states: Dictionary = {}
	for object: Node in get_tree().get_nodes_in_group("checkpoint_stateful"):
		if not level.is_ancestor_of(object) or not object.has_method("capture_checkpoint_state"):
			continue
		object_states[String(level.get_path_to(object))] = object.call("capture_checkpoint_state")
	var definition: Dictionary = CHECKPOINTS[active_checkpoint]
	var safe_positions := _get_safe_positions(active_checkpoint)
	snapshot = {
		"checkpoint": active_checkpoint,
		"horse_position": safe_positions["horse"],
		"cow_position": safe_positions["cow"],
		"elapsed_seconds": game_manager.elapsed_countdown_seconds if game_manager != null else 0.0,
		"objects": object_states,
		"horse_state": horse.call("capture_checkpoint_state") if horse.has_method("capture_checkpoint_state") else {},
		"cow_state": cow.call("capture_checkpoint_state") if cow.has_method("capture_checkpoint_state") else {},
	}


func _get_safe_positions(index: int) -> Dictionary:
	if checkpoint_overrides.has(index):
		return checkpoint_overrides[index] as Dictionary
	var definition: Dictionary = CHECKPOINTS[index]
	return {"horse": definition["horse"], "cow": definition["cow"]}


func _play_checkpoint_feedback() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null:
		audio_manager.call("play_sfx", &"ui_checkpoint")
	var effect_manager := get_node_or_null("/root/EffectManager")
	if effect_manager != null and horse != null and cow != null:
		effect_manager.call("play_effect", (horse.global_position + cow.global_position) * 0.5, &"impact", Color("8ce58b"), 0.45)


func _log(event_name: String, data: Dictionary) -> void:
	var logger := get_node_or_null("/root/PlaytestLogger")
	if logger != null and logger.has_method("log_event"):
		logger.call("log_event", event_name, data)
