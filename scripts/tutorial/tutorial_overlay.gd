class_name TutorialOverlay
extends PanelContainer

@onready var player_label: Label = %PlayerLabel
@onready var title_label: Label = %TutorialTitle
@onready var description_label: Label = %TutorialDescription
@onready var key_label: Label = %KeyLabel

var current_data: TutorialData


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var service := _service()
	if service != null:
		service.input_family_changed.connect(_on_input_family_changed)


func bind_director(director: TutorialDirector) -> void:
	if not director.tutorial_shown.is_connected(show_tutorial):
		director.tutorial_shown.connect(show_tutorial)
	if not director.tutorial_hidden.is_connected(hide_tutorial):
		director.tutorial_hidden.connect(hide_tutorial)


func show_tutorial(data: TutorialData) -> void:
	current_data = data
	player_label.text = _player_text(data.target_player)
	title_label.text = data.title
	description_label.text = data.description
	_update_key_label()
	visible = true
	modulate.a = 0.0
	position.y += 10.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.16)
	tween.tween_property(self, "position:y", position.y - 10.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_tutorial() -> void:
	current_data = null
	visible = false


func _update_key_label() -> void:
	if current_data == null:
		return
	var player_index := 2 if current_data.target_player == TutorialData.TargetPlayer.COW else 1
	var service := _service()
	if service == null:
		key_label.text = String(current_data.input_action)
	elif current_data.target_player == TutorialData.TargetPlayer.BOTH and not current_data.secondary_input_action.is_empty():
		key_label.text = "马 %s · 牛 %s" % [
			service.get_action_label(current_data.input_action, 1),
			service.get_action_label(current_data.secondary_input_action, 2),
		]
	else:
		key_label.text = service.get_action_label(current_data.input_action, player_index)


func _on_input_family_changed(_player_index: int, _family: StringName) -> void:
	_update_key_label()


func _player_text(target: TutorialData.TargetPlayer) -> String:
	match target:
		TutorialData.TargetPlayer.HORSE:
			return "玩家1 · 马"
		TutorialData.TargetPlayer.COW:
			return "玩家2 · 牛"
	return "双人合作"


func _service() -> TutorialServiceManager:
	return get_node_or_null("/root/TutorialService") as TutorialServiceManager
