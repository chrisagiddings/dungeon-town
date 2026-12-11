extends Node
## BuildingStorage — per-building input and output buffers (#148).
##
## Each placed building with BuildingData.max_input_storage or
## max_output_storage > 0 holds its own small stock of inputs and outputs.
## Caps apply per resource type (a smelter with max_input_storage = 40 can hold
## 40 iron ingots AND 40 coal). 0 means no buffer: that side of the building
## reads and writes the town stockpile (ResourceInventory) directly.
##
## Until workers exist (#133), an auto-haul stand-in moves goods each day:
##   • inputs are fetched just in time — only what today's tick needs — so a
##     buffered building never hoards stock other consumers could use
##   • outputs are carried to the town stockpile right after production
## #133 should set auto_haul_enabled = false and have workers call
## take_output() / deliver_input() instead.

## Stand-in for worker transport. #133 turns this off.
var auto_haul_enabled: bool = true

## instance_id → {"in": {resource_id: int}, "out": {resource_id: int}}
var _buffers: Dictionary = {}

func _ready() -> void:
	EventBus.building_demolished.connect(flush_to_stockpile)
	EventBus.building_construction_cancelled.connect(flush_to_stockpile)
	EventBus.building_upgrade_completed.connect(_on_upgrade_completed)
	EventBus.debug_log_message.emit("BuildingStorage: ready")

# ── Queries ───────────────────────────────────────────────────────────────────

static func has_input_buffer(data: BuildingData) -> bool:
	return data != null and data.max_input_storage > 0

static func has_output_buffer(data: BuildingData) -> bool:
	return data != null and data.max_output_storage > 0

func get_input(instance_id: String, resource_id: String) -> int:
	return int(_side(instance_id, "in").get(resource_id, 0))

func get_output(instance_id: String, resource_id: String) -> int:
	return int(_side(instance_id, "out").get(resource_id, 0))

func get_inputs(instance_id: String) -> Dictionary:
	return _side(instance_id, "in").duplicate()

func get_outputs(instance_id: String) -> Dictionary:
	return _side(instance_id, "out").duplicate()

func input_space(instance_id: String, data: BuildingData, resource_id: String) -> int:
	if not has_input_buffer(data):
		return 0
	return maxi(0, data.max_input_storage - get_input(instance_id, resource_id))

func output_space(instance_id: String, data: BuildingData, resource_id: String) -> int:
	if not has_output_buffer(data):
		return 0
	return maxi(0, data.max_output_storage - get_output(instance_id, resource_id))

func has_inputs(instance_id: String, resource_id: String, amount: int) -> bool:
	return get_input(instance_id, resource_id) >= amount

# ── Mutations ─────────────────────────────────────────────────────────────────

func deliver_input(instance_id: String, data: BuildingData, resource_id: String, amount: int) -> int:
	## Put up to `amount` into the input buffer. Returns the amount accepted.
	var accepted: int = mini(amount, input_space(instance_id, data, resource_id))
	if accepted > 0:
		_add(instance_id, "in", resource_id, accepted)
	return accepted

func store_output(instance_id: String, data: BuildingData, resource_id: String, amount: int) -> int:
	## Put up to `amount` into the output buffer. Returns the amount accepted.
	var accepted: int = mini(amount, output_space(instance_id, data, resource_id))
	if accepted > 0:
		_add(instance_id, "out", resource_id, accepted)
	return accepted

func use_input(instance_id: String, resource_id: String, amount: int) -> bool:
	## Consume from the input buffer. No-op and false if insufficient.
	if not has_inputs(instance_id, resource_id, amount):
		return false
	_add(instance_id, "in", resource_id, -amount)
	return true

func take_output(instance_id: String, resource_id: String, amount: int) -> int:
	## Remove up to `amount` from the output buffer (worker pickup). Returns taken.
	var taken: int = mini(amount, get_output(instance_id, resource_id))
	if taken > 0:
		_add(instance_id, "out", resource_id, -taken)
	return taken

# ── Auto-haul stand-in (replaced by #133) ─────────────────────────────────────

func haul_inputs_for_day(instance_id: String, data: BuildingData) -> void:
	## Fetch just enough from the town stockpile to cover one day of inputs.
	if not has_input_buffer(data):
		return
	for resource_id in data.consumes.keys():
		var shortfall: int = int(data.consumes[resource_id]) - get_input(instance_id, resource_id)
		var amount: int = mini(shortfall, ResourceInventory.get_amount(resource_id))
		amount = mini(amount, input_space(instance_id, data, resource_id))
		if amount > 0 and ResourceInventory.consume_resource(resource_id, amount):
			_add(instance_id, "in", resource_id, amount)

func haul_outputs_to_stockpile(instance_id: String) -> void:
	## Carry everything in the output buffer to the town stockpile.
	for resource_id in _side(instance_id, "out").keys():
		var amount: int = take_output(instance_id, resource_id, get_output(instance_id, resource_id))
		if amount > 0:
			ResourceInventory.add_resource(resource_id, amount)

func flush_to_stockpile(instance_id: String) -> void:
	## Return every buffered unit to the town stockpile and forget the building.
	if not _buffers.has(instance_id):
		return
	for side in ["in", "out"]:
		var stock: Dictionary = _buffers[instance_id][side]
		for resource_id in stock.keys():
			if int(stock[resource_id]) > 0:
				ResourceInventory.add_resource(resource_id, int(stock[resource_id]))
	_buffers.erase(instance_id)

func _on_upgrade_completed(old_id: String, _new_id: String) -> void:
	## The upgraded building gets a fresh instance id; return old buffers to town.
	flush_to_stockpile(old_id)

# ── Save / Load ───────────────────────────────────────────────────────────────

func get_save_data() -> Dictionary:
	return {"buffers": _buffers.duplicate(true)}

func restore_from_save(data: Dictionary) -> void:
	_buffers = {}
	var saved: Dictionary = data.get("buffers", {})
	for iid in saved.keys():
		for side in ["in", "out"]:
			var stock: Dictionary = saved[iid].get(side, {})
			for resource_id in stock.keys():
				_add(str(iid), side, str(resource_id), int(stock[resource_id]))

func clear() -> void:
	_buffers.clear()

# ── Internal ──────────────────────────────────────────────────────────────────

func _side(instance_id: String, side: String) -> Dictionary:
	if not _buffers.has(instance_id):
		return {}
	return _buffers[instance_id][side]

func _add(instance_id: String, side: String, resource_id: String, delta: int) -> void:
	if not _buffers.has(instance_id):
		_buffers[instance_id] = {"in": {}, "out": {}}
	var stock: Dictionary = _buffers[instance_id][side]
	var new_amount: int = int(stock.get(resource_id, 0)) + delta
	if new_amount > 0:
		stock[resource_id] = new_amount
	else:
		stock.erase(resource_id)
	EventBus.building_storage_changed.emit(instance_id)
