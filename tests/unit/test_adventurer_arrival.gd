extends GutTest
## Unit tests for the adventurer arrival system (issue #28).

var _spawner: AdventurerSpawner
var _grid: BuildingGrid
var _saved_fame: int
var _saved_paused: bool
var _next_x: int = 0

func before_each() -> void:
	_saved_fame = GameState.fame_score
	_saved_paused = GameState.is_paused
	GameState.fame_score = GameState.STARTING_FAME
	GameState.is_paused = false
	_next_x = 0
	_grid = BuildingGrid.new()
	add_child_autofree(_grid)
	_spawner = AdventurerSpawner.new()
	add_child_autofree(_spawner)
	_spawner.setup(_grid, null, AdventurerGenerator.new(7))

func after_each() -> void:
	GameState.fame_score = _saved_fame
	GameState.is_paused = _saved_paused

func _place(data_id: String) -> String:
	var iid := _grid.reserve(Vector2i(_next_x, 0), Vector2i(1, 1), data_id, "hospitality")
	_next_x += 1
	return iid

# ── Rules ─────────────────────────────────────────────────────────────────────

func test_no_lodging_means_no_arrivals() -> void:
	assert_eq(_spawner.get_arrival_block_reason(), AdventurerSpawner.BLOCK_NO_LODGING)
	assert_eq(_spawner.try_arrival(), "")
	assert_eq(_spawner.get_active_count(), 0)

func test_arrival_with_lodging_and_fame() -> void:
	_place("lodging_t1")
	assert_true(_spawner.can_arrive())
	var id := _spawner.try_arrival()
	assert_ne(id, "")
	assert_eq(_spawner.get_active_count(), 1)
	assert_not_null(_spawner.get_adventurer(id))

func test_low_fame_blocks_arrivals() -> void:
	_place("lodging_t1")
	GameState.fame_score = AdventurerSpawner.MIN_FAME_FOR_ARRIVALS - 1
	assert_eq(_spawner.get_arrival_block_reason(), AdventurerSpawner.BLOCK_LOW_FAME)
	assert_eq(_spawner.try_arrival(), "")

func test_fame_at_threshold_allows_arrivals() -> void:
	_place("lodging_t1")
	GameState.fame_score = AdventurerSpawner.MIN_FAME_FOR_ARRIVALS
	assert_true(_spawner.can_arrive())

func test_beds_count_lodging_capacity() -> void:
	_place("lodging_t1")
	_place("lodging_t2")
	var expected: int = (DataRegistry.get_building("lodging_t1") as BuildingData).capacity \
		+ (DataRegistry.get_building("lodging_t2") as BuildingData).capacity
	assert_eq(_spawner.get_total_beds(), expected)

func test_non_lodging_buildings_give_no_beds() -> void:
	_place("tavern_t1")
	_place("party_lodge_t1")
	assert_eq(_spawner.get_total_beds(), 0)

func test_full_lodging_blocks_arrivals() -> void:
	_place("lodging_t1")
	var beds := _spawner.get_total_beds()
	for i in beds:
		_spawner.spawn_adventurer()
	assert_eq(_spawner.get_free_beds(), 0)
	assert_eq(_spawner.get_arrival_block_reason(), AdventurerSpawner.BLOCK_NO_LODGING)

func test_disabled_lodging_gives_no_beds() -> void:
	var iid := _place("lodging_t1")
	_grid.set_building_enabled(iid, false)
	assert_eq(_spawner.get_total_beds(), 0)

func test_lodging_under_construction_gives_no_beds() -> void:
	var iid := _place("lodging_t1")
	var manager := UpgradeManager.new()
	add_child_autofree(manager)
	manager.start_new_construction(iid, 3)
	_spawner.setup(_grid, manager)
	assert_eq(_spawner.get_total_beds(), 0)

func test_roster_cap_blocks_arrivals() -> void:
	_place("lodging_t4")
	for i in AdventurerSpawner.MAX_ADVENTURERS:
		_spawner.spawn_adventurer()
	assert_eq(_spawner.get_arrival_block_reason(), AdventurerSpawner.BLOCK_ROSTER_FULL)

# ── Cooldown ──────────────────────────────────────────────────────────────────

func test_arrival_starts_cooldown() -> void:
	_place("lodging_t2")
	_spawner.try_arrival()
	assert_eq(_spawner.get_arrival_block_reason(), AdventurerSpawner.BLOCK_COOLDOWN)
	assert_eq(_spawner.try_arrival(), "", "second arrival must wait for the cooldown")
	assert_almost_eq(_spawner.get_cooldown_remaining(), _spawner.get_cooldown_hours(), 0.001)

func test_cooldown_shrinks_with_fame() -> void:
	GameState.fame_score = 0
	var slow := _spawner.get_cooldown_hours()
	GameState.fame_score = 50
	var fast := _spawner.get_cooldown_hours()
	assert_eq(slow, AdventurerSpawner.BASE_COOLDOWN_HOURS)
	assert_lt(fast, slow)
	GameState.fame_score = 10000
	assert_eq(_spawner.get_cooldown_hours(), AdventurerSpawner.MIN_COOLDOWN_HOURS)

func test_advance_hours_arrives_after_cooldown() -> void:
	_place("lodging_t2")
	_spawner.try_arrival()
	var cd := _spawner.get_cooldown_remaining()
	_spawner.advance_hours(cd - 0.5)
	assert_eq(_spawner.get_active_count(), 1, "still cooling down")
	_spawner.advance_hours(0.5)
	assert_eq(_spawner.get_active_count(), 2, "arrives once the cooldown has elapsed")

func test_time_ticks_drive_arrivals() -> void:
	_place("lodging_t2")
	EventBus.time_tick.emit(6.5)
	assert_eq(_spawner.get_active_count(), 1, "first tick with no cooldown → arrival")
	var hour: float = 6.5
	var ticks: int = int(ceil(_spawner.get_cooldown_hours() / GameState.HOURS_PER_TICK))
	for i in ticks:
		hour = fmod(hour + GameState.HOURS_PER_TICK, 24.0)
		EventBus.time_tick.emit(hour)
	assert_eq(_spawner.get_active_count(), 2)

func test_paused_game_does_not_arrive() -> void:
	_place("lodging_t1")
	GameState.is_paused = true
	_spawner.advance_hours(1.0)
	assert_eq(_spawner.get_active_count(), 0)

# ── Class weighting from town buildings ───────────────────────────────────────

func test_active_building_ids_feed_class_weighting() -> void:
	_place("lodging_t4")
	_place("thieves_guild_t1")
	_place("guild_t1")
	assert_has(_spawner.get_active_building_ids(), "thieves_guild_t1")
	var rogues: int = 0
	for i in AdventurerSpawner.MAX_ADVENTURERS:
		var id := _spawner.spawn_adventurer()
		if _spawner.get_adventurer(id).class_id == "rogue":
			rogues += 1
	# rogue weight 5 of 12 classes' total 19 (+ warlock 3) → expect ~2.6 per 10; seed 7 is deterministic
	assert_gt(rogues, 0, "a rogue-friendly town should attract rogues")

# ── Notifications ─────────────────────────────────────────────────────────────

func test_arrival_emits_signals_and_toast() -> void:
	_place("lodging_t1")
	watch_signals(EventBus)
	var id := _spawner.try_arrival()
	assert_signal_emitted_with_parameters(EventBus, "adventurer_arrived", [id, _spawner.get_gate_tile()])
	assert_signal_emitted(EventBus, "adventurer_spawned")
	assert_signal_emitted(EventBus, "toast_requested")
	var toast: Array = get_signal_parameters(EventBus, "toast_requested")
	var a := _spawner.get_adventurer(id)
	assert_string_contains(toast[0], a.get_full_name())
	assert_string_contains(toast[0], a.get_class_data().display_name)
	assert_eq(toast[1], "arrival")

func test_arrival_writes_chronicle_entry() -> void:
	_place("lodging_t1")
	watch_signals(EventBus)
	var id := _spawner.try_arrival()
	var a := _spawner.get_adventurer(id)
	assert_eq(a.chronicle.size(), 1)
	assert_eq(a.chronicle[0]["category"], "arrival")
	assert_eq(a.chronicle[0]["day"], GameState.current_day)
	assert_eq(a.arrival_day, GameState.current_day)
	assert_signal_emitted_with_parameters(EventBus, "chronicle_entry_added", [id, a.chronicle[0]])

func test_gate_tile_on_south_edge() -> void:
	var gate := _spawner.get_gate_tile()
	assert_eq(gate.y, GameState.grid_size - 1)
	assert_eq(gate.x, GameState.grid_size / 2)

func test_toast_notifier_shows_and_caps_toasts() -> void:
	var toasts := ToastNotifier.new()
	add_child_autofree(toasts)
	for i in ToastNotifier.MAX_TOASTS + 2:
		EventBus.toast_requested.emit("Toast %d" % i, "arrival")
	assert_eq(toasts.get_toast_count(), ToastNotifier.MAX_TOASTS)

# ── Save / load ───────────────────────────────────────────────────────────────

func test_save_round_trip_keeps_profiles_and_cooldown() -> void:
	_place("lodging_t2")
	var id := _spawner.try_arrival()
	EventBus.adventurer_entered_dungeon.emit(id)
	var before := _spawner.get_adventurer(id).to_dict()
	var data = JSON.parse_string(JSON.stringify(_spawner.get_save_data()))

	var restored := AdventurerSpawner.new()
	add_child_autofree(restored)
	restored.setup(_grid)
	restored.restore_from_save(data)
	assert_eq(restored.get_active_count(), 1)
	assert_eq(restored.get_adventurer(id).to_dict(), before)
	assert_true(restored.get_adventurer(id).in_dungeon)
	assert_almost_eq(restored.get_cooldown_remaining(), _spawner.get_cooldown_remaining(), 0.001)
	assert_ne(restored.spawn_adventurer(), id, "next id continues after restore")

func test_restore_legacy_v1_save() -> void:
	_spawner.restore_from_save({"next_id": 3, "adventurers": {"adv_0001": false, "adv_0002": true}})
	assert_eq(_spawner.get_active_count(), 2)
	assert_eq(_spawner.get_idle_count(), 1)
	assert_ne(_spawner.get_adventurer("adv_0001").class_id, "", "legacy entries get a generated profile")
	assert_eq(_spawner.get_adventurer("adv_0002").id, "adv_0002")

func test_toast_stack_is_centred_on_screen() -> void:
	## Toasts used to sit half off the left edge of the window.
	var layer := CanvasLayer.new()
	add_child_autofree(layer)
	var toasts := ToastNotifier.new()
	layer.add_child(toasts)
	toasts.show_toast("A level 1 Sorcerer (Draconic Bloodline), arrived at the town gate.", "arrival")
	await wait_process_frames(2)
	var vp := toasts.get_viewport_rect()
	var r := toasts.get_global_rect()
	assert_gte(r.position.x, 0.0, "Left edge on screen")
	assert_lte(r.end.x, vp.size.x, "Right edge on screen")
	assert_almost_eq(r.get_center().x, vp.size.x / 2.0, 1.0, "Centred horizontally")
	assert_almost_eq(r.position.y, ToastNotifier.TOP_MARGIN, 1.0)
# ── Debug promotion (#244) ────────────────────────────────────────────────────

func test_promote_adventurer_walks_ranks_and_picks_subclass() -> void:
	var id := _spawner.spawn_adventurer()
	var a := _spawner.get_adventurer(id)
	assert_eq(a.rank, "F")
	for i in 4:  # F → E → D → C → B
		assert_true(_spawner.promote_adventurer(id))
	assert_eq(a.rank, "B")
	assert_eq(a.level, 20)
	assert_has(a.get_class_data().subclasses, a.subclass)
	var cats: Array = []
	for e in a.chronicle:
		cats.append(e["category"])
	assert_has(cats, "calling")
	assert_has(cats, "subclass")

func test_promote_stops_at_legendary_and_unknown_ids() -> void:
	var id := _spawner.spawn_adventurer()
	_spawner.get_adventurer(id).rank = "Legendary"
	assert_false(_spawner.promote_adventurer(id))
	assert_false(_spawner.promote_adventurer("nobody"))

func test_lowest_ranked_adventurer_and_description() -> void:
	var a_id := _spawner.spawn_adventurer()
	var b_id := _spawner.spawn_adventurer()
	_spawner.promote_adventurer(a_id)
	assert_eq(_spawner.get_lowest_ranked_adventurer(), b_id)
	var line := AdventurerSpawner.describe_calling(_spawner.get_adventurer(b_id))
	assert_string_contains(line, "(hidden)")
	assert_string_contains(line, "subclass none")
