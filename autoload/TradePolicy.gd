extends Node
## TradePolicy — per-resource import/export settings.
##
## Import default: true for importable resources, false for non-importable.
## Export default: false (no export system yet — see issue #159).
##
## These settings are player-controlled via the StockpilePanel toggles.
## The global GameState.imports_enabled still acts as a master override.

var _import_enabled: Dictionary = {}   # resource_id → bool
var _export_enabled: Dictionary = {}   # resource_id → bool

## Stockpile targets (#160): resource_id → int minimum stock level (absent = no target).
var _target_qty: Dictionary = {}
## Global toggle: when true, producers pause once every output is at its target.
var production_pause_enabled: bool = true

# ── Public API ────────────────────────────────────────────────────────────────

func can_import(resource_id: String) -> bool:
	## True if the player has import enabled for this resource AND the
	## resource is importable in principle. Does NOT check GameState.imports_enabled
	## — that global gate is checked separately in ImportManager.
	if not ResourceInventory.is_importable(resource_id):
		return false
	return _import_enabled.get(resource_id, true)  # default: enabled for importables

func can_export(resource_id: String) -> bool:
	## True if the player has export enabled for this resource.
	## Export mechanic not yet implemented — see issue #159.
	return _export_enabled.get(resource_id, false)

func set_import(resource_id: String, enabled: bool) -> void:
	_import_enabled[resource_id] = enabled

func set_export(resource_id: String, enabled: bool) -> void:
	_export_enabled[resource_id] = enabled

func toggle_import(resource_id: String) -> bool:
	var new_val: bool = not can_import(resource_id)
	set_import(resource_id, new_val)
	return new_val

func toggle_export(resource_id: String) -> bool:
	var new_val: bool = not can_export(resource_id)
	set_export(resource_id, new_val)
	return new_val

# ── Stockpile targets (#160) ─────────────────────────────────────────────────

func get_target(resource_id: String) -> int:
	## Target quantity for resource_id, or 0 when no target is set.
	return int(_target_qty.get(resource_id, 0))

func set_target(resource_id: String, qty: int) -> void:
	## Set a target quantity. qty <= 0 clears the target.
	if qty <= 0:
		_target_qty.erase(resource_id)
	else:
		_target_qty[resource_id] = qty

func has_target(resource_id: String) -> bool:
	return get_target(resource_id) > 0

func get_targets() -> Dictionary:
	return _target_qty.duplicate()

func is_at_target(resource_id: String) -> bool:
	## True when a target is set and current stock has reached it.
	var target: int = get_target(resource_id)
	return target > 0 and ResourceInventory.get_amount(resource_id) >= target

func target_shortfall(resource_id: String) -> int:
	## Units needed to reach the target (0 when no target or already at it).
	var target: int = get_target(resource_id)
	if target <= 0:
		return 0
	return maxi(0, target - ResourceInventory.get_amount(resource_id))

# ── Save / Load ───────────────────────────────────────────────────────────────

func get_save_data() -> Dictionary:
	return {
		"import": _import_enabled.duplicate(),
		"export": _export_enabled.duplicate(),
		"targets": _target_qty.duplicate(),
		"pause_enabled": production_pause_enabled,
	}

func restore_from_save(data: Dictionary) -> void:
	_import_enabled = {}
	_export_enabled = {}
	_target_qty = {}
	production_pause_enabled = bool(data.get("pause_enabled", true))
	for k in data.get("targets", {}).keys():
		set_target(str(k), int(data["targets"][k]))
	for k in data.get("import", {}).keys():
		_import_enabled[str(k)] = bool(data["import"][k])
	for k in data.get("export", {}).keys():
		_export_enabled[str(k)] = bool(data["export"][k])

func clear() -> void:
	_import_enabled.clear()
	_export_enabled.clear()
	_target_qty.clear()
	production_pause_enabled = true
