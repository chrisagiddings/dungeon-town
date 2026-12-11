extends Node2D
class_name BuildingPlacer
## Handles two mutually exclusive input modes:
##   Placement mode — preview + confirm/cancel a new building
##   Selection mode — click an occupied tile to select its building

# ── Constants ─────────────────────────────────────────────────────────────────
const TILE_W: int = 64
const TILE_H: int = 32
const COLOR_VALID:          Color = Color(0.2, 1.0, 0.3, 0.55)
const COLOR_INVALID:        Color = Color(1.0, 0.2, 0.2, 0.55)
const COLOR_BORDER_VALID:   Color = Color(0.1, 0.9, 0.2, 0.9)
const COLOR_BORDER_INVALID: Color = Color(0.9, 0.1, 0.1, 0.9)
const COLOR_SELECTED_FILL:  Color = Color(1.0, 1.0, 0.3, 0.30)
const COLOR_SELECTED_BORDER: Color = Color(1.0, 0.9, 0.1, 0.9)

# ── State ─────────────────────────────────────────────────────────────────────
var _active_data:     BuildingData = null
var _preview_origin:  Vector2i     = Vector2i(-1, -1)
var _is_valid:        bool         = false
var _selected_instance: String     = ""
var _grid:      BuildingGrid = null
var _road_grid: RoadGrid     = null
var _terrain:   TerrainGrid  = null

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	# Road painting and building placement are mutually exclusive (#235)
	EventBus.road_mode_entered.connect(_on_road_mode_entered)
	await get_tree().process_frame
	_grid      = get_parent().get_node_or_null("BuildingGrid") as BuildingGrid
	_road_grid = get_parent().get_node_or_null("RoadGrid")     as RoadGrid
	_terrain   = get_parent().get_node_or_null("TerrainGrid")  as TerrainGrid
	if _grid == null:
		push_error("BuildingPlacer: BuildingGrid sibling not found")
	if _terrain == null:
		push_error("BuildingPlacer: TerrainGrid sibling not found")
	EventBus.building_deselected.connect(_on_building_deselected)
	EventBus.building_demolished.connect(_on_building_demolished)

func _process(_delta: float) -> void:
	if not is_placing():
		return
	var tile := _mouse_to_tile()
	if tile != _preview_origin:
		_preview_origin = tile
		_is_valid = _grid.can_place(_preview_origin, _active_data.footprint) \
			and not _has_road_conflict(_preview_origin, _active_data.footprint) \
			and not _exceeds_instance_limit(_active_data)
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		if event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and ke.keycode == KEY_ESCAPE:
				if is_placing():
					_cancel_placement()
					get_viewport().set_input_as_handled()
				elif _selected_instance != "":
					EventBus.building_deselected.emit()
					get_viewport().set_input_as_handled()
		return

	var mb := event as InputEventMouseButton
	if not mb.pressed:
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		if is_placing():
			if _is_valid:
				_confirm_placement()
				get_viewport().set_input_as_handled()
		else:
			_handle_selection_click()
			get_viewport().set_input_as_handled()

	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		if is_placing():
			_cancel_placement()
			get_viewport().set_input_as_handled()

func _draw() -> void:
	# Placement preview
	if is_placing() and _preview_origin != Vector2i(-1, -1):
		var fill   := COLOR_VALID   if _is_valid else COLOR_INVALID
		var border := COLOR_BORDER_VALID if _is_valid else COLOR_BORDER_INVALID
		for row in range(_active_data.footprint.y):
			for col in range(_active_data.footprint.x):
				_draw_iso_tile(_iso_to_screen(_preview_origin + Vector2i(col, row)), fill, border)

	# Selection highlight
	if _selected_instance != "":
		var p := _grid.get_placement_for_instance(_selected_instance)
		if not p.is_empty():
			var p_origin:    Vector2i = p["origin"]
			var p_footprint: Vector2i = p["footprint"]
			for row in range(p_footprint.y):
				for col in range(p_footprint.x):
					var tile: Vector2i = p_origin + Vector2i(col, row)
					_draw_iso_tile(_iso_to_screen(tile), COLOR_SELECTED_FILL, COLOR_SELECTED_BORDER)

# ── Public API ────────────────────────────────────────────────────────────────

func enter_placement_mode(data: BuildingData) -> void:
	_selected_instance = ""
	_active_data       = data
	_preview_origin    = Vector2i(-1, -1)
	_is_valid          = false
	queue_redraw()
	EventBus.building_placement_started.emit(data)
	EventBus.debug_log_message.emit(
		"Placement mode: %s (%dx%d)" % [data.display_name, data.footprint.x, data.footprint.y]
	)

func exit_placement_mode() -> void:
	_active_data    = null
	_preview_origin = Vector2i(-1, -1)
	_is_valid       = false
	queue_redraw()

func is_placing() -> bool:
	return _active_data != null

# ── Internal ──────────────────────────────────────────────────────────────────

func _handle_selection_click() -> void:
	var tile        := _mouse_to_tile()
	var instance_id := _grid.get_occupant(tile)
	if instance_id != "":
		# Building takes priority
		if instance_id == _selected_instance:
			return
		_selected_instance = instance_id
		queue_redraw()
		EventBus.road_tile_deselected.emit()
		EventBus.building_selected.emit(instance_id)
		EventBus.debug_log_message.emit("Selected: %s" % instance_id)
	elif _road_grid != null and _road_grid.has_road(tile):
		# Road tile — dismiss building selection if any
		if _selected_instance != "":
			_selected_instance = ""
			queue_redraw()
			EventBus.building_deselected.emit()
		EventBus.road_tile_selected.emit(tile)
		EventBus.debug_log_message.emit("Road tile selected: %s" % tile)
	else:
		# Empty ground — clear everything
		if _selected_instance != "":
			EventBus.building_deselected.emit()
		EventBus.road_tile_deselected.emit()

func _on_road_mode_entered() -> void:
	if is_placing():
		_cancel_placement()

func _on_building_deselected() -> void:
	_selected_instance = ""
	queue_redraw()

func _on_building_demolished(instance_id: String) -> void:
	if _selected_instance == instance_id:
		_selected_instance = ""
		queue_redraw()

func _confirm_placement() -> void:
	var instance_id := _grid.reserve(
		_preview_origin, _active_data.footprint, _active_data.id, _active_data.category
	)
	EventBus.debug_log_message.emit("Placed: %s at %s" % [_active_data.display_name, _preview_origin])
	if _active_data.construction_days > 0:
		var manager: UpgradeManager = get_tree().root.find_child("UpgradeManager", true, false)
		if manager:
			manager.start_new_construction(instance_id, _active_data.construction_days)
	exit_placement_mode()

func _cancel_placement() -> void:
	EventBus.building_placement_cancelled.emit()
	EventBus.debug_log_message.emit("Placement cancelled")
	exit_placement_mode()

func _exceeds_instance_limit(data: BuildingData) -> bool:
	if data.max_instances <= 0:
		return false
	var count: int = 0
	for p in _grid.get_placements():
		if p["data_id"] == data.id:
			count += 1
	return count >= data.max_instances

func _has_road_conflict(origin: Vector2i, footprint: Vector2i) -> bool:
	if _road_grid == null:
		return false
	for tile in _grid.get_tiles(origin, footprint):
		if _road_grid.has_road(tile):
			return true
	return false

func _mouse_to_tile() -> Vector2i:
	return _terrain.screen_to_iso(_terrain.to_local(get_global_mouse_position()))

func _draw_iso_tile(center: Vector2, fill: Color, border: Color) -> void:
	var pts := _tile_polygon(center)
	draw_colored_polygon(pts, fill)
	draw_polyline(pts, border, 2.0)

func _tile_polygon(center: Vector2) -> PackedVector2Array:
	var hw: float = TILE_W * 0.5
	var hh: float = TILE_H * 0.5
	return PackedVector2Array([
		Vector2(center.x,       center.y - hh),
		Vector2(center.x + hw,  center.y),
		Vector2(center.x,       center.y + hh),
		Vector2(center.x - hw,  center.y),
		Vector2(center.x,       center.y - hh),
	])

func _iso_to_screen(tile: Vector2i) -> Vector2:
	return Vector2(
		float(tile.x - tile.y) * float(TILE_W) * 0.5,
		float(tile.x + tile.y) * float(TILE_H) * 0.5
	)
