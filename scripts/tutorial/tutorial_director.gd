class_name TutorialDirector
extends Node2D

## 创建数据资源定义的触发区，并用现有技能信号判断真正完成。

signal tutorial_shown(data: TutorialData)
signal tutorial_hidden
signal tutorial_completed(tutorial_id: StringName)

const DATA_PATHS: PackedStringArray = [
	"res://assets/tutorials/01_movement.tres",
	"res://assets/tutorials/02_horn.tres",
	"res://assets/tutorials/03_rope_deploy.tres",
	"res://assets/tutorials/04_rope_climb.tres",
	"res://assets/tutorials/05_kick.tres",
	"res://assets/tutorials/06_charge.tres",
]

var triggers: Array[TutorialTrigger] = []
var current_data: TutorialData
var horse: Horse
var cow: Cow
var horse_jumped := false
var cow_jumped := false
var kick_hit_pending := false


func _ready() -> void:
	add_to_group("tutorial_director")
	_build_triggers()
	_bind_players.call_deferred()
	var service := _service()
	if service != null:
		service.enabled_changed.connect(_on_enabled_changed)
		service.progress_reset.connect(_on_progress_reset)


func _process(_delta: float) -> void:
	if kick_hit_pending and cow != null and cow.global_position.x >= 1980.0:
		kick_hit_pending = false
		_complete(&"kick")


func _build_triggers() -> void:
	for path: String in DATA_PATHS:
		var data := load(path) as TutorialData
		if data == null:
			continue
		var trigger := TutorialTrigger.new()
		trigger.setup(data)
		trigger.player_entered.connect(_on_trigger_entered)
		add_child(trigger)
		triggers.append(trigger)


func _bind_players() -> void:
	horse = get_tree().get_first_node_in_group("horse") as Horse
	cow = get_tree().get_first_node_in_group("cow") as Cow
	if horse == null or cow == null:
		return
	horse.jumped.connect(func() -> void: horse_jumped = true; _check_movement_complete())
	cow.jumped.connect(func() -> void: cow_jumped = true; _check_movement_complete())
	cow.horn_active.connect(func(hit: bool) -> void: if hit: _complete(&"horn"))
	horse.rope_deployed.connect(func() -> void: _complete(&"rope_deploy"))
	cow.rope_climb_finished.connect(func(reached: bool) -> void: if reached: _complete(&"rope_climb"))
	horse.kick_active.connect(_on_kick_active)
	cow.charge_impact.connect(func(hit: bool) -> void: if hit: _complete(&"charge"))


func _on_trigger_entered(trigger: TutorialTrigger, _body: Node2D) -> void:
	_try_show(trigger.tutorial_data)


func _try_show(data: TutorialData) -> void:
	var service := _service()
	if service == null or not service.is_enabled():
		return
	if data.only_once and service.is_completed(data.tutorial_id):
		return
	if not data.prerequisite_id.is_empty() and not service.is_completed(data.prerequisite_id):
		return
	if current_data != null and current_data.tutorial_id == data.tutorial_id:
		return
	current_data = data
	tutorial_shown.emit(data)
	_log_tutorial("tutorial_shown", data.tutorial_id)


func _complete(tutorial_id: StringName) -> void:
	var service := _service()
	if service == null or service.is_completed(tutorial_id):
		return
	service.mark_completed(tutorial_id)
	tutorial_completed.emit(tutorial_id)
	_log_tutorial("tutorial_completed", tutorial_id)
	if current_data != null and current_data.tutorial_id == tutorial_id:
		current_data = null
		tutorial_hidden.emit()
	# 同一区域的下一阶段（如放绳→爬绳）无需玩家重新进出触发区。
	for trigger: TutorialTrigger in triggers:
		if trigger.has_player_inside():
			_try_show(trigger.tutorial_data)


func _check_movement_complete() -> void:
	if horse_jumped and cow_jumped:
		_complete(&"movement")


func _on_kick_active(hit: bool) -> void:
	if hit:
		kick_hit_pending = true


func _on_enabled_changed(enabled: bool) -> void:
	if not enabled and current_data != null:
		current_data = null
		tutorial_hidden.emit()


func _on_progress_reset() -> void:
	current_data = null
	tutorial_hidden.emit()


func _service() -> TutorialServiceManager:
	return get_node_or_null("/root/TutorialService") as TutorialServiceManager


func _log_tutorial(event_name: String, tutorial_id: StringName) -> void:
	var logger := get_node_or_null("/root/PlaytestLogger")
	if logger != null and logger.has_method("log_event"):
		logger.call("log_event", event_name, {"tutorial_id": String(tutorial_id)})
