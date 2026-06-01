extends Node
class_name IncomeManager
## Processes daily income and expenses from all placed buildings.
## Fires on day_started after ProductionManager has run.
##
## Income sources:
##   Lodging  — income_per_guest × occupancy (50% stub until adventurer system)
##   Services — base_income × efficiency (tavern, store, guild, etc.)
##   Other    — base_income × efficiency for any building with base_income > 0
##
## Expense sources:
##   Upkeep   — BuildingData.upkeep per building per day
##   Wages    — flat per employed worker per day (GameState.worker_daily_wage)
##
## Staffing is stubbed at full until #101 (Townsfolk).

## Stub occupancy for lodging until the adventurer system is wired in (M3)
const LODGING_OCCUPANCY_STUB: float = 0.5

## Road upkeep rates live in RoadGrid.UPKEEP_PER_TIER.
## A float accumulator here carries fractional copper between days.

var _grid:      BuildingGrid   = null
var _road_grid: RoadGrid       = null
var _manager:   UpgradeManager = null

## Fractional copper accumulator for road upkeep (carried between days)
var _road_upkeep_acc: float = 0.0

func _ready() -> void:
	await get_tree().process_frame
	_grid      = get_tree().root.find_child("BuildingGrid",   true, false) as BuildingGrid
	_road_grid = get_tree().root.find_child("RoadGrid",       true, false) as RoadGrid
	_manager   = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
	if _grid == null:
		push_error("IncomeManager: BuildingGrid not found")
	EventBus.day_started.connect(_on_day_started)
	EventBus.debug_log_message.emit("IncomeManager: ready")

# ── Day tick ──────────────────────────────────────────────────────────────────

func _on_day_started(_day: int) -> void:
	EconomyState.reset_daily()
	if _grid == null:
		return

	var total_income:   int = 0
	var total_upkeep:   int = 0
	var total_wages:    int = 0

	for placement in _grid.get_placements():
		var data_id:    String    = placement.get("data_id", "")
		var instance_id: String   = placement.get("instance_id", "")
		var data: BuildingData    = DataRegistry.get_building(data_id) as BuildingData
		if data == null:
			continue

		# Skip disabled buildings (no income, no upkeep while paused)
		if not placement.get("enabled", true):
			continue

		# Skip buildings under construction
		if _manager != null and _manager.is_under_construction(instance_id):
			continue

		# ── Income ────────────────────────────────────────────────────────────
		var efficiency: float = _get_efficiency(data, instance_id)
		var income: int = _calculate_income(data, efficiency)
		if income > 0:
			total_income += income
			EconomyState.add_gold(income, "income:%s" % data_id)

		# ── Upkeep ────────────────────────────────────────────────────────────
		if data.upkeep > 0:
			total_upkeep += data.upkeep
			EconomyState.spend_gold(data.upkeep, "upkeep:%s" % data_id)

		# ── Worker wages (stub — no per-building worker assignment yet) ────────
		# TODO(#101): deduct wages per assigned worker once Townsfolk exist

	# ── Road monthly resource cost (every 30 days) ───────────────────────────
	if _road_grid != null and GameState.current_day % 30 == 0:
		var monthly := _road_grid.get_monthly_resource_cost()
		for res_id in monthly.keys():
			var needed: int = int(monthly[res_id])
			if ResourceInventory.has_resource(res_id, needed):
				ResourceInventory.consume_resource(res_id, needed)
				EventBus.debug_log_message.emit(
					"Road maintenance: consumed %d %s" % [
						needed, ResourceInventory.get_display_name(res_id)
					]
				)
			else:
				# Not enough resources — road degradation system (#road-degrade) will handle this
				EventBus.debug_log_message.emit(
					"Road maintenance: insufficient %s (%d needed, %d available)" % [
						ResourceInventory.get_display_name(res_id), needed,
						ResourceInventory.get_amount(res_id)
					]
				)

	# ── Road upkeep (tier-aware) ──────────────────────────────────────────────
	var road_upkeep: int = 0
	if _road_grid != null:
		# get_total_upkeep_per_day() already sums per-tier rates correctly
		_road_upkeep_acc += _road_grid.get_total_upkeep_per_day()
		road_upkeep = int(_road_upkeep_acc)
		_road_upkeep_acc -= float(road_upkeep)  # keep fractional remainder
		if road_upkeep > 0:
			total_upkeep += road_upkeep
			EconomyState.spend_gold(road_upkeep, "upkeep:roads")

	if total_income > 0 or total_upkeep > 0:
		EventBus.debug_log_message.emit(
			"Day income: +%s  upkeep: -%s  net: %s" % [
				CurrencySystem.format(total_income, true),
				CurrencySystem.format(total_upkeep, true),
				CurrencySystem.format_signed(total_income - total_upkeep)
			]
		)

# ── Helpers ───────────────────────────────────────────────────────────────────

func _get_efficiency(data: BuildingData, instance_id: String) -> float:
	## Query EfficiencyCalculator. Staffing stubbed until #101.
	var assigned: int  = data.staffing  # stub
	var result := EfficiencyCalculator.evaluate(data, assigned, ResourceInventory)
	return result["efficiency"]

func _calculate_income(data: BuildingData, efficiency: float) -> int:
	if data.income_per_guest > 0:
		# Lodging: per-guest × capacity × occupancy × efficiency
		var occupancy: float = LODGING_OCCUPANCY_STUB
		return int(float(data.income_per_guest) * float(data.capacity) * occupancy * efficiency)

	if data.base_income > 0:
		return int(float(data.base_income) * efficiency)

	return 0
