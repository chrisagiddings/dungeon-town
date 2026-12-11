extends GutTest
## Unit tests for mouse and trackpad zoom and pan (#178).

const POINT: Vector2 = Vector2(900, 200)

var _viewport: SubViewport
var _cam: CameraRig

func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 720)
	_viewport.handle_input_locally = true
	add_child_autofree(_viewport)
	_cam = CameraRig.new()
	_viewport.add_child(_cam)
	_hover(POINT)
	await wait_process_frames(3)

func _hover(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	_viewport.push_input(e)

func _wheel(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = POINT
	e.global_position = POINT
	_viewport.push_input(e)

func _pinch(factor: float) -> void:
	var e := InputEventMagnifyGesture.new()
	e.position = POINT
	e.factor = factor
	_viewport.push_input(e)

func _scroll(delta: Vector2, ctrl: bool = false) -> void:
	var e := InputEventPanGesture.new()
	e.position = POINT
	e.delta = delta
	e.ctrl_pressed = ctrl
	e.meta_pressed = ctrl
	_viewport.push_input(e)

func _map_point() -> Vector2:
	_cam.force_update_scroll()
	return _viewport.get_canvas_transform().affine_inverse() * POINT

func _add_ui_under_cursor() -> void:
	var panel := PanelContainer.new()
	panel.size = Vector2(1280, 720)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var layer := CanvasLayer.new()  # screen space, like the game's UIRoot
	_viewport.add_child(layer)
	layer.add_child(panel)
	await wait_process_frames(2)
	_hover(POINT + Vector2(1, 0))

# ── Wheel ─────────────────────────────────────────────────────────────────────

func test_wheel_up_zooms_in_and_down_zooms_out() -> void:
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	assert_gt(_cam._target_zoom, 1.0)
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	assert_lt(_cam._target_zoom, 1.0)

func test_wheel_keeps_point_under_cursor() -> void:
	var before := _map_point()
	for i in 4:
		_wheel(MOUSE_BUTTON_WHEEL_UP)
	await wait_seconds(0.2)
	assert_almost_eq(_map_point(), before, Vector2(1, 1), "mid-zoom")
	await wait_seconds(1.2)
	assert_almost_eq(_map_point(), before, Vector2(1, 1), "after zoom")
	assert_almost_eq(_cam.zoom.x, _cam._target_zoom, 0.001)
	assert_true(_cam.position_smoothing_enabled, "smoothing comes back")

func test_zoom_limits_apply() -> void:
	for i in 60:
		_wheel(MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_cam._target_zoom, CameraRig.ZOOM_MAX)
	for i in 120:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	assert_eq(_cam._target_zoom, CameraRig.ZOOM_MIN)

func test_home_resets_zoom_started_with_the_wheel() -> void:
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_cam._return_home()
	await wait_seconds(1.0)
	assert_eq(_cam.position, CameraRig.HOME_POSITION)
	assert_almost_eq(_cam.zoom.x, 1.0, 0.001)

# ── Trackpad ──────────────────────────────────────────────────────────────────

func test_pinch_zooms_at_the_cursor() -> void:
	var before := _map_point()
	_pinch(1.5)
	assert_almost_eq(_cam.zoom.x, pow(1.5, CameraRig.ZOOM_INPUT_SPEED), 0.001)
	await wait_process_frames(3)
	assert_almost_eq(_map_point(), before, Vector2(1, 1))

func test_pinch_respects_limits() -> void:
	_pinch(100.0)
	assert_eq(_cam.zoom.x, CameraRig.ZOOM_MAX)
	_pinch(0.000001)
	assert_eq(_cam.zoom.x, CameraRig.ZOOM_MIN)

func test_two_finger_scroll_pans_without_zooming() -> void:
	var before := _cam.position
	_scroll(Vector2(2, -1))
	assert_gt(_cam.position.x, before.x)
	assert_lt(_cam.position.y, before.y)
	assert_eq(_cam._target_zoom, 1.0)

func test_scroll_pans_less_map_when_zoomed_in() -> void:
	_scroll(Vector2(1, 0))
	var at_1x := _cam.position.x
	_pinch(pow(2.0, 1.0 / CameraRig.ZOOM_INPUT_SPEED))  # exactly 2x
	await wait_process_frames(3)
	var start := _cam.position.x
	_scroll(Vector2(1, 0))
	assert_almost_eq(_cam.position.x - start, at_1x / 2.0, 0.5)

func test_pan_speed_setting_scales_trackpad_pan() -> void:
	_scroll(Vector2(1, 0))
	assert_almost_eq(_cam.position.x, CameraRig.PAN_GESTURE_PIXELS * CameraRig.PAN_GESTURE_SPEED, 0.01)

func test_modifier_scroll_zooms() -> void:
	_scroll(Vector2(0, -3), true)
	assert_gt(_cam._target_zoom, 1.0)

# ── Over UI ───────────────────────────────────────────────────────────────────

func test_input_over_a_panel_leaves_the_map_alone() -> void:
	await _add_ui_under_cursor()
	var before := _cam.position
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_pinch(1.5)
	_scroll(Vector2(3, 3))
	assert_eq(_cam._target_zoom, 1.0)
	assert_eq(_cam.position, before)
