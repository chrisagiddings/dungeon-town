extends GutTest
## Road painting and building placement must never be active together (#235).

var _building: BuildingPlacer
var _road: RoadPlacer
var _data: BuildingData

func before_each() -> void:
	var town := Node2D.new()
	add_child_autofree(town)
	for node: Node in [TerrainGrid.new(), BuildingGrid.new(), RoadGrid.new()]:
		town.add_child(node)
	town.get_child(0).name = "TerrainGrid"
	town.get_child(1).name = "BuildingGrid"
	town.get_child(2).name = "RoadGrid"
	_building = BuildingPlacer.new()
	_road = RoadPlacer.new()
	town.add_child(_building)
	town.add_child(_road)
	await wait_process_frames(2)
	_data = BuildingData.new()
	_data.id = "test_building"
	_data.display_name = "Test Building"
	_data.footprint = Vector2i(2, 2)

func test_starting_building_placement_turns_road_mode_off() -> void:
	_road.enter_road_mode()
	_building.enter_placement_mode(_data)
	assert_true(_building.is_placing())
	assert_false(_road.is_road_mode())

func test_starting_road_mode_cancels_building_placement() -> void:
	_building.enter_placement_mode(_data)
	_road.enter_road_mode()
	assert_true(_road.is_road_mode())
	assert_false(_building.is_placing())

func test_switching_back_and_forth_keeps_one_mode() -> void:
	for i in 3:
		_road.enter_road_mode()
		assert_false(_building.is_placing() and _road.is_road_mode())
		_building.enter_placement_mode(_data)
		assert_false(_building.is_placing() and _road.is_road_mode())

func test_cancel_is_announced_so_buttons_reset() -> void:
	watch_signals(EventBus)
	_building.enter_placement_mode(_data)
	_road.enter_road_mode()
	assert_signal_emitted(EventBus, "building_placement_cancelled")
	_building.enter_placement_mode(_data)
	assert_signal_emitted(EventBus, "road_mode_exited")

func test_road_mode_alone_does_not_cancel_anything() -> void:
	watch_signals(EventBus)
	_road.enter_road_mode()
	assert_signal_not_emitted(EventBus, "building_placement_cancelled")

func test_building_placement_alone_does_not_exit_road_mode() -> void:
	watch_signals(EventBus)
	_building.enter_placement_mode(_data)
	assert_signal_not_emitted(EventBus, "road_mode_exited")
