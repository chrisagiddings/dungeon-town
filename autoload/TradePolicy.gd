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

# ── Save / Load ───────────────────────────────────────────────────────────────

func get_save_data() -> Dictionary:
	return {
		"import": _import_enabled.duplicate(),
		"export": _export_enabled.duplicate(),
	}

func restore_from_save(data: Dictionary) -> void:
	_import_enabled = {}
	_export_enabled = {}
	for k in data.get("import", {}).keys():
		_import_enabled[str(k)] = bool(data["import"][k])
	for k in data.get("export", {}).keys():
		_export_enabled[str(k)] = bool(data["export"][k])

func clear() -> void:
	_import_enabled.clear()
	_export_enabled.clear()
