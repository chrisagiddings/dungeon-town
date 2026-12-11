extends Node
## ShortageTracker — maintains the live list of halted buildings.
##
## Listens to production_halted (add) and production_tick (clear) to keep
## an up-to-date set of buildings that cannot produce. The TopBar badge
## and ShortagePanel read from this autoload.

## { instance_id: String → missing_resource_id: String }
var _shortages: Dictionary = {}

func _ready() -> void:
	EventBus.production_halted.connect(_on_production_halted)
	EventBus.production_tick.connect(_on_production_tick)
	EventBus.production_paused.connect(_on_production_paused)
	EventBus.production_output_full.connect(_on_production_paused)
	EventBus.building_demolished.connect(_on_building_removed)
	EventBus.building_construction_cancelled.connect(_on_building_removed)
	EventBus.building_toggled.connect(_on_building_toggled)
	EventBus.game_loaded.connect(func(_s): clear())
	EventBus.debug_log_message.emit("ShortageTracker: ready")

# ── Public API ────────────────────────────────────────────────────────────────

func get_shortages() -> Dictionary:
	return _shortages.duplicate()

func shortage_count() -> int:
	return _shortages.size()

func is_in_shortage(instance_id: String) -> bool:
	return _shortages.has(instance_id)

func get_missing_resource(instance_id: String) -> String:
	return _shortages.get(instance_id, "")

func clear() -> void:
	_shortages.clear()

# ── Handlers ──────────────────────────────────────────────────────────────────

func _on_production_halted(instance_id: String, missing_resource_id: String) -> void:
	_shortages[instance_id] = missing_resource_id

func _on_production_tick(instance_id: String, _outputs: Dictionary) -> void:
	if _shortages.has(instance_id):
		_shortages.erase(instance_id)
		EventBus.shortage_cleared.emit(instance_id)

func _on_production_paused(instance_id: String, _resource_id: String) -> void:
	## A target-paused building is at capacity, not short — clear any old shortage (#160).
	_on_production_tick(instance_id, {})

func _on_building_removed(instance_id: String) -> void:
	if _shortages.has(instance_id):
		_shortages.erase(instance_id)
		EventBus.shortage_cleared.emit(instance_id)

func _on_building_toggled(instance_id: String, enabled: bool) -> void:
	## When a building is disabled, any active shortage is moot — clear it.
	if not enabled and _shortages.has(instance_id):
		_shortages.erase(instance_id)
		EventBus.shortage_cleared.emit(instance_id)
