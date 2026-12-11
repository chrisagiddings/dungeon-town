extends GutTest
## Tests for the dungeon view mode, dungeon camera, and moon phase indicator. Issue #38.

# ── MoonPhase ────────────────────────────────────────────────────────────────

func test_day_one_is_new_moon() -> void:
	assert_eq(MoonPhase.phase_for_day(1), MoonPhase.Phase.NEW_MOON)

func test_gdd_phase_table() -> void:
	var expected: Dictionary = {
		2: MoonPhase.Phase.WAXING_CRESCENT, 6: MoonPhase.Phase.WAXING_CRESCENT,
		7: MoonPhase.Phase.FIRST_QUARTER,
		8: MoonPhase.Phase.WAXING_GIBBOUS, 13: MoonPhase.Phase.WAXING_GIBBOUS,
		14: MoonPhase.Phase.FULL_MOON,
		15: MoonPhase.Phase.WANING_GIBBOUS, 20: MoonPhase.Phase.WANING_GIBBOUS,
		21: MoonPhase.Phase.LAST_QUARTER,
		22: MoonPhase.Phase.WANING_CRESCENT, 27: MoonPhase.Phase.WANING_CRESCENT,
		28: MoonPhase.Phase.NEW_MOON,
	}
	for day in expected.keys():
		assert_eq(MoonPhase.phase_for_day(day), expected[day], "Day %d" % day)

func test_cycle_repeats_every_28_days() -> void:
	for day in range(1, 29):
		assert_eq(MoonPhase.phase_for_day(day), MoonPhase.phase_for_day(day + 28))

func test_days_until_full() -> void:
	assert_eq(MoonPhase.days_until_full(1), 13)
	assert_eq(MoonPhase.days_until_full(14), 0)
	assert_eq(MoonPhase.days_until_full(15), 27)

func test_describe_mentions_phase_name() -> void:
	assert_string_contains(MoonPhase.describe(14), "Full Moon")
	assert_string_contains(MoonPhase.describe(14), "tonight")
	assert_string_contains(MoonPhase.describe(13), "1 day to full moon")

# ── CameraRig dungeon mode ───────────────────────────────────────────────────

func _make_camera() -> CameraRig:
	var cam := CameraRig.new()
	add_child_autofree(cam)
	return cam

func test_dungeon_mode_resets_rotation_and_restores_town_view() -> void:
	var cam := _make_camera()
	cam.position = Vector2(500, -300)
	cam._rotate_view(1)
	cam._target_zoom = 0.5
	cam.set_dungeon_mode(true, Rect2(0, 0, 2000, 800))
	assert_true(cam.dungeon_mode)
	assert_eq(cam._target_rotation, 0.0)
	assert_eq(cam._target_zoom, CameraRig.DUNGEON_DEFAULT_ZOOM)
	cam.set_dungeon_mode(false)
	assert_eq(cam.position, Vector2(500, -300))
	assert_eq(cam._target_zoom, 0.5)
	assert_eq(cam.get_current_rotation_angle(), 90.0)

func test_dungeon_camera_clamped_to_bounds() -> void:
	var cam := _make_camera()
	cam.set_dungeon_mode(true, Rect2(0, 0, 1000, 600))
	var m: float = CameraRig.DUNGEON_BOUNDS_MARGIN
	assert_eq(cam.clamp_to_dungeon(Vector2(-5000, 5000)), Vector2(-m, 600 + m))
	assert_eq(cam.clamp_to_dungeon(Vector2(500, 300)), Vector2(500, 300))

func test_dungeon_camera_starts_inside_bounds() -> void:
	var cam := _make_camera()
	var bounds := Rect2(0, 0, 3000, 900)
	cam.set_dungeon_mode(true, bounds)
	assert_true(bounds.grow(CameraRig.DUNGEON_BOUNDS_MARGIN).has_point(cam.position))

func test_rotation_keys_ignored_in_dungeon_mode() -> void:
	var cam := _make_camera()
	cam.set_dungeon_mode(true, Rect2(0, 0, 1000, 600))
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.pressed = true
	cam._unhandled_key_input(ev)
	assert_eq(cam.get_current_rotation_angle(), 0.0)

# ── ViewModeController ───────────────────────────────────────────────────────

func _make_controller() -> Array:
	var town := Node2D.new()
	var dungeon := Node2D.new()
	var dc := DungeonController.new()
	dungeon.add_child(dc)
	var cam := CameraRig.new()
	add_child_autofree(town)
	add_child_autofree(dungeon)
	add_child_autofree(cam)
	var vmc := ViewModeController.new()
	vmc.setup(town, dungeon, cam)
	add_child_autofree(vmc)
	return [vmc, town, dungeon, cam]

func test_starts_in_town_view() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	assert_false(vmc.is_dungeon_view())
	assert_true((p[1] as Node2D).visible)
	assert_false((p[2] as Node2D).visible)

func test_toggle_to_dungeon_hides_town_and_disables_its_input() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	vmc.toggle()
	assert_true(vmc.is_dungeon_view())
	assert_false((p[1] as Node2D).visible)
	assert_eq((p[1] as Node2D).process_mode, Node.PROCESS_MODE_DISABLED)
	assert_true((p[2] as Node2D).visible)
	assert_true((p[3] as CameraRig).dungeon_mode)

func test_toggle_back_restores_town() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	vmc.toggle()
	vmc.toggle()
	assert_false(vmc.is_dungeon_view())
	assert_true((p[1] as Node2D).visible)
	assert_eq((p[1] as Node2D).process_mode, Node.PROCESS_MODE_INHERIT)
	assert_false((p[3] as CameraRig).dungeon_mode)

func test_view_mode_changed_signal() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	watch_signals(EventBus)
	vmc.set_mode(ViewModeController.ViewMode.DUNGEON)
	assert_signal_emitted_with_parameters(EventBus, "view_mode_changed", [ViewModeController.ViewMode.DUNGEON])

func test_setting_same_mode_does_not_emit() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	watch_signals(EventBus)
	vmc.set_mode(ViewModeController.ViewMode.TOWN)
	assert_signal_not_emitted(EventBus, "view_mode_changed")

func test_dungeon_bounds_come_from_controller() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	assert_gt(vmc._dungeon_bounds().size.x, 0.0)

func _tab() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_TAB
	ev.pressed = true
	return ev

func test_tab_toggles_even_when_a_button_has_focus() -> void:
	## #238: a focused toolbar button must not swallow Tab.
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	var btn := Button.new()
	add_child_autofree(btn)
	btn.grab_focus()
	vmc._input(_tab())
	assert_true(vmc.is_dungeon_view())

func test_tab_ignored_while_typing_in_text_field() -> void:
	var p := _make_controller()
	var vmc: ViewModeController = p[0]
	var field := LineEdit.new()
	add_child_autofree(field)
	field.grab_focus()
	vmc._input(_tab())
	assert_false(vmc.is_dungeon_view())

func test_modified_tab_is_not_a_toggle() -> void:
	var ev := _tab()
	ev.shift_pressed = true
	assert_false(ViewModeController.is_tab_toggle(ev))
	assert_true(ViewModeController.is_tab_toggle(_tab()))

# ── DungeonHUD ───────────────────────────────────────────────────────────────

func test_hud_only_visible_in_dungeon_view() -> void:
	var hud := DungeonHUD.new()
	add_child_autofree(hud)
	assert_false(hud.visible)
	EventBus.view_mode_changed.emit(ViewModeController.ViewMode.DUNGEON)
	assert_true(hud.visible)
	assert_string_contains(hud.get_moon_text(), MoonPhase.phase_name(MoonPhase.phase_for_day(GameState.current_day)))
	EventBus.view_mode_changed.emit(ViewModeController.ViewMode.TOWN)
	assert_false(hud.visible)
