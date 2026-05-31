extends PanelContainer
class_name StockpilePanel
## Anno-style resource stockpile panel, shown when a storage building is selected.
## Displays all resources grouped by category with current amounts, capacity bars,
## and expected daily net change. Updates live on resource_changed signal.

const PANEL_W: float = 360.0
const MARGIN:  float = 10.0

## Storage building IDs — buildings that trigger this panel
const STORAGE_IDS: Array = ["stockroom_t1", "warehouse_t2", "grand_warehouse_t3"]

## Resource groups: display order and category header
const RESOURCE_GROUPS: Array = [
	{
		"header": "Raw Materials",
		"ids": ["grain", "wood", "stone", "herbs", "leather", "iron_ore", "coal"]
	},
	{
		"header": "Processed Goods",
		"ids": ["iron_ingot", "steel", "ale", "bread", "cloth", "fine_cloth", "rope_lumber"]
	},
	{
		"header": "Crafting Supplies",
		"ids": ["arcane_dust", "crystal", "basic_potions"]
	},
]

## Colour thresholds relative to daily consumption
const COLOR_HEALTHY:  Color = Color(0.6, 1.0, 0.6)
const COLOR_LOW:      Color = Color(1.0, 0.85, 0.3)
const COLOR_CRITICAL: Color = Color(1.0, 0.4, 0.4)
const COLOR_ZERO:     Color = Color(0.5, 0.5, 0.5)
const COLOR_SURPLUS:  Color = Color(0.75, 0.75, 0.75)

# ── State ─────────────────────────────────────────────────────────────────────
var _title_label:    Label
var _cap_label:      Label
var _scroll:         ScrollContainer
var _resource_vbox:  VBoxContainer
var _row_labels:     Dictionary = {}   # resource_id → {amount, bar, delta}
var _grid:           BuildingGrid = null
var _warehouse_capacity: int = 200

func _ready() -> void:
	_build_ui()
	hide()
	await get_tree().process_frame
	_grid = get_tree().root.find_child("BuildingGrid", true, false) as BuildingGrid
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.building_selected.connect(_on_building_selected)
	EventBus.building_deselected.connect(func(): hide())
	EventBus.road_tile_selected.connect(func(_t): hide())

# ── Signal handlers ───────────────────────────────────────────────────────────

func open_global() -> void:
	## Open the stockpile view without a selected building — used by the TopBar button.
	## Shows total capacity across all placed storage buildings, or a sensible default.
	var total_cap: int = 0
	if _grid:
		for p in _grid.get_placements():
			if p.get("data_id", "") in STORAGE_IDS:
				var d := DataRegistry.get_building(p["data_id"]) as BuildingData
				if d:
					total_cap += d.capacity
	_warehouse_capacity = total_cap if total_cap > 0 else 200
	_title_label.text = "Town Stockpile"
	_refresh()

func _on_building_selected(instance_id: String) -> void:
	if _grid == null:
		return
	var data_id := _grid.get_data_id_for_instance(instance_id)
	if data_id in STORAGE_IDS:
		var data := DataRegistry.get_building(data_id) as BuildingData
		_warehouse_capacity = data.capacity if data else 200
		_title_label.text = data.display_name if data else "Storage"
		_refresh()
		show()
	else:
		hide()

func _on_resource_changed(_id: String, _new: int, _delta: int) -> void:
	if visible:
		_refresh()

# ── Refresh ───────────────────────────────────────────────────────────────────

func _refresh() -> void:
	var total_stored: int = 0
	for id in ResourceInventory.get_all().keys():
		total_stored += ResourceInventory.get_amount(id)
	_cap_label.text = "Stored: %d / %d" % [total_stored, _warehouse_capacity]

	var delta := ResourceInventory.calculate_daily_delta(_grid)

	for res_id in _row_labels.keys():
		var row: Dictionary = _row_labels[res_id]
		var amount:    int   = ResourceInventory.get_amount(res_id)
		var day_delta: int   = delta.get(res_id, 0)

		# Amount label
		var amt_lbl: Label = row["amount"]
		amt_lbl.text = str(amount)

		# Colour based on health
		var color: Color
		if amount == 0:
			color = COLOR_ZERO
		elif day_delta < 0 and amount < abs(day_delta) * 3:
			color = COLOR_CRITICAL   # less than 3 days of supply
		elif day_delta < 0 and amount < abs(day_delta) * 7:
			color = COLOR_LOW        # less than 7 days of supply
		elif day_delta > 0:
			color = COLOR_HEALTHY    # gaining
		else:
			color = COLOR_SURPLUS    # static non-zero
		amt_lbl.modulate = color

		# Capacity bar
		var bar: ProgressBar = row["bar"]
		bar.value = clampf(float(amount) / float(_warehouse_capacity) * 100.0, 0.0, 100.0)
		bar.modulate = color

		# Daily delta label
		var delta_lbl: Label = row["delta"]
		if day_delta > 0:
			delta_lbl.text    = "+%d/day" % day_delta
			delta_lbl.modulate = COLOR_HEALTHY
		elif day_delta < 0:
			delta_lbl.text    = "%d/day" % day_delta
			delta_lbl.modulate = COLOR_CRITICAL
		else:
			delta_lbl.text    = "—"
			delta_lbl.modulate = COLOR_SURPLUS

# ── UI Construction ───────────────────────────────────────────────────────────

func _build_ui() -> void:
	# Right-anchored sidebar
	set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	offset_left   = -(PANEL_W + MARGIN)
	offset_top    = -200.0
	offset_right  = -MARGIN
	offset_bottom = 200.0
	custom_minimum_size = Vector2(PANEL_W, 400.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.text = "Stockpile"
	header.add_child(_title_label)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.custom_minimum_size = Vector2(28, 28)
	close_btn.pressed.connect(func(): hide())
	header.add_child(close_btn)

	var _dragger := DraggablePanel.new()
	add_child(_dragger)
	_dragger.setup("stockpile", DraggablePanel.Anchor.TOP_RIGHT)

	_cap_label = Label.new()
	_cap_label.add_theme_font_size_override("font_size", 11)
	_cap_label.modulate = Color(0.7, 0.7, 0.7)
	vbox.add_child(_cap_label)

	_add_sep(vbox)

	# Scrollable resource list
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0, 320)
	vbox.add_child(_scroll)

	_resource_vbox = VBoxContainer.new()
	_resource_vbox.add_theme_constant_override("separation", 2)
	_resource_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_resource_vbox)

	# Build resource rows by group
	for group in RESOURCE_GROUPS:
		_add_group_header(group["header"])
		for res_id in group["ids"]:
			_add_resource_row(res_id)

func _add_group_header(text: String) -> void:
	var lbl := Label.new()
	lbl.text = "  %s" % text.to_upper()
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.modulate = Color(0.6, 0.65, 0.75)
	_resource_vbox.add_child(lbl)

func _add_resource_row(res_id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_resource_vbox.add_child(row)

	# Coloured square indicator
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(10, 10)
	swatch.color = PlaceholderColors.PRODUCTION
	row.add_child(swatch)

	# Resource name
	var name_lbl := Label.new()
	name_lbl.text = ResourceInventory.get_display_name(res_id)
	name_lbl.custom_minimum_size.x = 90
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_lbl)

	# Amount
	var amt_lbl := Label.new()
	amt_lbl.text = "0"
	amt_lbl.custom_minimum_size.x = 38
	amt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amt_lbl.add_theme_font_size_override("font_size", 11)
	row.add_child(amt_lbl)

	# Capacity bar
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 0
	bar.custom_minimum_size = Vector2(50, 14)
	bar.show_percentage = false
	row.add_child(bar)

	# Daily delta
	var delta_lbl := Label.new()
	delta_lbl.text = "—"
	delta_lbl.custom_minimum_size.x = 48
	delta_lbl.add_theme_font_size_override("font_size", 10)
	delta_lbl.modulate = Color(0.6, 0.6, 0.6)
	row.add_child(delta_lbl)

	# Import toggle (hidden for non-importable resources)
	var can_trade: bool = ResourceInventory.is_importable(res_id)
	var import_btn := Button.new()
	import_btn.add_theme_font_size_override("font_size", 9)
	import_btn.custom_minimum_size = Vector2(26, 18)
	import_btn.toggle_mode = true
	import_btn.text = "IMP"
	import_btn.button_pressed = TradePolicy.can_import(res_id)
	import_btn.visible = can_trade
	import_btn.toggled.connect(func(on: bool): _on_import_toggled(res_id, on, import_btn))
	row.add_child(import_btn)

	# Export toggle (greyed out until export system is implemented — #159)
	var export_btn := Button.new()
	export_btn.add_theme_font_size_override("font_size", 9)
	export_btn.custom_minimum_size = Vector2(26, 18)
	export_btn.toggle_mode = true
	export_btn.text = "EXP"
	export_btn.button_pressed = TradePolicy.can_export(res_id)
	export_btn.modulate = Color(0.7, 0.7, 0.7)  # greyed — system not yet live
	export_btn.tooltip_text = "Export (coming in #159)"
	export_btn.toggled.connect(func(on: bool): _on_export_toggled(res_id, on, export_btn))
	row.add_child(export_btn)

	_row_labels[res_id] = {
		"amount": amt_lbl, "bar": bar, "delta": delta_lbl,
		"import_btn": import_btn, "export_btn": export_btn,
	}

func _on_import_toggled(res_id: String, enabled: bool, btn: Button) -> void:
	TradePolicy.set_import(res_id, enabled)
	btn.modulate = Color.WHITE if enabled else Color(0.5, 0.5, 0.5)

func _on_export_toggled(res_id: String, enabled: bool, btn: Button) -> void:
	TradePolicy.set_export(res_id, enabled)
	btn.modulate = Color.WHITE if enabled else Color(0.5, 0.5, 0.5)

func _add_sep(parent: VBoxContainer) -> void:
	var s := HSeparator.new()
	s.add_theme_constant_override("separation", 3)
	parent.add_child(s)
