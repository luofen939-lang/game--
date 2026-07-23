class_name TutorialData
extends Resource

## 单条教学的数据资源；关卡只放触发器，不硬编码教学文案。

enum TargetPlayer { BOTH, HORSE, COW }
enum DisplayPosition { TOP, CENTER, BOTTOM }

@export var tutorial_id: StringName
@export var title := ""
@export_multiline var description := ""
@export var target_player := TargetPlayer.BOTH
@export var input_action: StringName
@export var secondary_input_action: StringName
@export var trigger_rect := Rect2()
@export var completion_event: StringName
@export var prerequisite_id: StringName
@export var display_position := DisplayPosition.BOTTOM
@export var only_once := true
@export_range(0.0, 30.0, 0.5) var repeat_after_seconds := 8.0
