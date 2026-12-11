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
	# Top up stockpile targets after local production has run, so imports only
	# cover what the town could not make itself today (#160).
	ImportManager.import_to_targets(_demanded_resources())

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

	# Stockpile target throttle (#160): skip producers whose outputs are all stocked.
	var paused_on: String = _target_reached_output(data)
	if paused_on != "":
		var target: int = TradePolicy.get_target(paused_on)
		EventBus.production_paused.emit(instance_id, paused_on)
		EventBus.debug_log_message.emit("%s paused — %s target reached (%d/%d)" % [
			data.display_name, ResourceInventory.get_display_name(paused_on),
			ResourceInventory.get_amount(paused_on), target])
		return

	var buffered_in:  bool = BuildingStorage.has_input_buffer(data)
	var buffered_out: bool = BuildingStorage.has_output_buffer(data)

	# Output buffer full (#148): halt before consuming anything.
	if buffered_out:
		for resource_id in data.produces.keys():
			if BuildingStorage.output_space(instance_id, data, resource_id) < int(data.produces[resource_id]):
				EventBus.production_output_full.emit(instance_id, resource_id)
				EventBus.debug_log_message.emit("%s halted — %s output full (%d/%d)" % [
					data.display_name, ResourceInventory.get_display_name(resource_id),
					BuildingStorage.get_output(instance_id, resource_id), data.max_output_storage])
				return

	# Auto-haul stand-in (#148, replaced by workers in #133): fetch today's inputs.
	if buffered_in and BuildingStorage.auto_haul_enabled:
		BuildingStorage.haul_inputs_for_day(instance_id, data)

	# Inputs are read from the building's buffer when it has one, else the town stockpile.
	var inputs: Object = _BufferView.new(instance_id) if buffered_in else ResourceInventory

	# Query EfficiencyCalculator — staffing stubbed at full until #101 (Townsfolk)
	var assigned_workers: int = data.staffing  # stub: assume fully staffed
	var eff_result := EfficiencyCalculator.evaluate(data, assigned_workers, inputs)
	var efficiency: float = eff_result["efficiency"]

	if efficiency == 0.0:
		# Try import fallback before halting
		var imported_all: bool = _try_import_inputs(data, inputs)
		if imported_all:
			if buffered_in and BuildingStorage.auto_haul_enabled:
				BuildingStorage.haul_inputs_for_day(instance_id, data)
			# Re-evaluate with imported resources
			eff_result = EfficiencyCalculator.evaluate(data, assigned_workers, inputs)
			efficiency = eff_result["efficiency"]
		if efficiency == 0.0:
			EventBus.production_halted.emit(instance_id, eff_result["summary"])
			EventBus.debug_log_message.emit("%s halted — %s" % [data.display_name, eff_result["summary"]])
			return

	# Consume inputs. Primary inputs were verified above; a missing secondary or
	# quality input is skipped here (no-op when short) and already reflected in
	# the efficiency penalty.
	for resource_id in data.consumes.keys():
		var needed: int = int(data.consumes[resource_id])
		if buffered_in:
			BuildingStorage.use_input(instance_id, resource_id, needed)
		else:
			ResourceInventory.consume_resource(resource_id, needed)

	# Produce outputs (scaled by efficiency) into the output buffer or stockpile
	var outputs: Dictionary = {}
	for resource_id in data.produces.keys():
		var amount: int = maxi(1, int(float(data.produces[resource_id]) * efficiency))
		if buffered_out:
			BuildingStorage.store_output(instance_id, data, resource_id, amount)
		else:
			ResourceInventory.add_resource(resource_id, amount)
		outputs[resource_id] = amount

	# Auto-haul stand-in: carry today's output to the town stockpile.
	if buffered_out and BuildingStorage.auto_haul_enabled:
		BuildingStorage.haul_outputs_to_stockpile(instance_id)

	EventBus.production_tick.emit(instance_id, outputs)

func _try_import_inputs(data: BuildingData, inputs: Object) -> bool:
	## Attempt to import any missing primary inputs via ImportManager.
	## Returns true if all previously-missing inputs are now satisfied.
	if data.consumes.is_empty():
		return false
	var any_imported: bool = false
	for resource_id in data.consumes.keys():
		var needed: int = int(data.consumes[resource_id])
		if not inputs.has_resource(resource_id, needed):
			var have: int = 0
			if inputs is _BufferView:
				have = BuildingStorage.get_input((inputs as _BufferView).instance_id, resource_id)
			if ImportManager.try_import(resource_id, needed - have):
				any_imported = true
	return any_imported

func _target_reached_output(data: BuildingData) -> String:
	## Returns the first output resource id when EVERY output of a producer has a
	## stockpile target that is already met; "" otherwise. Consumer-only buildings
	## never pause.
	if not TradePolicy.production_pause_enabled or data.produces.is_empty():
		return ""
	for resource_id in data.produces.keys():
		if not TradePolicy.is_at_target(resource_id):
			return ""
	return str(data.produces.keys()[0])

func _demanded_resources() -> Array:
	## Resource ids consumed by at least one enabled, completed building.
	var ids: Array = []
	for placement in _grid.get_placements():
		if not placement.get("enabled", true):
			continue
		if _manager != null and _manager.is_under_construction(placement.get("instance_id", "")):
			continue
		var data: BuildingData = DataRegistry.get_building(placement.get("data_id", "")) as BuildingData
		if data == null:
			continue
		for resource_id in data.consumes.keys():
			if not resource_id in ids:
				ids.append(resource_id)
	return ids


## Read-only view of a building's input buffer, shaped like ResourceInventory
## for EfficiencyCalculator (#148).
class _BufferView extends RefCounted:
	var instance_id: String
	func _init(iid: String) -> void:
		instance_id = iid
	func has_resource(id: String, amount: int = 1) -> bool:
		return BuildingStorage.has_inputs(instance_id, id, amount)
