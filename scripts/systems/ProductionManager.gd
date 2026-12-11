extends Node
class_name ProductionManager
## Ticks all producing and consuming buildings once per in-game day.
## Reads BuildingData.produces and .consumes, writes to ResourceInventory.
## Consumer-only buildings (clinic, hospital) draw their inputs here too (#162).
##
## Staffing stubbed at full capacity until #101 (Townsfolk) provides real counts.
## Supply completeness fully evaluated via EfficiencyCalculator.

var _grid:    BuildingGrid   = null
var _manager: UpgradeManager = null

func _ready() -> void:
	await get_tree().process_frame
	_grid    = get_tree().root.find_child("BuildingGrid",   true, false) as BuildingGrid
	_manager = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
	if _grid == null:
		push_error("ProductionManager: BuildingGrid not found")
	EventBus.day_started.connect(_on_day_started)
	EventBus.debug_log_message.emit("ProductionManager: ready")

# ── Internal ──────────────────────────────────────────────────────────────────

func _on_day_started(_day: int) -> void:
	if _grid == null:
		return
	ImportManager.clear_daily()
	for placement in _grid.get_placements():
		_tick_building(placement)

func _tick_building(placement: Dictionary) -> void:
	var data_id: String    = placement.get("data_id", "")
	var instance_id: String = placement.get("instance_id", "")
	var data: BuildingData = DataRegistry.get_building(data_id) as BuildingData
	# Buildings with neither inputs nor outputs have nothing to tick.
	# Consumer-only buildings (clinic, hospital) still draw inputs daily (#162).
	if data == null or (data.produces.is_empty() and data.consumes.is_empty()):
		return

	# Skip disabled buildings
	if not placement.get("enabled", true):
		return

	# Skip buildings under construction or upgrade
	if _manager != null and _manager.is_under_construction(instance_id):
		return

	# Query EfficiencyCalculator — staffing stubbed at full until #101 (Townsfolk)
	var assigned_workers: int = data.staffing  # stub: assume fully staffed
	var eff_result := EfficiencyCalculator.evaluate(data, assigned_workers, ResourceInventory)
	var efficiency: float = eff_result["efficiency"]

	if efficiency == 0.0:
		# Try import fallback before halting
		var imported_all: bool = _try_import_inputs(data)
		if imported_all:
			# Re-evaluate with imported resources
			eff_result = EfficiencyCalculator.evaluate(data, assigned_workers, ResourceInventory)
			efficiency = eff_result["efficiency"]
		if efficiency == 0.0:
			EventBus.production_halted.emit(instance_id, eff_result["summary"])
			EventBus.debug_log_message.emit("%s halted — %s" % [data.display_name, eff_result["summary"]])
			return

	# Consume inputs. Primary inputs were verified above; a missing secondary or
	# quality input is skipped here (consume_resource is a no-op when short)
	# and already reflected in the efficiency penalty.
	for resource_id in data.consumes.keys():
		ResourceInventory.consume_resource(resource_id, int(data.consumes[resource_id]))

	# Produce outputs (scaled by efficiency)
	var outputs: Dictionary = {}
	for resource_id in data.produces.keys():
		var amount: int = maxi(1, int(float(data.produces[resource_id]) * efficiency))
		ResourceInventory.add_resource(resource_id, amount)
		outputs[resource_id] = amount

	EventBus.production_tick.emit(instance_id, outputs)

func _try_import_inputs(data: BuildingData) -> bool:
	## Attempt to import any missing primary inputs via ImportManager.
	## Returns true if all previously-missing inputs are now satisfied.
	if data.consumes.is_empty():
		return false
	var any_imported: bool = false
	for resource_id in data.consumes.keys():
		var needed: int = int(data.consumes[resource_id])
		if not ResourceInventory.has_resource(resource_id, needed):
			if ImportManager.try_import(resource_id, needed):
				any_imported = true
	return any_imported
