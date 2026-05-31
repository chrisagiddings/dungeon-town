extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable by its title bar.
## Usage: add as child of the panel, call setup(title_node, panel_key, default_pos).
## Positions saved to UIStateManager and persisted in game saves.
##
## Panels are clamped to remain below the TopBar and within the viewport.

## Pixels below the top bar that panels are not allowed to go above.
## Matches TopBarUI.custom_minimum_size.y (36) + a small margin.
const TOP_MARGIN: float = 44.0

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

	title_node.mouse_filter = Control.MOUSE_FILTER_STOP
	title_node.gui_input.connect(_on_title_input)

	# Defer initial positioning — viewport rect is unreliable during _ready()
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
				# Bring panel to front within its parent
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
	var vp_size: Vector2 = _get_viewport_size()
	var panel_size: Vector2 = _panel.size if _panel.size != Vector2.ZERO else _panel.custom_minimum_size
	var clamped := Vector2(
		clampf(pos.x, 0.0, maxf(0.0, vp_size.x - panel_size.x)),
		clampf(pos.y, TOP_MARGIN, maxf(TOP_MARGIN, vp_size.y - 30.0))
	)
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = clamped

func _get_mouse() -> Vector2:
	if _panel and _panel.get_viewport():
		return _panel.get_viewport().get_mouse_position()
	return Vector2.ZERO

func _get_viewport_size() -> Vector2:
	if _panel and _panel.get_viewport():
		return _panel.get_viewport().get_visible_rect().size
	return Vector2(1280, 720)
