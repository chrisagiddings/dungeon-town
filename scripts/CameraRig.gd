extends Camera2D
class_name CameraRig
## Isometric camera rig.
## Pan: WASD keys, arrow keys, middle-mouse drag, edge-scroll, or two-finger
##      trackpad scroll.
## Zoom: scroll wheel, trackpad pinch, or Cmd/Ctrl + two-finger scroll. Zooming
##       keeps the point under the cursor in place.
## Rotate: Q/E keys snap to 4 isometric angles (0°, 90°, 180°, 270°).
## Home: Return to center position.
##
## Dungeon mode (issue #38): rotation locked to 0°, Q/E ignored, position
## clamped to the dungeon cross-section bounds. Horizontal pan moves along a
## floor's rooms, vertical pan moves between floors. Town position, zoom and
## rotation are saved on entry and restored on exit.

# ── Constants ─────────────────────────────────────────────────────────────────
const KEY_PAN_SPEED:  float = 400.0
const EDGE_PAN_SPEED: float = 300.0
const EDGE_PAN_MARGIN: int  = 20
const PAN_GESTURE_SPEED: float = 0.0625 ## Trackpad pan speed; 1.0 follows the fingers exactly
const ZOOM_INPUT_SPEED:  float = 0.1875 ## Mouse and trackpad zoom speed; 1.0 is full speed
const ZOOM_STEP:  float = 1.12   ## Zoom multiplier per wheel notch
const PAN_GESTURE_PIXELS: float = 33.0  ## Godot reports macOS scroll deltas as points x 0.03
const PAN_GESTURE_ZOOM_STEP: float = 1.05  ## Zoom multiplier per unit of Cmd/Ctrl + scroll
const ZOOM_SETTLED: float = 0.001
const ZOOM_MIN:   float = 0.25
const ZOOM_MAX:   float = 3.0
const ZOOM_LERP:  float = 10.0
const ROTATION_ANGLES: Array[float] = [0.0, 90.0, 180.0, 270.0]
const ROTATION_LERP: float = 8.0
const HOME_POSITION: Vector2 = Vector2.ZERO

# ── State ─────────────────────────────────────────────────────────────────────
var _target_zoom: float = 1.0
var _zoom_anchored: bool = false    ## True while a zoom is holding a screen point in place
var _zoom_anchor: Vector2 = Vector2.ZERO  ## That point, in viewport coordinates
var _is_dragging: bool = false
var _rotation_index: int = 0
var _target_rotation: float = 0.0

var dungeon_mode: bool = false
var _dungeon_bounds: Rect2 = Rect2()
var _saved_town_view: Dictionary = {}  ## { position, zoom, rotation_index }

const DUNGEON_DEFAULT_ZOOM: float = 1.5
const DUNGEON_BOUNDS_MARGIN: float = 64.0
const DUNGEON_HUD_CLEARANCE: float = 120.0  ## Screen px kept clear above floor 1 for TopBar + HUD

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	zoom = Vector2.ONE
	_target_zoom = 1.0
	_rotation_index = 0
	_target_rotation = 0.0
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0

func _process(delta: float) -> void:
	_handle_keyboard_pan(delta)
	_handle_edge_pan(delta)
	# Smooth zoom interpolation
	var current_z: float = zoom.x
	var new_z: float = lerp(current_z, _target_zoom, minf(ZOOM_LERP * delta, 1.0))
	if absf(new_z - _target_zoom) < ZOOM_SETTLED:
		new_z = _target_zoom
	_set_zoom(new_z)
	if _zoom_anchored and new_z == _target_zoom:
		_end_anchored_zoom()
	# Smooth rotation interpolation
	rotation_degrees = lerp(rotation_degrees, _target_rotation, ROTATION_LERP * delta)
	if dungeon_mode:
		position = clamp_to_dungeon(position)

func _unhandled_input(event: InputEvent) -> void:
	_handle_middle_mouse_drag(event)
	_handle_scroll_zoom(event)
	_handle_trackpad(event)

# ── Pan ───────────────────────────────────────────────────────────────────────

func _handle_keyboard_pan(delta: float) -> void:
	var dir: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if dir != Vector2.ZERO:
		position += dir.normalized() * KEY_PAN_SPEED * delta / zoom.x

func _handle_edge_pan(delta: float) -> void:
	# Skip edge pan when the mouse is over any UI control
	if get_viewport().gui_get_hovered_control() != null:
		return
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var vp_size: Vector2 = get_viewport_rect().size
	var dir: Vector2 = Vector2.ZERO
	if mouse.x < EDGE_PAN_MARGIN:
		dir.x -= 1.0
	elif mouse.x > vp_size.x - EDGE_PAN_MARGIN:
		dir.x += 1.0
	if mouse.y < EDGE_PAN_MARGIN:
		dir.y -= 1.0
	elif mouse.y > vp_size.y - EDGE_PAN_MARGIN:
		dir.y += 1.0
	if dir != Vector2.ZERO:
		position += dir.normalized() * EDGE_PAN_SPEED * delta / zoom.x

func _handle_middle_mouse_drag(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging = mb.pressed
	elif event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		position -= mm.relative / zoom.x

# ── Zoom ──────────────────────────────────────────────────────────────────────

func _handle_scroll_zoom(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or _is_over_ui():
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom_at(mb.position, ZOOM_STEP)
	elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom_at(mb.position, 1.0 / ZOOM_STEP)

func _handle_trackpad(event: InputEvent) -> void:
	if not event is InputEventGesture or _is_over_ui():
		return
	if event is InputEventMagnifyGesture:
		var pinch := event as InputEventMagnifyGesture
		_zoom_at(pinch.position, pinch.factor)
		_set_zoom(_target_zoom)  # follow the fingers with no easing
	elif event is InputEventPanGesture:
		var pan := event as InputEventPanGesture
		if pan.is_command_or_control_pressed():
			_zoom_at(pan.position, pow(PAN_GESTURE_ZOOM_STEP, -pan.delta.y))
		else:
			_pan_by_gesture(pan.delta)

func _pan_by_gesture(delta: Vector2) -> void:
	# Gesture deltas are window pixels, so undo the window stretch to keep the
	# speed the same at any window size.
	var stretch: float = get_viewport().get_final_transform().get_scale().x
	position += delta * PAN_GESTURE_PIXELS * PAN_GESTURE_SPEED / (stretch * zoom.x)
	reset_smoothing()

func _zoom_at(point: Vector2, factor: float) -> void:
	## Multiply the zoom (scaled by ZOOM_INPUT_SPEED), keeping the map under `point` where it is.
	if factor <= 0.0:
		return
	_target_zoom = clampf(_target_zoom * pow(factor, ZOOM_INPUT_SPEED), ZOOM_MIN, ZOOM_MAX)
	_zoom_anchor = point
	if not _zoom_anchored:
		_zoom_anchored = true
		# Smoothing would lag behind the anchor, so take over from where the view
		# actually is and pause it until the zoom settles.
		position = get_screen_center_position()
		position_smoothing_enabled = false

func _set_zoom(value: float) -> void:
	if _zoom_anchored:
		var from_center: Vector2 = _zoom_anchor - get_viewport_rect().size * 0.5
		position += from_center / zoom.x - from_center / value
	zoom = Vector2(value, value)

func _end_anchored_zoom() -> void:
	_zoom_anchored = false
	position_smoothing_enabled = true
	reset_smoothing()

func _is_over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null

# ── Rotation ──────────────────────────────────────────────────────────────────

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		match key_event.keycode:
			KEY_Q:
				if not dungeon_mode:
					_rotate_view(-1)
			KEY_E:
				if not dungeon_mode:
					_rotate_view(1)
			KEY_HOME:
				_return_home()

func _rotate_view(direction: int) -> void:
	_rotation_index = wrapi(_rotation_index + direction, 0, 4)
	_target_rotation = ROTATION_ANGLES[_rotation_index]

func get_current_rotation_angle() -> float:
	return ROTATION_ANGLES[_rotation_index]

# ── Home ──────────────────────────────────────────────────────────────────────

func _return_home() -> void:
	## Smoothly return camera to center position and default zoom.
	if _zoom_anchored:
		_end_anchored_zoom()
	if dungeon_mode:
		position = _dungeon_home()
		_target_zoom = DUNGEON_DEFAULT_ZOOM
		return
	position = HOME_POSITION
	_target_zoom = 1.0
	_rotation_index = 0
	_target_rotation = 0.0

# ── Dungeon mode ──────────────────────────────────────────────────────────────

func set_dungeon_mode(enabled: bool, bounds: Rect2 = Rect2()) -> void:
	if enabled == dungeon_mode:
		return
	if _zoom_anchored:
		_end_anchored_zoom()
	dungeon_mode = enabled
	if enabled:
		_saved_town_view = {
			"position": position,
			"zoom": _target_zoom,
			"rotation_index": _rotation_index,
		}
		_dungeon_bounds = bounds
		_rotation_index = 0
		_target_rotation = 0.0
		rotation_degrees = 0.0
		_target_zoom = DUNGEON_DEFAULT_ZOOM
		position = _dungeon_home()
	else:
		position = _saved_town_view.get("position", HOME_POSITION)
		_target_zoom = float(_saved_town_view.get("zoom", 1.0))
		_rotation_index = int(_saved_town_view.get("rotation_index", 0))
		_target_rotation = ROTATION_ANGLES[_rotation_index]
		rotation_degrees = _target_rotation
	reset_smoothing()

func _dungeon_home() -> Vector2:
	## Start of floor 1: left edge of the dungeon, top floor.
	if _dungeon_bounds.size == Vector2.ZERO:
		return _dungeon_bounds.position
	var view_half: Vector2 = get_viewport_rect().size * 0.5 / DUNGEON_DEFAULT_ZOOM
	var hud_offset := Vector2(0.0, DUNGEON_HUD_CLEARANCE / DUNGEON_DEFAULT_ZOOM)
	return clamp_to_dungeon(_dungeon_bounds.position + view_half - hud_offset)

func clamp_to_dungeon(p: Vector2) -> Vector2:
	if _dungeon_bounds.size == Vector2.ZERO:
		return p
	var r := _dungeon_bounds.grow(DUNGEON_BOUNDS_MARGIN)
	return Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
