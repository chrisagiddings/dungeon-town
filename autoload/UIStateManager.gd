extends Node
## UIStateManager — persists UI panel positions and minimized states across sessions.
## Saved as part of the game save file so the layout survives reloads.

var _positions: Dictionary  = {}   ## panel_key → Vector2
var _minimized: Dictionary  = {}   ## panel_key → bool

# ── Public API ────────────────────────────────────────────────────────────────

func save_position(key: String, pos: Vector2) -> void:
	_positions[key] = pos

func get_position(key: String, default: Vector2 = Vector2.ZERO) -> Vector2:
	return _positions.get(key, default)

func has_position(key: String) -> bool:
	return _positions.has(key)

func save_minimized(key: String, minimized: bool) -> void:
	_minimized[key] = minimized

func get_minimized(key: String, default: bool = false) -> bool:
	return _minimized.get(key, default)

func clear() -> void:
	_positions.clear()
	_minimized.clear()

# ── Save / Load ───────────────────────────────────────────────────────────────

func get_save_data() -> Dictionary:
	var positions_raw: Dictionary = {}
	for key in _positions.keys():
		positions_raw[key] = [_positions[key].x, _positions[key].y]
	return {
		"positions": positions_raw,
		"minimized": _minimized.duplicate(),
	}

func restore_from_save(data: Dictionary) -> void:
	_positions.clear()
	_minimized.clear()
	var pos_raw: Dictionary = data.get("positions", {})
	for key in pos_raw.keys():
		var arr: Array = pos_raw[key]
		_positions[str(key)] = Vector2(float(arr[0]), float(arr[1]))
	var min_raw: Dictionary = data.get("minimized", {})
	for key in min_raw.keys():
		_minimized[str(key)] = bool(min_raw[key])
