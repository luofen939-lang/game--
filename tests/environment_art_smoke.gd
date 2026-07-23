extends SceneTree

## Level01 环境分层、碰撞隔离、对齐和节点稳定性测试。

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := packed_scene.instantiate()
	root.add_child(main)
	current_scene = main
	await _wait_frames(6)
	await physics_frame

	var level := main.get_node("Level01")
	var environment := level.get_node("EnvironmentArt") as EnvironmentController
	_assert(environment != null, "Level01 已实例化 EnvironmentArt")
	_assert(environment.get_node_or_null("SkyLayer") != null, "天空层存在")
	_assert(environment.get_node_or_null("FarBackground") is Parallax2D, "远景使用 Parallax2D")
	_assert(environment.get_node_or_null("MidBackground") is Parallax2D, "中景使用 Parallax2D")
	_assert(environment.get_node_or_null("Foreground") is Parallax2D, "近景使用 Parallax2D")
	_assert(environment.far_background.scroll_scale.is_equal_approx(Vector2(0.16, 0.08)), "远景视差参数正确")
	_assert(environment.mid_background.scroll_scale.is_equal_approx(Vector2(0.42, 0.18)), "中景视差参数正确")
	_assert(environment.foreground.scroll_scale.is_equal_approx(Vector2(0.82, 0.5)), "近景视差参数正确")
	var ground_art := environment.get_node("GroundVisuals") as EnvironmentArtLayer
	var water_gaps: Array = ground_art.call("_get_water_gaps")
	_assert(water_gaps.size() == 7, "所有无承托的主要底部区域都已标记为危险水面")
	_assert((water_gaps[0] as Rect2).is_equal_approx(Rect2(1120.0, 560.0, 580.0, 300.0)), "老城区高台下方已改为水坑")

	var decoration := environment.get_node("GameplayDecoration")
	for module_name in ["ResidentialSet", "AlleySet", "ConstructionSet", "CommercialSet", "SubwaySet", "CompanySet"]:
		_assert(decoration.get_node_or_null(module_name) != null, "分区美术模块存在：%s" % module_name)
	var collision_art_nodes := environment.find_children("*", "CollisionObject2D", true, false)
	_assert(collision_art_nodes.is_empty(), "环境美术层没有额外碰撞节点")

	# 关键玩法碰撞的位置和尺寸仍与原关卡一致。
	var residential_ground := level.get_node("Geometry/01_ResidentialStreet/ResidentialGround") as StaticBody2D
	var residential_shape := _find_rectangle_shape(residential_ground)
	_assert(residential_ground.position.is_equal_approx(Vector2(350.0, 610.0)), "住宅区地面位置未改")
	_assert(residential_shape.size.is_equal_approx(Vector2(700.0, 100.0)), "住宅区地面碰撞尺寸未改")
	var pit_island := level.get_node("Geometry/03_ConstructionRoad/Pit1Island") as StaticBody2D
	_assert(pit_island.position.is_equal_approx(Vector2(2200.0, 610.0)), "施工坑落点位置未改")
	var cargo := level.get_node("Geometry/04_CommercialStreet/CargoElevator") as AnimatableBody2D
	var cargo_shape := _find_rectangle_shape(cargo)
	_assert(cargo_shape.size.is_equal_approx(Vector2(160.0, 24.0)), "货梯视觉升级未改碰撞尺寸")
	_assert(cargo.get_node_or_null("InteractivePlatformFill") != null, "货梯已接入可互动视觉")
	var truck := level.get_node("Geometry/04_CommercialStreet/TrafficTruck") as CharacterBody2D
	_assert(truck.get_node_or_null("TruckWindow") != null and truck.get_node_or_null("InteractiveBadge") != null, "可推货车已接入模块化外观")
	var bridge := level.get_node("Geometry/06_CompanyCampus/BridgeBlock") as CharacterBody2D
	_assert(bridge.get_node_or_null("CrateTop") != null, "终点搭桥方块已接入明确顶边")

	# 调试开关不会影响 Geometry 或玩家。
	environment.set_environment_enabled(false)
	_assert(not environment.visible and residential_ground.is_inside_tree(), "环境可单独关闭且不删除碰撞")
	environment.set_environment_enabled(true)
	_assert(environment.visible, "环境可恢复显示")

	# 低频动画不持续生成节点。
	var node_count_before := _count_nodes(environment)
	await _wait_frames(90)
	_assert(_count_nodes(environment) == node_count_before, "环境动画节点数保持稳定")

	for resource_path in [
		"res://assets/environment/sky/morning_sun.svg",
		"res://assets/environment/props/street_lamp.svg",
		"res://assets/environment/construction/traffic_cone.svg",
		"res://assets/environment/commercial/bus_stop.svg",
		"res://assets/environment/subway/metro_sign.svg",
		"res://assets/environment/company/company_sign.svg",
		"res://scenes/debug/EnvironmentArtPreview.tscn",
	]:
		_assert(ResourceLoader.exists(resource_path), "环境资源可加载：%s" % resource_path)
	_assert(ProjectSettings.get_setting("display/window/size/viewport_width") == 1280, "基础宽度仍为1280")
	_assert(ProjectSettings.get_setting("display/window/size/viewport_height") == 720, "基础高度仍为720")
	_assert(main.get_node("GameHUD") is CanvasLayer, "HUD仍位于独立 CanvasLayer")

	if failed:
		quit(1)
		return
	print("ENVIRONMENT_ART_SMOKE_OK")
	quit(0)


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total


func _find_rectangle_shape(node: Node) -> RectangleShape2D:
	for child in node.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).shape as RectangleShape2D
	return null


func _wait_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
		return
	failed = true
	push_error("FAIL: " + message)
