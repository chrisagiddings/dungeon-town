extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable.
## Drag anywhere on the panel background (not on buttons/inputs).
## Positions saved to UIStateManager and persisted in game saves.

## Y floor — panels cannot be dragged above the TopBar.
const TOP_MARGIN: float = 48.0

var _panel:       Control = null
var _panel_key:   String  = ""
var _default_pos: Vector2
var _dragging:    bool    = false
var _drag_origin: Vector2
var _pos_origin:  Vector2
var _positioned:  bool    = false  ## true once we've applied the first position

func setup(panel_key: String, default_pos: Vector2) -> void:
	_panel       = get_parent() as Control
	_panel_key   = panel_key
	_default_pos = default_pos

	if _panel == null:
		push_error("DraggablePanel: parent is not a Control")
		return

	# Receive mouse events on the panel background
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.gui_input.connect(_on_panel_input)

func _ready() -> void:
	# Position on first frame after layout, by which time the viewport is valid
	set_process(true)

func _process(_delta: float) -> void:
	if _positioned or _panel == null:
		set_process(false)
		return
	var vp := _get_viewport_size()
	if vp.x < 100:
		return  # viewport not ready yet — try next frame
	_positioned = true
	set_process(false)
	var pos := UIStateManager.get_position(_panel_key, _default_pos) \
		if UIStateManager.has_position(_panel_key) else _default_pos
	_apply_position(pos)

func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging    = true
				_drag_origin = mb.global_position
				_pos_origin  = _panel.position
				var p := _panel.get_parent()
				if p:
					p.move_child(_panel, p.get_child_count() - 1)
				_panel.accept_event()
			else:
				if _dragging:
					_dragging = false
					UIStateManager.save_position(_panel_key, _panel.position)
					_panel.accept_event()

	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_apply_position(_pos_origin + (mm.global_position - _drag_origin))
		_panel.accept_event()

func _apply_position(pos: Vector2) -> void:
	if _panel == null:
		return
	var vp := _get_viewport_size()
	var pw  := maxf(_panel.custom_minimum_size.x, 50.0)
	var ph  := maxf(_panel.custom_minimum_size.y, 28.0)
	var cx  := clampf(pos.x, 0.0,        maxf(0.0, vp.x - pw))
	var cy  := clampf(pos.y, TOP_MARGIN, maxf(TOP_MARGIN, vp.y - ph))
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.offset_left   = cx
	_panel.offset_top    = cy
	_panel.offset_right  = cx + pw
	_panel.offset_bottom = cy + ph

func _get_viewport_size() -> Vector2:
	if _panel == null:
		return Vector2(1280, 720)
	# Try multiple sources — CanvasLayer children need root.content_scale_size or similar
	var vp := _panel.get_viewport()
	if vp:
		var r := vp.get_visible_rect()
		if r.size.x > 100:
			return r.size
	if _panel.get_tree():
		var s := Vector2(_panel.get_tree().root.size)
		if s.x > 100:
			return s
	return Vector2(1280, 720)
