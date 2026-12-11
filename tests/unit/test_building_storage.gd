extends GutTest
## Unit tests for #148 — per-building input/output storage buffers and the
## auto-haul stand-in that substitutes for worker transport until #133.

var _pm:   ProductionManager
var _grid: BuildingGrid
var _saved_imports: bool

func before_each() -> void:
	ResourceInventory.clear()
	TradePolicy.clear()
	ShortageTracker.clear()
	BuildingStorage.clear()
	BuildingStorage.auto_haul_enabled = true
	_saved_imports = GameState.imports_enabled
	GameState.imports_enabled = false
	_grid = BuildingGrid.new()
	_pm   = ProductionManager.new()
	_pm._grid = _grid
	add_child_autofree(_grid)
	add_child_autofree(_pm)

func after_each() -> void:
	GameState.imports_enabled = _saved_imports
	BuildingStorage.auto_haul_enabled = true
	BuildingStorage.clear()
	ResourceInventory.clear()
	ShortageTracker.clear()

func _bld(id: String) -> BuildingData:
	return DataRegistry.get_building(id) as BuildingData

func _place(id: String, x: int = 0) -> String:
	var data := _bld(id)
	return _grid.reserve(Vector2i(x, 0), data.footprint, id, data.category)

# ── Data ──────────────────────────────────────────────────────────────────────

func test_defaults_are_unlimited() -> void:
	var d := BuildingData.new()
	assert_eq(d.max_input_storage, 0)
	assert_eq(d.max_output_storage, 0)

func test_issue_values_applied() -> void:
	assert_eq(_bld("farm_t1").max_output_storage, 20)
	assert_eq(_bld("farm_t3").max_output_storage, 100)
	assert_eq(_bld("smelter_t1").max_input_storage, 20)
	assert_eq(_bld("smelter_t1").max_output_storage, 10)
	assert_eq(_bld("brewery_t1").max_input_storage, 15)
	assert_eq(_bld("bakery_t1").max_output_storage, 16)
	assert_eq(_bld("clinic_t1").max_input_storage, 12)

func test_every_buffer_fits_one_day() -> void:
	## A buffer smaller than a day's production or consumption would stall forever.
	for bid in DataRegistry.get_all_building_ids():
		var d := _bld(bid)
		if d.max_output_storage > 0:
			for r in d.produces.keys():
				assert_true(d.max_output_storage >= int(d.produces[r]),
					"%s output buffer < daily %s" % [d.id, r])
		if d.max_input_storage > 0:
			for r in d.consumes.keys():
				assert_true(d.max_input_storage >= int(d.consumes[r]),
					"%s input buffer < daily %s" % [d.id, r])

# ── BuildingStorage API ───────────────────────────────────────────────────────

func test_deliver_input_respects_cap() -> void:
	var d := _bld("brewery_t1")
	assert_eq(BuildingStorage.deliver_input("b1", d, "grain", 40), d.max_input_storage)
	assert_eq(BuildingStorage.get_input("b1", "grain"), d.max_input_storage)
	assert_eq(BuildingStorage.deliver_input("b1", d, "grain", 5), 0)

func test_store_and_take_output() -> void:
	var d := _bld("farm_t1")
	assert_eq(BuildingStorage.store_output("f1", d, "grain", 25), 20)
	assert_eq(BuildingStorage.take_output("f1", "grain", 8), 8)
	assert_eq(BuildingStorage.get_output("f1", "grain"), 12)

func test_unbuffered_building_accepts_nothing() -> void:
	var d := _bld("farm_t1")
	assert_eq(BuildingStorage.deliver_input("f1", d, "grain", 5), 0, "Farm has no input buffer")

func test_flush_returns_goods_to_stockpile() -> void:
	var d := _bld("brewery_t1")
	BuildingStorage.deliver_input("b1", d, "grain", 10)
	BuildingStorage.store_output("b1", d, "ale", 6)
	BuildingStorage.flush_to_stockpile("b1")
	assert_eq(ResourceInventory.get_amount("grain"), 10)
	assert_eq(ResourceInventory.get_amount("ale"), 6)
	assert_eq(BuildingStorage.get_input("b1", "grain"), 0)

func test_demolish_flushes_buffers() -> void:
	BuildingStorage.store_output("f1", _bld("farm_t1"), "grain", 7)
	EventBus.building_demolished.emit("f1")
	assert_eq(ResourceInventory.get_amount("grain"), 7)

func test_save_round_trip() -> void:
	BuildingStorage.deliver_input("b1", _bld("brewery_t1"), "grain", 9)
	var saved := BuildingStorage.get_save_data()
	BuildingStorage.clear()
	BuildingStorage.restore_from_save(saved)
	assert_eq(BuildingStorage.get_input("b1", "grain"), 9)

# ── Production with auto-haul stand-in ────────────────────────────────────────

func test_auto_haul_keeps_town_stockpile_behaviour() -> void:
	## With the stand-in on, buffered buildings behave like before #148:
	## Farm +10, Brewery −3, Bakery −4 → grain +3/day in the town stockpile.
	_place("farm_t1", 0)
	_place("brewery_t1", 10)
	_place("bakery_t1", 20)
	_pm._on_day_started(1)
	_pm._on_day_started(2)
	assert_eq(ResourceInventory.get_amount("grain"), 6)
	assert_eq(ResourceInventory.get_amount("ale"), 12)
	assert_eq(ResourceInventory.get_amount("bread"), 16)

func test_auto_haul_fetches_only_one_day_of_inputs() -> void:
	var iid := _place("brewery_t1")
	ResourceInventory.add_resource("grain", 100)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 97, "Only today's 3 grain leaves the stockpile")
	assert_eq(BuildingStorage.get_input(iid, "grain"), 0)

func test_buffered_input_used_before_stockpile() -> void:
	var iid := _place("brewery_t1")
	BuildingStorage.deliver_input(iid, _bld("brewery_t1"), "grain", 3)
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 10, "Buffered grain covers the day")
	assert_eq(ResourceInventory.get_amount("ale"), 6)

# ── Without auto-haul (worker era, #133) ──────────────────────────────────────

func test_output_accumulates_in_buffer_without_haul() -> void:
	BuildingStorage.auto_haul_enabled = false
	var iid := _place("farm_t1")
	_pm._on_day_started(1)
	assert_eq(BuildingStorage.get_output(iid, "grain"), 10)
	assert_eq(ResourceInventory.get_amount("grain"), 0)

func test_output_full_halts_production() -> void:
	BuildingStorage.auto_haul_enabled = false
	var iid := _place("farm_t1")
	_pm._on_day_started(1)
	_pm._on_day_started(2)
	assert_eq(BuildingStorage.get_output(iid, "grain"), 20)
	watch_signals(EventBus)
	_pm._on_day_started(3)
	assert_eq(BuildingStorage.get_output(iid, "grain"), 20, "No room → no production")
	assert_signal_emitted(EventBus, "production_output_full")
	assert_signal_not_emitted(EventBus, "production_halted")
	assert_false(ShortageTracker.is_in_shortage(iid), "Output full is not a shortage")

func test_output_full_does_not_consume_inputs() -> void:
	BuildingStorage.auto_haul_enabled = false
	var d := _bld("brewery_t1")
	var iid := _place("brewery_t1")
	BuildingStorage.store_output(iid, d, "ale", d.max_output_storage)
	BuildingStorage.deliver_input(iid, d, "grain", 10)
	_pm._on_day_started(1)
	assert_eq(BuildingStorage.get_input(iid, "grain"), 10)

func test_pickup_frees_space_and_resumes() -> void:
	BuildingStorage.auto_haul_enabled = false
	var iid := _place("farm_t1")
	_pm._on_day_started(1)
	_pm._on_day_started(2)
	BuildingStorage.take_output(iid, "grain", 20)  # a worker carries it away
	_pm._on_day_started(3)
	assert_eq(BuildingStorage.get_output(iid, "grain"), 10)

func test_empty_input_buffer_halts_without_haul() -> void:
	BuildingStorage.auto_haul_enabled = false
	var iid := _place("brewery_t1")
	ResourceInventory.add_resource("grain", 50)  # in town, but nobody delivers it
	watch_signals(EventBus)
	_pm._on_day_started(1)
	assert_signal_emitted(EventBus, "production_halted")
	assert_eq(ResourceInventory.get_amount("grain"), 50)

func test_delivered_inputs_are_consumed_without_haul() -> void:
	BuildingStorage.auto_haul_enabled = false
	var d := _bld("brewery_t1")
	var iid := _place("brewery_t1")
	BuildingStorage.deliver_input(iid, d, "grain", 9)
	_pm._on_day_started(1)
	assert_eq(BuildingStorage.get_input(iid, "grain"), 6)
	assert_eq(BuildingStorage.get_output(iid, "ale"), 6)

func test_consumer_only_clinic_uses_buffer() -> void:
	BuildingStorage.auto_haul_enabled = false
	var d := _bld("clinic_t1")
	var iid := _place("clinic_t1")
	BuildingStorage.deliver_input(iid, d, "herbs", 12)
	_pm._on_day_started(1)
	assert_eq(BuildingStorage.get_input(iid, "herbs"), 12 - int(d.consumes["herbs"]))
