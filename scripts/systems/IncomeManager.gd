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

var _grid:    BuildingGrid   = null
var _manager: UpgradeManager = null

func _ready() -> void:
	await get_tree().process_frame
	_grid    = get_tree().root.find_child("BuildingGrid",   true, false) as BuildingGrid
	_manager = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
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

	if total_income > 0 or total_upkeep > 0:
		EventBus.debug_log_message.emit(
			"Day income: +%dg  upkeep: -%dg  net: %dg" % [
				total_income, total_upkeep, total_income - total_upkeep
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
