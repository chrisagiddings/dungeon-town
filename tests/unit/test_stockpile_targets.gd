extends GutTest
## Unit tests for #160 — stockpile target quantities, production throttle,
## and proactive auto-import.

var _pm:   ProductionManager
var _grid: BuildingGrid
var _saved_gold:    int
var _saved_imports: bool

func before_each() -> void:
	ResourceInventory.clear()
	TradePolicy.clear()
	ShortageTracker.clear()
	ImportManager.clear_daily()
	_saved_gold    = EconomyState.gold
	_saved_imports = GameState.imports_enabled
	GameState.imports_enabled = true
	_grid = BuildingGrid.new()
	_pm   = ProductionManager.new()
	_pm._grid = _grid
	add_child_autofree(_grid)
	add_child_autofree(_pm)

func after_each() -> void:
	EconomyState.gold         = _saved_gold
	GameState.imports_enabled = _saved_imports
	TradePolicy.clear()
	ResourceInventory.clear()
	ShortageTracker.clear()
	ImportManager.clear_daily()

func _place(id: String, x: int) -> String:
	var data := DataRegistry.get_building(id) as BuildingData
	return _grid.reserve(Vector2i(x, 0), data.footprint, id, data.category)

# ── TradePolicy targets ───────────────────────────────────────────────────────

func test_no_target_by_default() -> void:
	assert_eq(TradePolicy.get_target("grain"), 0)
	assert_false(TradePolicy.has_target("grain"))

func test_set_and_clear_target() -> void:
	TradePolicy.set_target("grain", 50)
	assert_eq(TradePolicy.get_target("grain"), 50)
	TradePolicy.set_target("grain", 0)
	assert_false(TradePolicy.has_target("grain"))

func test_is_at_target_and_shortfall() -> void:
	TradePolicy.set_target("grain", 50)
	ResourceInventory.add_resource("grain", 30)
	assert_false(TradePolicy.is_at_target("grain"))
	assert_eq(TradePolicy.target_shortfall("grain"), 20)
	ResourceInventory.add_resource("grain", 25)
	assert_true(TradePolicy.is_at_target("grain"))
	assert_eq(TradePolicy.target_shortfall("grain"), 0)

func test_targets_round_trip_through_save() -> void:
	TradePolicy.set_target("ale", 40)
	TradePolicy.production_pause_enabled = false
	var saved := TradePolicy.get_save_data()
	TradePolicy.clear()
	TradePolicy.restore_from_save(saved)
	assert_eq(TradePolicy.get_target("ale"), 40)
	assert_false(TradePolicy.production_pause_enabled)

func test_old_saves_without_targets_load_defaults() -> void:
	TradePolicy.restore_from_save({"import": {}, "export": {}})
	assert_eq(TradePolicy.get_targets().size(), 0)
	assert_true(TradePolicy.production_pause_enabled)

# ── Production throttle ───────────────────────────────────────────────────────

func test_farm_pauses_at_target() -> void:
	_place("farm_t1", 0)
	TradePolicy.set_target("grain", 10)
	ResourceInventory.add_resource("grain", 10)
	watch_signals(EventBus)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 10, "Farm must not produce at target")
	assert_signal_emitted(EventBus, "production_paused")
	assert_signal_not_emitted(EventBus, "production_halted")

func test_farm_resumes_below_target() -> void:
	_place("farm_t1", 0)
	TradePolicy.set_target("grain", 50)
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	assert_gt(ResourceInventory.get_amount("grain"), 10, "Farm should produce below target")

func test_pause_toggle_off_ignores_target() -> void:
	_place("farm_t1", 0)
	TradePolicy.set_target("grain", 10)
	TradePolicy.production_pause_enabled = false
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	assert_gt(ResourceInventory.get_amount("grain"), 10)

func test_paused_consumer_does_not_consume() -> void:
	## A brewery at its ale target keeps its grain.
	GameState.imports_enabled = false
	_place("brewery_t1", 0)
	TradePolicy.set_target("ale", 5)
	ResourceInventory.add_resource("ale", 5)
	ResourceInventory.add_resource("grain", 20)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 20)

func test_paused_building_not_in_shortage() -> void:
	GameState.imports_enabled = false
	var iid := _place("brewery_t1", 0)
	_pm._on_day_started(1)  # no grain → halted, in shortage
	assert_true(ShortageTracker.is_in_shortage(iid))
	TradePolicy.set_target("ale", 5)
	ResourceInventory.add_resource("ale", 5)
	_pm._on_day_started(2)
	assert_false(ShortageTracker.is_in_shortage(iid), "Target-paused buildings are not short")

# ── Auto-import ───────────────────────────────────────────────────────────────

func test_auto_import_tops_up_to_target_when_consumer_exists() -> void:
	EconomyState.gold = 1_000_000
	_place("brewery_t1", 0)
	TradePolicy.set_target("grain", 30)
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	# Brewery used 3 of the 10; auto-import then fills back to the target.
	assert_eq(ResourceInventory.get_amount("grain"), 30)

func test_auto_import_skipped_without_demand() -> void:
	EconomyState.gold = 1_000_000
	TradePolicy.set_target("grain", 30)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 0, "No consumer → no proactive import")

func test_auto_import_respects_per_resource_toggle() -> void:
	EconomyState.gold = 1_000_000
	_place("brewery_t1", 0)
	TradePolicy.set_target("grain", 30)
	TradePolicy.set_import("grain", false)
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 7)

func test_auto_import_respects_global_toggle() -> void:
	EconomyState.gold = 1_000_000
	GameState.imports_enabled = false
	_place("brewery_t1", 0)
	TradePolicy.set_target("grain", 30)
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 7)

func test_auto_import_counts_local_production_first() -> void:
	## Farm makes 10 before the top-up, so only the remainder is bought.
	EconomyState.gold = 1_000_000
	_place("farm_t1", 0)
	_place("brewery_t1", 10)
	TradePolicy.set_target("grain", 30)
	var imported := []
	EventBus.resource_imported.connect(func(id, amt, _c): imported.append([id, amt]))
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 30)
	var total := 0
	for e in imported:
		total += e[1]
	# Day 1: brewery may import its 3 reactively, farm adds 10, top-up covers the rest.
	assert_lt(total, 30, "Local production should reduce the amount imported")

func test_auto_import_buys_what_treasury_allows() -> void:
	var unit: int = ResourceInventory.get_import_price("grain")
	EconomyState.gold = unit * 5
	_place("brewery_t1", 0)
	TradePolicy.set_target("grain", 100)
	ResourceInventory.add_resource("grain", 10)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 12, "7 left + 5 affordable")

func test_auto_import_skips_disabled_consumers() -> void:
	EconomyState.gold = 1_000_000
	var iid := _place("brewery_t1", 0)
	_grid.set_building_enabled(iid, false)
	TradePolicy.set_target("grain", 30)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 0)
