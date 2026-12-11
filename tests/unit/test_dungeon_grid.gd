extends GutTest
## Tests for DungeonFloor (layout + room state) and DungeonGridView (TileMapLayer
## cross-section rendering). Issue #40.

# ── DungeonFloor layout ──────────────────────────────────────────────────────

func test_floor_starts_with_entry_and_ends_with_boss() -> void:
	var f := DungeonFloor.generate(1, 123)
	assert_eq(f.get_room_type(0), DungeonFloor.RoomType.ENTRY)
	assert_eq(f.get_room_type(f.get_room_count() - 1), DungeonFloor.RoomType.BOSS)

func test_rest_alcove_sits_before_boss() -> void:
	var f := DungeonFloor.generate(1, 99)
	assert_eq(f.get_room_type(f.get_room_count() - 2), DungeonFloor.RoomType.REST)

func test_room_count_matches_pool() -> void:
	var f := DungeonFloor.generate(1, 1)
	assert_eq(f.get_room_count(), DungeonFloor.MIDDLE_ROOM_POOL.size() + 3)

func test_same_seed_same_layout() -> void:
	var a := DungeonFloor.generate(1, 4242)
	var b := DungeonFloor.generate(1, 4242)
	for i in range(a.get_room_count()):
		assert_eq(a.get_room_type(i), b.get_room_type(i))

func test_middle_rooms_are_shuffled_across_seeds() -> void:
	var orders: Dictionary = {}
	for s in range(20):
		var f := DungeonFloor.generate(1, s)
		var key: String = ""
		for i in range(f.get_room_count()):
			key += str(f.get_room_type(i))
		orders[key] = true
	assert_gt(orders.size(), 1, "Different seeds should give different middle orders")

func test_middle_contains_every_pool_room() -> void:
	var f := DungeonFloor.generate(1, 7)
	var counts: Dictionary = {}
	for i in range(1, f.get_room_count() - 2):
		var t: int = f.get_room_type(i)
		counts[t] = int(counts.get(t, 0)) + 1
	assert_eq(int(counts.get(DungeonFloor.RoomType.COMBAT, 0)), 2)
	assert_eq(int(counts.get(DungeonFloor.RoomType.ELITE, 0)), 1)
	assert_eq(int(counts.get(DungeonFloor.RoomType.TREASURE, 0)), 1)

func test_rooms_start_unexplored() -> void:
	var f := DungeonFloor.generate(1, 5)
	for i in range(f.get_room_count()):
		assert_eq(f.get_room_state(i), DungeonFloor.RoomState.UNEXPLORED)

func test_connections_link_neighbours() -> void:
	var f := DungeonFloor.generate(1, 5)
	assert_eq(f.get_connections(0), [1] as Array[int])
	assert_eq(f.get_connections(2), [1, 3] as Array[int])
	var last: int = f.get_room_count() - 1
	assert_eq(f.get_connections(last), [last - 1] as Array[int])

func test_set_room_state_emits_signal() -> void:
	var f := DungeonFloor.generate(1, 5)
	watch_signals(f)
	f.set_room_state(2, DungeonFloor.RoomState.ACTIVE)
	assert_signal_emitted_with_parameters(f, "room_state_changed", [2, DungeonFloor.RoomState.ACTIVE])

func test_set_same_state_does_not_emit() -> void:
	var f := DungeonFloor.generate(1, 5)
	watch_signals(f)
	f.set_room_state(2, DungeonFloor.RoomState.UNEXPLORED)
	assert_signal_not_emitted(f, "room_state_changed")

func test_out_of_range_room_is_ignored() -> void:
	var f := DungeonFloor.generate(1, 5)
	f.set_room_state(99, DungeonFloor.RoomState.ACTIVE)
	assert_eq(f.get_room(99), {})

func test_is_cleared_only_when_all_rooms_cleared() -> void:
	var f := DungeonFloor.generate(1, 5)
	assert_false(f.is_cleared())
	for i in range(f.get_room_count()):
		f.set_room_state(i, DungeonFloor.RoomState.CLEARED)
	assert_true(f.is_cleared())

func test_reset_states() -> void:
	var f := DungeonFloor.generate(1, 5)
	f.set_room_state(0, DungeonFloor.RoomState.CLEARED)
	f.reset_states()
	assert_eq(f.get_room_state(0), DungeonFloor.RoomState.UNEXPLORED)

# ── DungeonGridView ──────────────────────────────────────────────────────────

func _make_view(floor_count: int = 2) -> Array:
	var floors: Array[DungeonFloor] = []
	for i in range(floor_count):
		floors.append(DungeonFloor.generate(i + 1, 100 + i))
	var view := DungeonGridView.new()
	add_child_autofree(view)
	view.set_floors(floors)
	return [view, floors]

func test_view_uses_tilemaplayer() -> void:
	var view: DungeonGridView = _make_view()[0]
	assert_true(view.get_tile_layer() is TileMapLayer)
	assert_not_null(view.get_tile_layer().tile_set)

func test_room_tiles_use_type_and_state_atlas_coords() -> void:
	var pair := _make_view()
	var view: DungeonGridView = pair[0]
	var floors: Array[DungeonFloor] = pair[1]
	var r := view.get_room_tile_rect(0, 0)
	var coords := view.get_tile_layer().get_cell_atlas_coords(r.position)
	assert_eq(coords, DungeonGridView.atlas_coords_for(floors[0].get_room_type(0),
		DungeonFloor.RoomState.UNEXPLORED))

func test_room_state_change_repaints_tiles() -> void:
	var pair := _make_view()
	var view: DungeonGridView = pair[0]
	var floors: Array[DungeonFloor] = pair[1]
	floors[0].set_room_state(1, DungeonFloor.RoomState.ACTIVE)
	var r := view.get_room_tile_rect(0, 1)
	var center := r.position + r.size / 2
	assert_eq(view.get_tile_layer().get_cell_atlas_coords(center),
		DungeonGridView.atlas_coords_for(floors[0].get_room_type(1), DungeonFloor.RoomState.ACTIVE))
	floors[0].set_room_state(1, DungeonFloor.RoomState.CLEARED)
	assert_eq(view.get_tile_layer().get_cell_atlas_coords(center),
		DungeonGridView.atlas_coords_for(floors[0].get_room_type(1), DungeonFloor.RoomState.CLEARED))

func test_room_state_on_second_floor_repaints_that_floor() -> void:
	var pair := _make_view()
	var view: DungeonGridView = pair[0]
	var floors: Array[DungeonFloor] = pair[1]
	floors[1].set_room_state(0, DungeonFloor.RoomState.ACTIVE)
	var r := view.get_room_tile_rect(1, 0)
	assert_eq(view.get_tile_layer().get_cell_atlas_coords(r.position),
		DungeonGridView.atlas_coords_for(floors[1].get_room_type(0), DungeonFloor.RoomState.ACTIVE))

func test_door_tiles_between_rooms() -> void:
	var view: DungeonGridView = _make_view()[0]
	var r := view.get_room_tile_rect(0, 1)
	# Wall column just left of room 1, at the room's bottom row = door
	var door_cell := Vector2i(r.position.x - 1, r.end.y - 1)
	assert_eq(view.get_tile_layer().get_cell_atlas_coords(door_cell), DungeonGridView.DOOR_TILE)
	# Same column at the top row = solid wall
	var wall_cell := Vector2i(r.position.x - 1, r.position.y)
	assert_eq(view.get_tile_layer().get_cell_atlas_coords(wall_cell), DungeonGridView.WALL_TILE)

func test_outer_walls_have_no_door() -> void:
	var view: DungeonGridView = _make_view()[0]
	var r := view.get_room_tile_rect(0, 0)
	assert_eq(view.get_tile_layer().get_cell_atlas_coords(Vector2i(r.position.x - 1, r.end.y - 1)),
		DungeonGridView.WALL_TILE)

func test_floors_do_not_overlap_and_have_separator() -> void:
	var view: DungeonGridView = _make_view(3)[0]
	var a := view.get_room_rect(0, 0)
	var b := view.get_room_rect(1, 0)
	assert_gt(b.position.y, a.end.y, "Floor 2 should sit below floor 1")
	var separators: int = 0
	for c in view.get_children():
		if c is Line2D:
			separators += 1
	assert_eq(separators, 2, "One separator line between each pair of floors")

func test_unexplored_label_hidden_then_revealed() -> void:
	var pair := _make_view()
	var view: DungeonGridView = pair[0]
	var floors: Array[DungeonFloor] = pair[1]
	assert_eq(view.get_label_text(0, 0), "?")
	floors[0].set_room_state(0, DungeonFloor.RoomState.ACTIVE)
	assert_eq(view.get_label_text(0, 0), "Entry Chamber")

func test_bounds_cover_all_rooms() -> void:
	var view: DungeonGridView = _make_view(3)[0]
	var bounds := view.get_bounds()
	var last := view.get_room_rect(2, DungeonFloor.MIDDLE_ROOM_POOL.size() + 2)
	assert_true(bounds.encloses(last))

func test_state_shades_are_distinct() -> void:
	var base := Color(0.6, 0.3, 0.3)
	var dark := DungeonGridView.shade_for_state(base, DungeonFloor.RoomState.UNEXPLORED)
	var lit := DungeonGridView.shade_for_state(base, DungeonFloor.RoomState.ACTIVE)
	var dim := DungeonGridView.shade_for_state(base, DungeonFloor.RoomState.CLEARED)
	assert_lt(dark.get_luminance(), dim.get_luminance())
	assert_lt(dim.get_luminance(), lit.get_luminance())

# ── DungeonController ────────────────────────────────────────────────────────

func test_controller_generates_visible_floors() -> void:
	var c := DungeonController.new()
	add_child_autofree(c)
	assert_eq(c.floors.size(), DungeonController.VISIBLE_FLOORS)
	assert_eq(c.get_floor(1).depth, 1)
	assert_null(c.get_floor(0))
	assert_eq(c.grid_view.get_floor_count(), DungeonController.VISIBLE_FLOORS)
