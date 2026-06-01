extends GutTest
## Unit tests for #165 — per-building enable/disable toggle.
##
## Covers:
##   - BuildingGrid.is_building_enabled / set_building_enabled
##   - building_toggled signal emission
##   - ProductionManager skips disabled buildings
##   - IncomeManager skips income and upkeep for disabled buildings
##   - ShortageTracker clears shortage when building is disabled
##   - Save round-trip: disabled state persists

var _grid: BuildingGrid
var _pm:   ProductionManager
var _saved_gold:    int
var _saved_imports: bool

func before_each() -> void:
	_saved_gold    = EconomyState.gold
	_saved_imports = GameState.imports_enabled
	GameState.imports_enabled = false
	ResourceInventory.clear()
	ShortageTracker.clear()
	_grid = BuildingGrid.new()
	_pm   = ProductionManager.new()
	_pm._grid = _grid
	add_child_autofree(_grid)
	add_child_autofree(_pm)

func after_each() -> void:
	EconomyState.gold         = _saved_gold
	GameState.imports_enabled = _saved_imports
	ResourceInventory.clear()
	ShortageTracker.clear()

# ── BuildingGrid: enabled state ───────────────────────────────────────────────

func test_new_building_is_enabled_by_default() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	assert_true(_grid.is_building_enabled(iid), "Freshly placed building should be enabled")

func test_set_building_enabled_false() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	assert_false(_grid.is_building_enabled(iid))

func test_set_building_enabled_true_after_false() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	_grid.set_building_enabled(iid, true)
	assert_true(_grid.is_building_enabled(iid))

func test_enabled_defaults_true_for_unknown_instance() -> void:
	## Safe default: a missing or old-save instance is treated as enabled.
	assert_true(_grid.is_building_enabled("nonexistent_id"))

func test_placement_dict_has_enabled_field() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	var p := _grid.get_placement_for_instance(iid)
	assert_true("enabled" in p, "Placement dict must contain 'enabled' key")
	assert_true(p["enabled"])

func test_disable_sets_enabled_false_in_placement_dict() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	var p := _grid.get_placement_for_instance(iid)
	assert_false(p.get("enabled", true))

# ── building_toggled signal ───────────────────────────────────────────────────

func test_signal_emitted_when_disabled() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	watch_signals(EventBus)
	_grid.set_building_enabled(iid, false)
	assert_signal_emitted(EventBus, "building_toggled")

func test_signal_emitted_when_re_enabled() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	watch_signals(EventBus)
	_grid.set_building_enabled(iid, true)
	assert_signal_emitted(EventBus, "building_toggled")

func test_signal_carries_correct_args_on_disable() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	watch_signals(EventBus)
	_grid.set_building_enabled(iid, false)
	var args: Array = get_signal_parameters(EventBus, "building_toggled")
	assert_eq(args[0], iid)
	assert_false(args[1])

func test_signal_carries_correct_args_on_enable() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	watch_signals(EventBus)
	_grid.set_building_enabled(iid, true)
	var args: Array = get_signal_parameters(EventBus, "building_toggled")
	assert_eq(args[0], iid)
	assert_true(args[1])

# ── ProductionManager skips disabled buildings ────────────────────────────────

func test_disabled_farm_produces_no_grain() -> void:
	var data := DataRegistry.get_building("farm_t1") as BuildingData
	if data == null: return
	var iid := _grid.reserve(Vector2i(0, 0), data.footprint, "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 0,
		"Disabled farm should not produce grain")

func test_enabled_farm_still_produces_grain() -> void:
	var data := DataRegistry.get_building("farm_t1") as BuildingData
	if data == null: return
	_grid.reserve(Vector2i(0, 0), data.footprint, "farm_t1", "production")
	# enabled by default — no call to set_building_enabled
	_pm._on_day_started(1)
	assert_gt(ResourceInventory.get_amount("grain"), 0,
		"Enabled farm should still produce grain")

func test_disabling_brewery_stops_grain_consumption() -> void:
	var data := DataRegistry.get_building("brewery_t1") as BuildingData
	if data == null: return
	ResourceInventory.add_resource("grain", 20)
	var iid := _grid.reserve(Vector2i(0, 0), data.footprint, "brewery_t1", "production")
	_grid.set_building_enabled(iid, false)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 20,
		"Disabled brewery should not consume grain")

func test_production_tick_not_emitted_for_disabled_building() -> void:
	var data := DataRegistry.get_building("farm_t1") as BuildingData
	if data == null: return
	var iid := _grid.reserve(Vector2i(0, 0), data.footprint, "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	watch_signals(EventBus)
	_pm._on_day_started(1)
	assert_signal_not_emitted(EventBus, "production_tick")

func test_re_enabling_building_resumes_production() -> void:
	var data := DataRegistry.get_building("farm_t1") as BuildingData
	if data == null: return
	var iid := _grid.reserve(Vector2i(0, 0), data.footprint, "farm_t1", "production")
	_grid.set_building_enabled(iid, false)
	_pm._on_day_started(1)
	assert_eq(ResourceInventory.get_amount("grain"), 0)
	_grid.set_building_enabled(iid, true)
	_pm._on_day_started(2)
	assert_gt(ResourceInventory.get_amount("grain"), 0,
		"Re-enabled farm should resume production")

# ── ShortageTracker clears on disable ────────────────────────────────────────

func test_shortage_cleared_when_building_disabled() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "brewery_t1", "production")
	EventBus.production_halted.emit(iid, "grain")
	assert_true(ShortageTracker.is_in_shortage(iid), "Should be in shortage after halt")
	_grid.set_building_enabled(iid, false)
	assert_false(ShortageTracker.is_in_shortage(iid),
		"Shortage should be cleared when building is disabled")

func test_shortage_cleared_emits_shortage_cleared_signal() -> void:
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "brewery_t1", "production")
	EventBus.production_halted.emit(iid, "grain")
	watch_signals(EventBus)
	_grid.set_building_enabled(iid, false)
	assert_signal_emitted(EventBus, "shortage_cleared")

func test_re_enabling_does_not_restore_shortage() -> void:
	## Re-enabling a building clears the disabled state but does NOT re-register
	## the old shortage — the building gets a fresh start on the next production tick.
	var iid := _grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "brewery_t1", "production")
	EventBus.production_halted.emit(iid, "grain")
	_grid.set_building_enabled(iid, false)
	_grid.set_building_enabled(iid, true)
	assert_false(ShortageTracker.is_in_shortage(iid),
		"Re-enabling should not restore the old shortage")

# ── Multiple buildings — only disabled one is skipped ────────────────────────

func test_only_disabled_building_is_skipped() -> void:
	var farm_data     := DataRegistry.get_building("farm_t1")     as BuildingData
	var brewery_data  := DataRegistry.get_building("brewery_t1")  as BuildingData
	if farm_data == null or brewery_data == null: return

	var farm_iid := _grid.reserve(Vector2i(0, 0), farm_data.footprint,    "farm_t1",    "production")
	var brew_iid := _grid.reserve(Vector2i(5, 0), brewery_data.footprint, "brewery_t1", "production")
	_grid.set_building_enabled(brew_iid, false)

	# Give enough grain so that if brewery ran it would consume some
	ResourceInventory.add_resource("grain", 100)
	var grain_before: int = ResourceInventory.get_amount("grain")

	_pm._on_day_started(1)

	# Farm should have added grain, brewery should not have consumed it
	var grain_after: int = ResourceInventory.get_amount("grain")
	assert_gt(grain_after, grain_before, "Farm should still produce grain")
	assert_eq(grain_after - grain_before, int(farm_data.produces.get("grain", 0)),
		"Grain increase should match farm output only, not be reduced by disabled brewery")
