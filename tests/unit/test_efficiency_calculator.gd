extends GutTest
## Unit tests for EfficiencyCalculator.

var _grid: BuildingGrid
var _saved_gold: int

func before_each() -> void:
	ResourceInventory.clear()
	_grid = BuildingGrid.new()
	add_child_autofree(_grid)

func after_each() -> void:
	ResourceInventory.clear()

# ── Helpers ───────────────────────────────────────────────────────────────────

func _data(staffing: int, produces: Dictionary = {}, consumes: Dictionary = {}) -> BuildingData:
	var d := BuildingData.new()
	d.id = "test"
	d.display_name = "Test Building"
	d.staffing = staffing
	d.produces = produces
	d.consumes  = consumes
	return d

# ── Fully staffed, no inputs ──────────────────────────────────────────────────

func test_fully_staffed_no_inputs_is_100pct() -> void:
	var d := _data(2, {"grain": 10})
	var r := EfficiencyCalculator.evaluate(d, 2, ResourceInventory)
	assert_almost_eq(r["efficiency"], 1.0, 0.001)

func test_no_staff_required_is_100pct() -> void:
	var d := _data(0)
	var r := EfficiencyCalculator.evaluate(d, 0, ResourceInventory)
	assert_almost_eq(r["efficiency"], 1.0, 0.001)

# ── Staffing tiers ────────────────────────────────────────────────────────────

func test_50pct_staff_gives_50pct_efficiency() -> void:
	var d := _data(4, {"wood": 10})
	var r := EfficiencyCalculator.evaluate(d, 2, ResourceInventory)  # 2/4 = 50%
	assert_almost_eq(r["efficiency"], 0.5, 0.001)

func test_75pct_staff_gives_75pct_efficiency() -> void:
	var d := _data(4, {"wood": 10})
	var r := EfficiencyCalculator.evaluate(d, 3, ResourceInventory)  # 3/4 = 75%
	assert_almost_eq(r["efficiency"], 0.75, 0.001)

func test_below_50pct_staff_caps_at_40pct() -> void:
	var d := _data(10, {"stone": 5})
	var r := EfficiencyCalculator.evaluate(d, 3, ResourceInventory)  # 3/10 = 30%
	assert_true(r["efficiency"] <= 0.4,
		"Below 50pct staff should cap at 0.4")

func test_zero_staff_halts_active_building() -> void:
	var d := _data(2, {"grain": 5})
	var r := EfficiencyCalculator.evaluate(d, 0, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.0, 0.001)

func test_zero_staff_passive_building_gives_20pct() -> void:
	var d := _data(1)  # no produces or consumes → passive
	var r := EfficiencyCalculator.evaluate(d, 0, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.2, 0.001)

# ── Supply: primary inputs ────────────────────────────────────────────────────

func test_missing_primary_input_halts_production() -> void:
	var d := _data(1, {"iron_ingot": 5}, {"iron_ore": 5})
	# iron_ore is a primary input; none in inventory → halt
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.0, 0.001)

func test_sufficient_primary_input_allows_production() -> void:
	ResourceInventory.add_resource("iron_ore", 20)
	var d := _data(1, {"iron_ingot": 5}, {"iron_ore": 5})
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_true(r["efficiency"] > 0.0)

# ── Supply: secondary inputs ─────────────────────────────────────────────────

func test_missing_secondary_input_reduces_50pct() -> void:
	# grain is a primary input; ale is secondary
	# Building needs ale but not grain
	ResourceInventory.add_resource("grain", 100)  # ensure primary is fine
	var d := _data(1, {"bread": 5}, {"ale": 3})
	# ale = secondary input; missing → ×0.5 penalty
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.5, 0.001)

func test_two_missing_secondary_inputs_compound() -> void:
	var d := _data(1, {"output": 5}, {"ale": 3, "cloth": 2})
	# ale = secondary (×0.5), cloth = secondary (×0.5) → 0.5 × 0.5 = 0.25
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.25, 0.001)

# ── Supply: quality inputs ───────────────────────────────────────────────────

func test_missing_quality_input_reduces_25pct() -> void:
	var d := _data(1, {"output": 5}, {"fine_cloth": 2})
	# fine_cloth = quality input → ×0.75
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.75, 0.001)

# ── Combined ──────────────────────────────────────────────────────────────────

func test_understaffed_plus_missing_secondary_compounds() -> void:
	# 50% staff (×0.5) × missing secondary (×0.5) = 0.25
	var d := _data(2, {"output": 5}, {"ale": 3})
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)  # 1/2 = 50%
	assert_almost_eq(r["efficiency"], 0.25, 0.001)

func test_efficiency_clamped_to_zero_minimum() -> void:
	var d := _data(1, {"x": 1}, {"iron_ore": 5, "ale": 3})
	# iron_ore missing = primary → halt (0.0) regardless of ale
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.0, 0.001)

# ── Result structure ──────────────────────────────────────────────────────────

func test_result_has_efficiency_factors_summary() -> void:
	var d := _data(2, {"grain": 10})
	var r := EfficiencyCalculator.evaluate(d, 2, ResourceInventory)
	assert_true("efficiency" in r)
	assert_true("factors"    in r)
	assert_true("summary"    in r)

func test_summary_not_empty() -> void:
	var d := _data(1, {"grain": 5})
	var r := EfficiencyCalculator.evaluate(d, 1, ResourceInventory)
	assert_ne(r["summary"], "")

func test_null_data_returns_zero() -> void:
	var r := EfficiencyCalculator.evaluate(null, 1, ResourceInventory)
	assert_almost_eq(r["efficiency"], 0.0, 0.001)
