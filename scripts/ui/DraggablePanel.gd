extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable by its title bar.
## Usage: add as child of the panel, call setup(title_node, panel_key, default_pos).
## Positions saved to UIStateManager and persisted in game saves.

## Y below which panels cannot be dragged (below the TopBar).
const TOP_MARGIN: float = 48.0

var _panel:       Control = null
var _panel_key:   String  = ""
var _dragging:    bool    = false
var _drag_origin: Vector2
var _pos_origin:  Vector2

func setup(title_node: Control, panel_key: String, default_pos: Vector2) -> void:
	_panel     = get_parent() as Control
	_panel_key = panel_key

	if _panel == null:
		push_error("DraggablePanel: parent is not a Control")
		return

	title_node.mouse_filter = Control.MOUSE_FILTER_STOP
	title_node.gui_input.connect(_on_title_input)

	# Position immediately — get_tree().root.size is available right away
	var pos := UIStateManager.get_position(panel_key, default_pos) \
		if UIStateManager.has_position(panel_key) else default_pos
	_apply_position(pos)

func _on_title_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging    = true
				_drag_origin = _get_mouse()
				_pos_origin  = _panel.position
				var p := _panel.get_parent()
				if p:
					p.move_child(_panel, p.get_child_count() - 1)
			else:
				_dragging = false
				UIStateManager.save_position(_panel_key, _panel.position)
	elif event is InputEventMouseMotion and _dragging:
		_apply_position(_pos_origin + (_get_mouse() - _drag_origin))

func _apply_position(pos: Vector2) -> void:
	if _panel == null:
		return
	var vp := _get_root_size()
	var pw  := maxf(_panel.custom_minimum_size.x, 50.0)
	var ph  := maxf(_panel.custom_minimum_size.y, 28.0)
	var cx  := clampf(pos.x, 0.0,        maxf(0.0, vp.x - pw))
	var cy  := clampf(pos.y, TOP_MARGIN, maxf(TOP_MARGIN, vp.y - ph))
	# Set via offsets so anchors don't fight us
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.offset_left   = cx
	_panel.offset_top    = cy
	_panel.offset_right  = cx + pw
	_panel.offset_bottom = cy + ph

func _get_mouse() -> Vector2:
	if _panel and _panel.get_viewport():
		return _panel.get_viewport().get_mouse_position()
	return Vector2.ZERO

func _get_root_size() -> Vector2:
	if _panel and _panel.get_tree():
		return Vector2(_panel.get_tree().root.size)
	return Vector2(1280, 720)
