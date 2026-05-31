extends GutTest
## Unit tests for MoraleManager.

var _mgr:  MoraleManager
var _grid: BuildingGrid
var _saved_morale:  int
var _saved_gold:    int
var _saved_imports: bool

func before_each() -> void:
	_saved_morale  = GameState.town_morale
	_saved_gold    = EconomyState.gold
	_saved_imports = GameState.imports_enabled
	GameState.imports_enabled = false  # prevent import noise in calculations
	ResourceInventory.clear()
	ShortageTracker.clear()
	_grid = BuildingGrid.new()
	_mgr  = MoraleManager.new()
	_mgr._grid = _grid
	add_child_autofree(_grid)
	add_child_autofree(_mgr)

func after_each() -> void:
	GameState.town_morale     = _saved_morale
	EconomyState.gold         = _saved_gold
	GameState.imports_enabled = _saved_imports
	ResourceInventory.clear()
	ShortageTracker.clear()

# ── Baseline ──────────────────────────────────────────────────────────────────

func test_empty_town_baseline_is_50() -> void:
	var target: int = _mgr._calculate_target()
	assert_eq(target, 50)

# ── Building bonuses ──────────────────────────────────────────────────────────

func test_tavern_adds_morale() -> void:
	var base: int = _mgr._calculate_target()
	_grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "tavern_t1", "hospitality")
	var with_tavern: int = _mgr._calculate_target()
	assert_true(with_tavern > base, "Tavern should boost morale")

func test_guard_post_adds_morale() -> void:
	var base: int = _mgr._calculate_target()
	_grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "guard_t1", "civic")
	var with_guard: int = _mgr._calculate_target()
	assert_true(with_guard > base)

# ── Resource bonuses ──────────────────────────────────────────────────────────

func test_food_supply_adds_morale() -> void:
	var base: int = _mgr._calculate_target()
	ResourceInventory.add_resource("grain", 50)
	var with_food: int = _mgr._calculate_target()
	assert_true(with_food > base, "Food supply should boost morale")

# ── Shortage penalty ──────────────────────────────────────────────────────────

func test_shortage_reduces_morale() -> void:
	var base: int = _mgr._calculate_target()
	EventBus.production_halted.emit("bldg_x", "grain")
	var with_shortage: int = _mgr._calculate_target()
	assert_true(with_shortage < base, "Shortage should reduce morale")
	ShortageTracker.clear()

func test_multiple_shortages_compound() -> void:
	EventBus.production_halted.emit("bldg_a", "grain")
	EventBus.production_halted.emit("bldg_b", "iron_ore")
	var two_shortages: int = _mgr._calculate_target()
	ShortageTracker.clear()
	EventBus.production_halted.emit("bldg_a", "grain")
	var one_shortage: int = _mgr._calculate_target()
	ShortageTracker.clear()
	assert_true(two_shortages < one_shortage, "More shortages = lower morale")

# ── Drift ─────────────────────────────────────────────────────────────────────

func test_morale_drifts_toward_target_not_snaps() -> void:
	GameState.town_morale = 50
	# Target will be higher with food
	ResourceInventory.add_resource("grain", 100)
	_grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "tavern_t1", "hospitality")
	_grid.reserve(Vector2i(5, 0), Vector2i(2, 2), "guard_t1", "civic")
	_mgr._recalculate()
	var after_one_tick: int = GameState.town_morale
	# Should have moved by at most DRIFT_RATE (5)
	assert_true(abs(after_one_tick - 50) <= MoraleManager.DRIFT_RATE,
		"Morale should drift by at most %d per day, got %d change" % [
			MoraleManager.DRIFT_RATE, abs(after_one_tick - 50)
		])

func test_morale_clamped_to_0_100() -> void:
	GameState.town_morale = 0
	_mgr._recalculate()
	assert_true(GameState.town_morale >= 0)
	GameState.town_morale = 100
	_mgr._recalculate()
	assert_true(GameState.town_morale <= 100)

# ── morale_changed signal ─────────────────────────────────────────────────────

func test_morale_changed_emitted_when_value_changes() -> void:
	GameState.town_morale = 50
	ResourceInventory.add_resource("grain", 100)
	_grid.reserve(Vector2i(0, 0), Vector2i(2, 2), "tavern_t1", "hospitality")
	watch_signals(EventBus)
	_mgr._recalculate()
	# Only assert signal if morale actually changed
	if GameState.town_morale != 50:
		assert_signal_emitted(EventBus, "morale_changed")
