extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable by its title bar area.
##
## Uses _unhandled_input so button clicks are NOT treated as drags — buttons
## consume their events before _unhandled_input sees them.
## Drag zone = the top DRAG_HEIGHT pixels of the panel.
##
## Positions saved to UIStateManager and persisted in game saves.

const TOP_MARGIN:  float = 48.0   ## Below the TopBar — panels can't go above this
const DRAG_HEIGHT: float = 32.0   ## Pixels from top of panel that act as the drag handle

var _panel:       Control = null
var _panel_key:   String  = ""
var _default_pos: Vector2
var _dragging:    bool    = false
var _drag_origin: Vector2
var _pos_origin:  Vector2
var _positioned:  bool    = false

func setup(panel_key: String, default_pos: Vector2) -> void:
	_panel       = get_parent() as Control
	_panel_key   = panel_key
	_default_pos = default_pos
	if _panel == null:
		push_error("DraggablePanel: parent is not a Control")
		return
	# MOUSE_FILTER_STOP (PanelContainer default) silently swallows events so
	# _unhandled_input never fires. PASS lets events through to _unhandled_input
	# while child buttons (STOP) still consume their own clicks correctly.
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	set_process(true)
	set_process_unhandled_input(true)

func _process(_delta: float) -> void:
	if _positioned or _panel == null:
		set_process(false)
		return
	var vp := _get_vp_size()
	if vp.x < 100:
		return  # not ready yet — retry next frame
	_positioned = true
	set_process(false)

	var pos := _default_pos
	if UIStateManager.has_position(_panel_key):
		var saved := UIStateManager.get_position(_panel_key)
		# Reject positions that are clearly from a broken session (stuck at 0,TOP_MARGIN)
		var looks_broken := saved.x < 10.0 and saved.y < TOP_MARGIN + 10.0
		if not looks_broken:
			pos = saved
	_apply_position(pos)

func _unhandled_input(event: InputEvent) -> void:
	if _panel == null or not _panel.visible:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if _in_drag_zone(mb.global_position):
				_dragging    = true
				_drag_origin = mb.global_position
				_pos_origin  = _panel.position
				get_viewport().set_input_as_handled()
				# Bring panel to front
				var p := _panel.get_parent()
				if p:
					p.move_child(_panel, p.get_child_count() - 1)
		else:
			if _dragging:
				_dragging = false
				UIStateManager.save_position(_panel_key, _panel.position)
				get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_apply_position(_pos_origin + (mm.global_position - _drag_origin))
		get_viewport().set_input_as_handled()

func _in_drag_zone(point: Vector2) -> bool:
	## Returns true if point is within the top DRAG_HEIGHT pixels of the panel.
	var r := _panel.get_global_rect()
	var drag_rect := Rect2(r.position, Vector2(r.size.x, DRAG_HEIGHT))
	return drag_rect.has_point(point)

func _apply_position(pos: Vector2) -> void:
	if _panel == null:
		return
	var vp := _get_vp_size()
	var pw  := maxf(_panel.custom_minimum_size.x, 50.0)
	var ph  := maxf(_panel.custom_minimum_size.y, 28.0)
	var cx  := clampf(pos.x, 0.0,        maxf(0.0, vp.x - pw))
	var cy  := clampf(pos.y, TOP_MARGIN, maxf(TOP_MARGIN, vp.y - ph))
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.offset_left   = cx
	_panel.offset_top    = cy
	_panel.offset_right  = cx + pw
	_panel.offset_bottom = cy + ph

func _get_vp_size() -> Vector2:
	if _panel and _panel.get_viewport():
		var r := _panel.get_viewport().get_visible_rect()
		if r.size.x > 100:
			return r.size
	if _panel and _panel.get_tree():
		var s := Vector2(_panel.get_tree().root.size)
		if s.x > 100:
			return s
	return Vector2(1280, 720)
