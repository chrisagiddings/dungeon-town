extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable by its title bar.
## Usage: add as child of the panel, call setup(title_node, panel_key, default_pos).
## Positions saved to UIStateManager and persisted in game saves.
##
## Panels are clamped to stay within viewport and below the TopBar.

## Height of the TopBar — panels cannot be dragged above this Y value.
const TOP_MARGIN: float = 48.0

var _panel:       Control = null
var _panel_key:   String  = ""
var _default_pos: Vector2
var _dragging:    bool    = false
var _drag_origin: Vector2
var _pos_origin:  Vector2

func setup(title_node: Control, panel_key: String, default_pos: Vector2) -> void:
	_panel       = get_parent() as Control
	_panel_key   = panel_key
	_default_pos = default_pos

	if _panel == null:
		push_error("DraggablePanel: parent is not a Control")
		return

	# Switch to absolute positioning now — before deferred init fires
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)

	title_node.mouse_filter = Control.MOUSE_FILTER_STOP
	title_node.gui_input.connect(_on_title_input)

	# Use call_deferred so panel layout completes before we read its size
	call_deferred("_init_position")

func _init_position() -> void:
	var pos: Vector2
	if UIStateManager.has_position(_panel_key):
		pos = UIStateManager.get_position(_panel_key)
	else:
		pos = _default_pos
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
	var vp_size: Vector2  = _get_root_size()
	var panel_w: float    = maxf(maxf(_panel.size.x, _panel.custom_minimum_size.x), 50.0)
	var panel_h: float    = maxf(maxf(_panel.size.y, _panel.custom_minimum_size.y), 28.0)
	var clamped := Vector2(
		clampf(pos.x, 0.0,        maxf(0.0, vp_size.x - panel_w)),
		clampf(pos.y, TOP_MARGIN, maxf(TOP_MARGIN, vp_size.y - panel_h))
	)
	_panel.position = clamped

func _get_mouse() -> Vector2:
	if _panel and _panel.get_viewport():
		return _panel.get_viewport().get_mouse_position()
	return Vector2.ZERO

func _get_root_size() -> Vector2:
	## get_tree().root.size is available immediately — unlike get_viewport_rect()
	## which returns zero during early init inside a CanvasLayer.
	if _panel and _panel.get_tree():
		return Vector2(_panel.get_tree().root.size)
	return Vector2(1280, 720)
