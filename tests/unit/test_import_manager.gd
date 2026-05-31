extends GutTest
## Unit tests for ImportManager and ResourceInventory import helpers.

var _saved_gold:    int
var _saved_imports: bool

func before_each() -> void:
	ResourceInventory.clear()
	_saved_gold    = EconomyState.gold
	_saved_imports = GameState.imports_enabled
	GameState.imports_enabled = true
	ImportManager.clear_daily()

func after_each() -> void:
	EconomyState.gold         = _saved_gold
	GameState.imports_enabled = _saved_imports
	ResourceInventory.clear()
	ImportManager.clear_daily()

# ── ResourceInventory price helpers ──────────────────────────────────────────

func test_grain_is_importable() -> void:
	assert_true(ResourceInventory.is_importable("grain"))

func test_arcane_dust_is_not_importable() -> void:
	assert_false(ResourceInventory.is_importable("arcane_dust"))

func test_crystal_is_not_importable() -> void:
	assert_false(ResourceInventory.is_importable("crystal"))

func test_import_price_is_2x_base() -> void:
	var base: int   = ResourceInventory.BASE_PRICES.get("grain", 0)
	var import_p: int = ResourceInventory.get_import_price("grain")
	assert_eq(import_p, base * 2)

func test_import_price_zero_for_non_importable() -> void:
	assert_eq(ResourceInventory.get_import_price("arcane_dust"), 0)

# ── ImportManager.try_import ──────────────────────────────────────────────────

func test_import_adds_resources() -> void:
	EconomyState.gold = 9_999_999
	ImportManager.try_import("grain", 5)
	assert_eq(ResourceInventory.get_amount("grain"), 5)

func test_import_deducts_gold() -> void:
	EconomyState.gold = 9_999_999
	var before: int = EconomyState.gold
	var cost:   int = ResourceInventory.get_import_price("grain") * 5
	ImportManager.try_import("grain", 5)
	assert_eq(EconomyState.gold, before - cost)

func test_import_returns_true_on_success() -> void:
	EconomyState.gold = 9_999_999
	assert_true(ImportManager.try_import("grain", 1))

func test_import_returns_false_for_non_importable() -> void:
	EconomyState.gold = 9_999_999
	assert_false(ImportManager.try_import("arcane_dust", 1))

func test_import_returns_false_when_insufficient_gold() -> void:
	EconomyState.gold = 0
	assert_false(ImportManager.try_import("grain", 100))

func test_import_returns_false_when_disabled() -> void:
	EconomyState.gold         = 9_999_999
	GameState.imports_enabled = false
	assert_false(ImportManager.try_import("grain", 1))

func test_import_does_not_add_resource_when_disabled() -> void:
	EconomyState.gold         = 9_999_999
	GameState.imports_enabled = false
	ImportManager.try_import("grain", 5)
	assert_eq(ResourceInventory.get_amount("grain"), 0)

func test_import_emits_resource_imported_signal() -> void:
	EconomyState.gold = 9_999_999
	watch_signals(EventBus)
	ImportManager.try_import("grain", 1)
	assert_signal_emitted(EventBus, "resource_imported")

# ── get_active_imports ────────────────────────────────────────────────────────

func test_active_imports_empty_before_any_import() -> void:
	assert_eq(ImportManager.get_active_imports().size(), 0)

func test_active_imports_tracks_imported_resources() -> void:
	EconomyState.gold = 9_999_999
	ImportManager.try_import("grain", 1)
	ImportManager.try_import("wood",  1)
	var active := ImportManager.get_active_imports()
	assert_true(active.has("grain"))
	assert_true(active.has("wood"))

func test_clear_daily_resets_active_imports() -> void:
	EconomyState.gold = 9_999_999
	ImportManager.try_import("grain", 1)
	ImportManager.clear_daily()
	assert_eq(ImportManager.get_active_imports().size(), 0)

func test_non_importable_not_tracked_in_active_imports() -> void:
	EconomyState.gold = 9_999_999
	ImportManager.try_import("arcane_dust", 1)
	assert_eq(ImportManager.get_active_imports().size(), 0)
