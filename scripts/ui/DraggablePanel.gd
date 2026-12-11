extends Node
class_name DraggablePanel
## Makes a parent PanelContainer draggable.
##
## On first show (no saved position), the panel is positioned using
## Godot anchors so it works at any viewport size. On first drag, it
## switches to absolute offset coords and saves the position.
##
## Drag zone = top DRAG_HEIGHT pixels of the panel.
## Panel cannot be dragged above TOP_MARGIN (below the TopBar).

const TOP_MARGIN:  float = 48.0
const DRAG_HEIGHT: float = 32.0

enum Anchor { BOTTOM_RIGHT, TOP_LEFT, TOP_RIGHT, CENTER }

var _panel:       Control = null
var _panel_key:   String  = ""
var _anchor_hint: Anchor  = Anchor.BOTTOM_RIGHT
var _dragging:    bool    = false
var _drag_origin: Vector2
var _pos_origin:  Vector2
var _initialised: bool    = false
var _absolute:    bool    = false   ## True once placed at fixed pixel coordinates

func setup(panel_key: String, anchor_hint: Anchor = Anchor.BOTTOM_RIGHT) -> void:
	_panel       = get_parent() as Control
	_panel_key   = panel_key
	_anchor_hint = anchor_hint
	if _panel == null:
		push_error("DraggablePanel: parent is not a Control")
		return
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	set_process_input(true)          # _input fires before the GUI system
	set_process_unhandled_input(false)
	# Defer initial placement one frame so layout is complete
	call_deferred("_place_initial")
	if not _panel.get_viewport().size_changed.is_connected(_on_viewport_resized):
		_panel.get_viewport().size_changed.connect(_on_viewport_resized)

func _place_initial() -> void:
	if _panel == null or _initialised:
		return
	_initialised = true

	if UIStateManager.has_position(_panel_key):
		var saved := UIStateManager.get_position(_panel_key)
		# Reject positions stuck at 0,TOP_MARGIN from broken prior sessions
		if not (saved.x < 10.0 and saved.y < TOP_MARGIN + 10.0):
			_apply_absolute(saved)
			return

	# No valid saved position — use anchor-based initial placement
	_apply_anchor_default()

func _on_viewport_resized() -> void:
	## Anchored panels follow the window by themselves; absolute ones must be
	## pulled back in if the window shrank past them.
	if _panel != null and _absolute:
		_apply_absolute(_panel.position)

func _apply_anchor_default() -> void:
	## Place using Godot anchors so the position is correct at any viewport size.
	## The panel stays anchor-based until the user first drags it.
	match _anchor_hint:
		Anchor.BOTTOM_RIGHT:
			_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			_panel.offset_right  = -10
			_panel.offset_bottom = -10
			_panel.offset_left   = -10 - _panel.custom_minimum_size.x
			_panel.offset_top    = -10 - _panel.custom_minimum_size.y
		Anchor.TOP_LEFT:
			_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
			_panel.offset_left   = 10
			_panel.offset_top    = int(TOP_MARGIN) + 10
			_panel.offset_right  = 10 + _panel.custom_minimum_size.x
			_panel.offset_bottom = int(TOP_MARGIN) + 10 + _panel.custom_minimum_size.y
		Anchor.TOP_RIGHT:
			_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_panel.offset_right  = -10
			_panel.offset_top    = int(TOP_MARGIN) + 10
			_panel.offset_left   = -10 - _panel.custom_minimum_size.x
			_panel.offset_bottom = int(TOP_MARGIN) + 10 + _panel.custom_minimum_size.y
		Anchor.CENTER:
			_panel.set_anchors_preset(Control.PRESET_CENTER)
			var hw := _panel.custom_minimum_size.x * 0.5
			var hh := _panel.custom_minimum_size.y * 0.5
			_panel.offset_left   = -hw
			_panel.offset_right  =  hw
			_panel.offset_top    = -hh
			_panel.offset_bottom =  hh

func _apply_absolute(pos: Vector2) -> void:
	## Switch to TOP_LEFT anchors and place at exact pixel coordinates.
	## Called once a valid saved position exists or after first drag.
	_absolute = true
	var vp   := _get_vp_size()
	var pw   := maxf(_panel.custom_minimum_size.x, 50.0)
	var ph   := maxf(_panel.custom_minimum_size.y, 28.0)
	var cx   := clampf(pos.x, 0.0,        maxf(0.0, vp.x - pw))
	var cy   := clampf(pos.y, TOP_MARGIN, maxf(TOP_MARGIN, vp.y - ph))
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.offset_left   = cx
	_panel.offset_top    = cy
	_panel.offset_right  = cx + pw
	_panel.offset_bottom = cy + ph

func _input(event: InputEvent) -> void:
	## _input fires BEFORE the GUI system — we can intercept title-bar clicks
	## here and prevent them reaching _unhandled_input or gui_input.
	if _panel == null or not _panel.visible:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if not _in_drag_zone(mb.global_position):
				return
			# Don't start drag if the user is clicking a STOP-filtered control
			# (button, text input, etc.) — check what the GUI thinks is hovered.
			var hovered := get_viewport().gui_get_hovered_control()
			if hovered != null and hovered.mouse_filter == Control.MOUSE_FILTER_STOP:
				return
			# Convert anchor-based rect to absolute on first drag
			if _panel.anchor_right != 0.0 or _panel.anchor_bottom != 0.0:
				_apply_absolute(_panel.get_global_rect().position)
			_dragging    = true
			_drag_origin = mb.global_position
			_pos_origin  = _panel.position
			var p := _panel.get_parent()
			if p:
				p.move_child(_panel, p.get_child_count() - 1)
			get_viewport().set_input_as_handled()
		else:
			if _dragging:
				_dragging = false
				UIStateManager.save_position(_panel_key, _panel.position)
				get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and _dragging:
		_apply_absolute(_pos_origin + (event.global_position - _drag_origin))
		get_viewport().set_input_as_handled()

func _in_drag_zone(point: Vector2) -> bool:
	var r := _panel.get_global_rect()
	return Rect2(r.position, Vector2(r.size.x, DRAG_HEIGHT)).has_point(point)

func _get_vp_size() -> Vector2:
	if _panel and _panel.get_viewport():
		var r := _panel.get_viewport().get_visible_rect()
		if r.size.x > 100:
			return r.size
	return Vector2(1280, 720)
