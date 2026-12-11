extends PanelContainer
class_name BuildingInfoPanel
## Building info panel — shown when a placed building is selected.
## Displays name, tier, category, income/upkeep, staffing, upgrade requirements, demolish.

const PANEL_W: float = 270.0
const PANEL_H: float = 380.0
const MARGIN:  float = 10.0

# ── Node refs ─────────────────────────────────────────────────────────────────
var _title_label:    Label
var _sub_label:      Label
var _income_label:   Label
var _upkeep_label:   Label
var _staff_label:    Label
var _cap_label:      Label
var _produces_label:    Label
var _consumes_label:    RichTextLabel
var _quality_label:     Label
var _efficiency_label:  Label
var _req_container:   VBoxContainer
var _upgrade_btn:     Button
var _cancel_btn:      Button
var _construction_label: Label
var _construction_bar:   ProgressBar
var _town_name_row:      HBoxContainer
var _town_name_edit:     LineEdit
var _stockpile_btn:      Button
var _toggle_btn:     Button   ## Pause / Resume toggle
var _demolish_btn:   Button
var _confirm_row:   HBoxContainer

# ── State ─────────────────────────────────────────────────────────────────────
var _current_instance: String = ""
var _grid:    BuildingGrid   = null
var _manager: UpgradeManager = null

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_build_ui()
	hide()
	await get_tree().process_frame
	_grid    = get_tree().root.find_child("BuildingGrid",   true, false) as BuildingGrid
	_manager = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
	EventBus.building_selected.connect(_on_building_selected)
	EventBus.building_deselected.connect(_on_building_deselected)
	EventBus.building_demolished.connect(_on_building_demolished)
	EventBus.building_upgrade_started.connect(_on_upgrade_started)
	EventBus.building_upgrade_completed.connect(_on_upgrade_completed)
	EventBus.building_construction_started.connect(_on_construction_started)
	EventBus.building_construction_completed.connect(_on_construction_completed)
	EventBus.day_started.connect(_on_day_started)
	EventBus.gold_changed.connect(_on_state_changed)
	EventBus.building_placed.connect(func(_id, _origin): _on_state_changed())
	EventBus.building_demolished.connect(func(_id): _on_state_changed())
	EventBus.resource_changed.connect(func(_id, _amt, _d): _on_state_changed())
	EventBus.building_storage_changed.connect(func(_iid): _on_state_changed())
	EventBus.road_tile_selected.connect(func(_t): hide())

# ── EventBus handlers ─────────────────────────────────────────────────────────

func _on_building_selected(instance_id: String) -> void:
	_current_instance = instance_id
	_refresh()
	show()

func _on_building_deselected() -> void:
	hide()
	_current_instance = ""

func _on_building_demolished(instance_id: String) -> void:
	if _current_instance == instance_id:
		hide()
		_current_instance = ""

func _on_upgrade_started(instance_id: String, _target: String, _day: int) -> void:
	if _current_instance == instance_id:
		_refresh()

func _on_upgrade_completed(old_instance_id: String, new_instance_id: String) -> void:
	if _current_instance == old_instance_id:
		_current_instance = new_instance_id
		_refresh()

func _on_state_changed(_a = null, _b = null) -> void:
	## Refresh upgrade requirements whenever gold or placed buildings change.
	if visible and _current_instance != "" and _manager != null \
			and not _manager.is_under_construction(_current_instance):
		_refresh()

func _on_construction_started(instance_id: String, _complete_day: int) -> void:
	if _current_instance == instance_id:
		_refresh()

func _on_construction_completed(instance_id: String) -> void:
	if _current_instance == instance_id:
		_refresh()

func _on_day_started(_day: int) -> void:
	if visible and _current_instance != "" and _manager != null:
		if _manager.is_under_construction(_current_instance):
			_refresh()

# ── Refresh ───────────────────────────────────────────────────────────────────

func _refresh() -> void:
	if _current_instance.is_empty() or _grid == null:
		return
	_confirm_row.hide()

	var data_id := _grid.get_data_id_for_instance(_current_instance)
	var data    := DataRegistry.get_building(data_id) as BuildingData
	if data == null:
		_title_label.text = "Unknown Building"
		return

	_title_label.text  = data.display_name
	_sub_label.text    = "Tier %d  ·  %s" % [data.tier, data.category.capitalize()]

	# ── Construction check first — nothing else matters if building mid-build ──
	if _manager != null and _manager.is_under_construction(_current_instance):
		_show_construction_state()
		return
	# Lazy-refresh manager ref in case it was null during _ready()
	if _manager == null:
		_manager = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
		if _manager != null and _manager.is_under_construction(_current_instance):
			_show_construction_state()
			return

	if data.base_income > 0:
		_income_label.text = "Income:   %s /day" % CurrencySystem.format(data.base_income, true)
	elif data.income_per_guest > 0:
		_income_label.text = "Income:   %s /guest/night" % CurrencySystem.format(data.income_per_guest, true)
	else:
		_income_label.text = "Income:   —"
	_upkeep_label.text = "Upkeep:   %s /day" % CurrencySystem.format(data.upkeep, true)
	_staff_label.text  = "Staff:    %d" % data.staffing
	_cap_label.text    = "Capacity: %d" % data.capacity if data.capacity > 0 else "Capacity: —"

	# Production output
	if not data.produces.is_empty():
		var parts: Array[String] = []
		for res_id in data.produces.keys():
			var amt: int = int(data.produces[res_id])
			parts.append("%s ×%d" % [ResourceInventory.get_display_name(res_id), amt])
		_produces_label.text    = "Produces: %s /day" % ", ".join(parts)
		# Output buffer fill (#148)
		if BuildingStorage.has_output_buffer(data):
			var fills: Array[String] = []
			for res_id in data.produces.keys():
				fills.append("%d/%d" % [BuildingStorage.get_output(_current_instance, res_id), data.max_output_storage])
			_produces_label.text += "\n  Output buffer: %s" % ", ".join(fills)
		_produces_label.visible = true
	else:
		_produces_label.visible = false

	# Production input (consumes)
	# Format: "Needs: N Resource /day  (X on hand, Y in stockpile)"
	# "on hand" = building input buffer (#148), shown as X/cap when the building has one
	# "in stockpile" = global ResourceInventory
	if not data.consumes.is_empty():
		var lines: Array[String] = []
		for res_id in data.consumes.keys():
			var needed:    int    = int(data.consumes[res_id])
			var stockpile: int    = ResourceInventory.get_amount(res_id)
			var on_hand:   int    = BuildingStorage.get_input(_current_instance, res_id)
			var name:      String = ResourceInventory.get_display_name(res_id)
			# Colour the stockpile count: green=≥needed, yellow=<7 days, red=empty
			var days_left: int = stockpile / needed if needed > 0 else 99
			var stock_str: String
			if stockpile == 0:
				stock_str = "[color=red]%d in stockpile[/color]" % stockpile
			elif days_left < 3:
				stock_str = "[color=orange]%d in stockpile[/color]" % stockpile
			elif days_left < 7:
				stock_str = "[color=yellow]%d in stockpile[/color]" % stockpile
			else:
				stock_str = "[color=lightgreen]%d in stockpile[/color]" % stockpile
			var on_hand_str: String = str(on_hand)
			if BuildingStorage.has_input_buffer(data):
				on_hand_str = "%d/%d" % [on_hand, data.max_input_storage]
			lines.append("  %d %s /day  (%s on hand, %s)" % [needed, name, on_hand_str, stock_str])
		_consumes_label.text    = "Needs:\n" + "\n".join(lines)
		_consumes_label.visible = true
	else:
		_consumes_label.visible = false

	# Gear / item quality
	if data.gear_quality != "" and data.gear_quality != "none":
		_quality_label.text     = "Quality:  %s" % data.gear_quality.capitalize()
		_quality_label.modulate = PlaceholderColors.get_quality_color(data.gear_quality)
		_quality_label.visible  = true
	else:
		_quality_label.visible = false

	# Efficiency rating (only for buildings that do something)
	var is_active: bool = not data.produces.is_empty() or not data.consumes.is_empty() \
		or data.base_income > 0 or data.income_per_guest > 0 or data.healing_percent > 0.0
	if is_active:
		var assigned: int = data.staffing  # stub — will use StaffingManager in #101
		var eff := EfficiencyCalculator.evaluate(data, assigned, ResourceInventory)
		var pct: int = int(eff["efficiency"] * 100.0)
		if pct >= 100:
			_efficiency_label.visible = false
		else:
			var col: Color
			if pct == 0:
				col = Color(1.0, 0.25, 0.25)
			elif pct < 50:
				col = Color(1.0, 0.45, 0.15)
			else:
				col = Color(1.0, 0.80, 0.20)
			_efficiency_label.text    = "Efficiency: %d%%  — %s" % [pct, eff["summary"]]
			_efficiency_label.modulate = col
			_efficiency_label.visible  = true
	else:
		_efficiency_label.visible = false

	# Storage buildings: show Open Stockpile button
	var is_storage: bool = data != null and data.is_storage
	_stockpile_btn.visible = is_storage

	# Town naming (Mayor's Hall T2 only)
	var is_mayors_t2: bool = (data_id == "mayor_t2")
	_town_name_row.visible = is_mayors_t2
	if is_mayors_t2:
		_town_name_edit.text = GameState.town_name

	# Pause / Resume toggle — hidden for special/fixed buildings (dungeon entrance, etc.)
	if data.fixed_position:
		_toggle_btn.visible = false
	else:
		var is_enabled: bool = _grid.is_building_enabled(_current_instance)
		_toggle_btn.visible = true
		if is_enabled:
			_toggle_btn.text     = "⏸  Pause Building"
			_toggle_btn.modulate = Color(1.0, 0.70, 0.25)
		else:
			_toggle_btn.text     = "▶  Resume Building"
			_toggle_btn.modulate = Color(0.35, 1.0, 0.55)

	# Upgrade / no upgrade
	if data.upgrade_to != "":
		_show_upgrade_requirements(data)
	else:
		_req_container.visible      = false
		_upgrade_btn.visible        = false
		_construction_label.visible = false
		_construction_bar.visible   = false

	_cancel_btn.visible = false
	# Fixed buildings (dungeon entrance) cannot be demolished
	if data != null and data.fixed_position:
		_demolish_btn.hide()
	else:
		_demolish_btn.show()

func _show_construction_state() -> void:
	_clear_requirements()
	var info: Dictionary = _manager.get_all_constructions().get(_current_instance, {}) if _manager else {}
	var kind: String     = info.get("kind", "build")
	var days: int        = _manager.days_remaining(_current_instance)        if _manager else 0
	var progress: float  = _manager.construction_progress(_current_instance) if _manager else 0.0
	var status: String   = "Upgrading" if kind == "upgrade" else "Building"
	_construction_label.text    = "%s… — %d day%s remaining" % [status, days, "s" if days != 1 else ""]
	_construction_label.visible = true
	_construction_bar.value     = progress
	_construction_bar.visible   = true
	_req_container.visible      = false
	_upgrade_btn.visible        = false
	_town_name_row.visible      = false
	_stockpile_btn.visible      = false
	_toggle_btn.visible         = false
	_efficiency_label.visible   = false
	_produces_label.visible     = false
	_consumes_label.visible     = false
	_quality_label.visible      = false
	_cancel_btn.visible         = true
	_demolish_btn.hide()

func _show_upgrade_requirements(data: BuildingData) -> void:
	_clear_requirements()
	_construction_label.visible = false
	_construction_bar.visible   = false

	var result := UpgradeRequirementChecker.evaluate(data, _grid)
	var can_upgrade: bool = result["can_upgrade"]

	# Requirement rows
	for req in result["requirements"]:
		_req_container.add_child(_make_req_row(req))
	_req_container.visible = not result["requirements"].is_empty()

	# Next building name
	var next := DataRegistry.get_building(data.upgrade_to) as BuildingData
	var next_name: String = next.display_name if next else data.upgrade_to
	_upgrade_btn.text     = "Upgrade → %s" % next_name
	_upgrade_btn.disabled = not can_upgrade
	_upgrade_btn.visible  = true

func _make_req_row(req: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var icon := Label.new()
	icon.add_theme_font_size_override("font_size", 12)
	if not req["trackable"]:
		icon.text    = "~"
		icon.modulate = Color(0.6, 0.6, 0.6)
	elif req["met"]:
		icon.text    = "✓"
		icon.modulate = Color(0.3, 1.0, 0.4)
	else:
		icon.text    = "✗"
		icon.modulate = Color(1.0, 0.3, 0.3)
	row.add_child(icon)

	var lbl := Label.new()
	lbl.text = req["label"]
	lbl.add_theme_font_size_override("font_size", 11)
	if not req["trackable"]:
		lbl.modulate = Color(0.6, 0.6, 0.6)
		lbl.text    += " (M2)"
	row.add_child(lbl)
	return row

func _clear_requirements() -> void:
	for child in _req_container.get_children():
		child.queue_free()

# ── UI Construction ───────────────────────────────────────────────────────────

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left   = MARGIN
	offset_top    = -PANEL_H * 0.5
	offset_right  = MARGIN + PANEL_W
	offset_bottom = PANEL_H * 0.5
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)
	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 14)
	header.add_child(_title_label)
	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.custom_minimum_size = Vector2(28, 28)
	close_btn.pressed.connect(func(): EventBus.building_deselected.emit())
	header.add_child(close_btn)

	# Make panel draggable — call after header is built
	var _dragger := DraggablePanel.new()
	add_child(_dragger)
	_dragger.setup("building_info", DraggablePanel.Anchor.TOP_LEFT)

	_sub_label = Label.new()
	_sub_label.add_theme_font_size_override("font_size", 11)
	_sub_label.modulate = Color(0.75, 0.75, 0.75)
	vbox.add_child(_sub_label)

	_add_sep(vbox)
	_income_label  = _stat(vbox)
	_upkeep_label  = _stat(vbox)
	_staff_label   = _stat(vbox)
	_cap_label     = _stat(vbox)

	# Production stats (hidden for non-production buildings)
	_produces_label = Label.new()
	_produces_label.add_theme_font_size_override("font_size", 11)
	_produces_label.modulate = Color(0.6, 1.0, 0.6)
	_produces_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_produces_label.visible = false
	vbox.add_child(_produces_label)

	_consumes_label = RichTextLabel.new()
	_consumes_label.add_theme_font_size_override("normal_font_size", 11)
	_consumes_label.fit_content = true
	_consumes_label.scroll_active = false
	_consumes_label.bbcode_enabled = true
	_consumes_label.visible = false
	vbox.add_child(_consumes_label)

	_quality_label = Label.new()
	_quality_label.add_theme_font_size_override("font_size", 12)
	_quality_label.visible = false
	vbox.add_child(_quality_label)

	_efficiency_label = Label.new()
	_efficiency_label.add_theme_font_size_override("font_size", 11)
	_efficiency_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_efficiency_label.visible = false
	vbox.add_child(_efficiency_label)

	_add_sep(vbox)

	# Open Stockpile button (storage buildings only)
	_stockpile_btn = Button.new()
	_stockpile_btn.text = "Open Stockpile →"
	_stockpile_btn.add_theme_font_size_override("font_size", 11)
	_stockpile_btn.custom_minimum_size.y = 28
	_stockpile_btn.modulate = Color(0.75, 0.90, 1.0)
	_stockpile_btn.visible = false
	_stockpile_btn.pressed.connect(_on_open_stockpile)
	vbox.add_child(_stockpile_btn)

	# Town naming row (Mayor's Hall T2 only)
	_town_name_row = HBoxContainer.new()
	_town_name_row.add_theme_constant_override("separation", 6)
	_town_name_row.visible = false
	vbox.add_child(_town_name_row)
	var tn_lbl := Label.new()
	tn_lbl.text = "Town Name:"
	tn_lbl.add_theme_font_size_override("font_size", 11)
	_town_name_row.add_child(tn_lbl)
	_town_name_edit = LineEdit.new()
	_town_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_town_name_edit.add_theme_font_size_override("font_size", 11)
	_town_name_edit.placeholder_text = "Dungeon Town"
	_town_name_edit.text_submitted.connect(_on_town_name_submitted)
	_town_name_edit.focus_exited.connect(func(): _on_town_name_submitted(_town_name_edit.text))
	_town_name_row.add_child(_town_name_edit)

	# Under-construction label
	_construction_label = Label.new()
	_construction_label.add_theme_font_size_override("font_size", 11)
	_construction_label.modulate = Color(1.0, 0.85, 0.4)
	_construction_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_construction_label.visible = false
	vbox.add_child(_construction_label)

	# Construction progress bar
	_construction_bar = ProgressBar.new()
	_construction_bar.min_value = 0.0
	_construction_bar.max_value = 1.0
	_construction_bar.value     = 0.0
	_construction_bar.custom_minimum_size.y = 14
	_construction_bar.visible   = false
	vbox.add_child(_construction_bar)

	# Requirements list
	_req_container = VBoxContainer.new()
	_req_container.add_theme_constant_override("separation", 2)
	vbox.add_child(_req_container)

	# Upgrade button
	_upgrade_btn = Button.new()
	_upgrade_btn.add_theme_font_size_override("font_size", 11)
	_upgrade_btn.custom_minimum_size.y = 28
	_upgrade_btn.visible = false
	_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	vbox.add_child(_upgrade_btn)

	_add_sep(vbox)

	# Pause / Resume toggle
	_toggle_btn = Button.new()
	_toggle_btn.add_theme_font_size_override("font_size", 11)
	_toggle_btn.custom_minimum_size.y = 28
	_toggle_btn.visible = false
	_toggle_btn.pressed.connect(_on_toggle_building)
	vbox.add_child(_toggle_btn)

	# Cancel construction (shown only during construction/upgrade)
	_cancel_btn = Button.new()
	_cancel_btn.text = "Cancel Construction"
	_cancel_btn.add_theme_font_size_override("font_size", 11)
	_cancel_btn.custom_minimum_size.y = 28
	_cancel_btn.modulate = Color(1.0, 0.65, 0.2)
	_cancel_btn.visible = false
	_cancel_btn.pressed.connect(_on_cancel_construction)
	vbox.add_child(_cancel_btn)

	# Demolish
	_demolish_btn = Button.new()
	_demolish_btn.text = "Demolish"
	_demolish_btn.add_theme_font_size_override("font_size", 11)
	_demolish_btn.custom_minimum_size.y = 28
	_demolish_btn.modulate = Color(1.0, 0.5, 0.5)
	_demolish_btn.pressed.connect(_on_demolish_pressed)
	vbox.add_child(_demolish_btn)

	# Confirm row
	_confirm_row = HBoxContainer.new()
	_confirm_row.add_theme_constant_override("separation", 6)
	_confirm_row.hide()
	vbox.add_child(_confirm_row)

	var confirm_btn := Button.new()
	confirm_btn.text = "Confirm Demolish"
	confirm_btn.add_theme_font_size_override("font_size", 11)
	confirm_btn.custom_minimum_size.y = 28
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.modulate = Color(1.0, 0.35, 0.35)
	confirm_btn.pressed.connect(_on_confirm_demolish)
	_confirm_row.add_child(confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.add_theme_font_size_override("font_size", 11)
	cancel_btn.custom_minimum_size.y = 28
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(_on_cancel_demolish)
	_confirm_row.add_child(cancel_btn)

# ── Button callbacks ──────────────────────────────────────────────────────────

func _on_toggle_building() -> void:
	if _current_instance.is_empty() or _grid == null:
		return
	var currently_enabled: bool = _grid.is_building_enabled(_current_instance)
	_grid.set_building_enabled(_current_instance, not currently_enabled)
	_refresh()

func _on_upgrade_pressed() -> void:
	if _manager == null or _grid == null:
		return
	var data_id := _grid.get_data_id_for_instance(_current_instance)
	var data    := DataRegistry.get_building(data_id) as BuildingData
	if data:
		_manager.start_upgrade(_current_instance, data)

func _on_open_stockpile() -> void:
	var panel: StockpilePanel = get_tree().root.find_child("StockpilePanel", true, false)
	if panel:
		panel.show()
		# Re-trigger the selection so StockpilePanel picks up the current building
		panel._on_building_selected(_current_instance)

func _on_town_name_submitted(new_name: String) -> void:
	var trimmed := new_name.strip_edges()
	if trimmed.is_empty():
		trimmed = "Dungeon Town"
	GameState.town_name = trimmed
	_town_name_edit.text = trimmed
	_town_name_edit.release_focus()
	EventBus.debug_log_message.emit("Town renamed: %s" % trimmed)

func _on_cancel_construction() -> void:
	if _manager == null or _current_instance.is_empty():
		return
	var was_build: bool = _manager.get_all_constructions() \
		.get(_current_instance, {}).get("kind", "") == "build"
	_manager.cancel_construction(_current_instance)
	if was_build:
		# Building removed from grid — close the panel
		EventBus.building_deselected.emit()
	else:
		# Upgrade cancelled — building remains, refresh to show its current state
		_refresh()

func _on_demolish_pressed() -> void:
	_demolish_btn.hide()
	_confirm_row.show()

func _on_cancel_demolish() -> void:
	_confirm_row.hide()
	_demolish_btn.show()

func _on_confirm_demolish() -> void:
	if _current_instance.is_empty() or _grid == null:
		return
	_grid.release(_current_instance)
	EventBus.building_demolished.emit(_current_instance)
	EventBus.debug_log_message.emit("Demolished: %s" % _current_instance)
	EventBus.building_deselected.emit()

# ── Helpers ───────────────────────────────────────────────────────────────────

func _stat(parent: VBoxContainer) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 12)
	parent.add_child(lbl)
	return lbl

func _add_sep(parent: VBoxContainer) -> void:
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 3)
	parent.add_child(sep)
