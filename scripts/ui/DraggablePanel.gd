extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable by its title bar.
## Usage: add as child of the panel, call setup(title_node, panel_key, default_pos).
##
## Positions are saved to UIStateManager and persisted in game saves.

var _panel:       Control = null
var _panel_key:   String  = ""
var _dragging:    bool    = false
var _drag_origin: Vector2          ## mouse position when drag started
var _pos_origin:  Vector2          ## panel position when drag started

func setup(title_node: Control, panel_key: String, default_pos: Vector2) -> void:
	_panel     = get_parent() as Control
	_panel_key = panel_key

	if _panel == null:
		push_error("DraggablePanel: parent is not a Control")
		return

	# Restore saved position, or use the provided default
	if UIStateManager.has_position(panel_key):
		_apply_position(UIStateManager.get_position(panel_key))
	else:
		_apply_position(default_pos)

	# Attach drag input to the title bar
	title_node.mouse_filter = Control.MOUSE_FILTER_STOP
	title_node.gui_input.connect(_on_title_input)

func _on_title_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging    = true
				_drag_origin = _panel.get_viewport().get_mouse_position()
				_pos_origin  = _panel.position
				# Bring to front
				_panel.get_parent().move_child(_panel, _panel.get_parent().get_child_count() - 1)
			else:
				_dragging = false
				UIStateManager.save_position(_panel_key, _panel.position)

	elif event is InputEventMouseMotion and _dragging:
		var mouse: Vector2 = _panel.get_viewport().get_mouse_position()
		var new_pos: Vector2 = _pos_origin + (mouse - _drag_origin)
		_apply_position(new_pos)

func _apply_position(pos: Vector2) -> void:
	if _panel == null:
		return
	# Clamp to viewport so panel can't be dragged off-screen
	var vp := _panel.get_viewport_rect()
	var clamped := Vector2(
		clampf(pos.x, 0.0, vp.size.x - 50.0),
		clampf(pos.y, 0.0, vp.size.y - 30.0)
	)
	# Override any anchor preset by setting position directly
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = clamped
