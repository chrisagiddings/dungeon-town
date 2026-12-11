extends GutTest
## Unit tests for window sizing and for keeping panels on screen after a resize (#177).

# ── Initial window size ───────────────────────────────────────────────────────

func test_4k_screen_opens_larger_than_base() -> void:
	var size := WindowSizing.initial_size(Vector2i(3840, 2130))
	assert_gt(size.x, 1280)
	assert_gt(size.y, 720)
	assert_lt(size.x, 3840)
	assert_lt(size.y, 2130)

func test_initial_size_keeps_base_shape() -> void:
	var size := WindowSizing.initial_size(Vector2i(3840, 2130))
	assert_almost_eq(float(size.x) / size.y, 1280.0 / 720.0, 0.01)

func test_medium_screen_never_opens_below_base() -> void:
	assert_eq(WindowSizing.initial_size(Vector2i(1440, 900)), Vector2i(1280, 720))

func test_small_screen_fits_inside_usable_area() -> void:
	var size := WindowSizing.initial_size(Vector2i(1024, 700))
	assert_true(size.x <= 1024 and size.y <= 700)

func test_ultrawide_screen_is_limited_by_height() -> void:
	var size := WindowSizing.initial_size(Vector2i(3440, 1400))
	assert_true(size.y <= 1400)

func test_unknown_screen_falls_back_to_base() -> void:
	assert_eq(WindowSizing.initial_size(Vector2i.ZERO), Vector2i(1280, 720))

func test_min_size_never_exceeds_screen() -> void:
	assert_eq(WindowSizing.min_size(Vector2i(800, 500)), Vector2i(800, 500))
	assert_eq(WindowSizing.min_size(Vector2i(3840, 2130)), WindowSizing.MIN_SIZE)

# ── Project settings ──────────────────────────────────────────────────────────

func test_project_expands_to_fill_window() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand")
	assert_true(ProjectSettings.get_setting("display/window/size/resizable"))

func test_base_size_matches_project_settings() -> void:
	assert_eq(WindowSizing.BASE_SIZE, Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height")))

# ── Panels after a resize ─────────────────────────────────────────────────────

func _make_panel(viewport: SubViewport) -> Array:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 200)
	viewport.add_child(panel)
	var dragger := DraggablePanel.new()
	panel.add_child(dragger)
	dragger.setup("test_window_sizing_panel", DraggablePanel.Anchor.BOTTOM_RIGHT)
	return [panel, dragger]

func _make_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1600, 900)
	add_child_autofree(viewport)
	return viewport

func test_dragged_panel_is_pulled_back_when_window_shrinks() -> void:
	var viewport := _make_viewport()
	var made := _make_panel(viewport)
	await wait_process_frames(2)
	made[1]._apply_absolute(Vector2(1250, 650))
	viewport.size = Vector2i(1000, 600)
	await wait_process_frames(2)
	assert_eq(made[0].position, Vector2(700, 400))

func test_dragged_panel_stays_put_when_window_grows() -> void:
	var viewport := _make_viewport()
	var made := _make_panel(viewport)
	await wait_process_frames(2)
	made[1]._apply_absolute(Vector2(400, 300))
	viewport.size = Vector2i(2000, 1200)
	await wait_process_frames(2)
	assert_eq(made[0].position, Vector2(400, 300))

func test_undragged_panel_follows_its_corner() -> void:
	var viewport := _make_viewport()
	var made := _make_panel(viewport)
	await wait_process_frames(2)
	viewport.size = Vector2i(2000, 1200)
	await wait_process_frames(2)
	assert_eq(made[0].get_global_rect().end, Vector2(1990, 1190))
