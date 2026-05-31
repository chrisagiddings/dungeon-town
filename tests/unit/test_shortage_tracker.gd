extends GutTest
## Unit tests for ShortageTracker.

func before_each() -> void:
	ShortageTracker.clear()

func after_each() -> void:
	ShortageTracker.clear()

func test_starts_empty() -> void:
	assert_eq(ShortageTracker.shortage_count(), 0)

func test_production_halted_registers_shortage() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	assert_true(ShortageTracker.is_in_shortage("bldg_0001"))

func test_shortage_count_increments() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	EventBus.production_halted.emit("bldg_0002", "grain")
	assert_eq(ShortageTracker.shortage_count(), 2)

func test_production_tick_clears_shortage() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	EventBus.production_tick.emit("bldg_0001", {})
	assert_false(ShortageTracker.is_in_shortage("bldg_0001"))

func test_production_tick_emits_shortage_cleared() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	watch_signals(EventBus)
	EventBus.production_tick.emit("bldg_0001", {})
	assert_signal_emitted(EventBus, "shortage_cleared")

func test_building_demolished_clears_shortage() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	EventBus.building_demolished.emit("bldg_0001")
	assert_false(ShortageTracker.is_in_shortage("bldg_0001"))

func test_get_missing_resource_returns_correct_id() -> void:
	EventBus.production_halted.emit("bldg_0001", "herbs")
	assert_eq(ShortageTracker.get_missing_resource("bldg_0001"), "herbs")

func test_get_missing_resource_empty_for_non_shortage() -> void:
	assert_eq(ShortageTracker.get_missing_resource("nonexistent"), "")

func test_clear_removes_all() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	EventBus.production_halted.emit("bldg_0002", "grain")
	ShortageTracker.clear()
	assert_eq(ShortageTracker.shortage_count(), 0)

func test_duplicate_halt_does_not_double_count() -> void:
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	EventBus.production_halted.emit("bldg_0001", "iron_ore")
	assert_eq(ShortageTracker.shortage_count(), 1)

func test_get_shortages_returns_all() -> void:
	EventBus.production_halted.emit("bldg_a", "grain")
	EventBus.production_halted.emit("bldg_b", "wood")
	var s := ShortageTracker.get_shortages()
	assert_eq(s.size(), 2)
	assert_true("bldg_a" in s)
	assert_true("bldg_b" in s)

func test_non_shortage_building_not_in_result() -> void:
	EventBus.production_halted.emit("bldg_a", "grain")
	assert_false(ShortageTracker.is_in_shortage("bldg_b"))
