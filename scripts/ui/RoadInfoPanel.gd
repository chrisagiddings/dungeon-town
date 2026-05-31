extends PanelContainer
class_name RoadInfoPanel
## Info panel for a selected road tile.
## Shows tier, upkeep, upgrade cost and an Upgrade button.

const PANEL_W: float = 220.0
const PANEL_H: float = 160.0
const MARGIN:  float = 10.0

var _title_label:   Label
var _tile_label:    Label
var _tier_label:    Label
var _upkeep_label:  Label
var _upgrade_btn:   Button
var _confirm_row:   HBoxContainer
var _remove_btn:    Button

var _current_tile: Vector2i = Vector2i(-1, -1)
var _road_grid:    RoadGrid  = null

func _ready() -> void:
	_build_ui()
	hide()
	await get_tree().process_frame
	_road_grid = get_tree().root.find_child("RoadGrid", true, false) as RoadGrid
	EventBus.road_tile_selected.connect(_on_road_tile_selected)
	EventBus.road_tile_deselected.connect(_on_road_tile_deselected)
	EventBus.road_removed.connect(_on_road_removed)
	EventBus.road_upgraded.connect(_on_road_upgraded)
	EventBus.building_selected.connect(func(_id): hide())

# ── Handlers ──────────────────────────────────────────────────────────────────

func _on_road_tile_selected(tile: Vector2i) -> void:
	_current_tile = tile
	_refresh()
	_confirm_row.hide()
	_remove_btn.show()
	show()

func _on_road_tile_deselected() -> void:
	hide()
	_current_tile = Vector2i(-1, -1)

func _on_road_removed(tile: Vector2i) -> void:
	if tile == _current_tile:
		hide()
		_current_tile = Vector2i(-1, -1)

func _on_road_upgraded(tile: Vector2i, _new_tier: int) -> void:
	if tile == _current_tile:
		_refresh()

# ── Refresh ───────────────────────────────────────────────────────────────────

func _refresh() -> void:
	if _road_grid == null or _current_tile == Vector2i(-1, -1):
		return
	var tier: int = _road_grid.get_road_tier(_current_tile)
	var tier_name: String = RoadGrid.TIER_NAMES[tier] if tier > 0 else "Unknown"
	var upkeep_rate: float = RoadGrid.UPKEEP_PER_TIER[tier] if tier > 0 else 0.0
	var upgrade_cost: int  = _road_grid.get_upgrade_cost(_current_tile)

	_title_label.text = tier_name
	_tile_label.text  = "[%d, %d]" % [_current_tile.x, _current_tile.y]
	_tier_label.text  = "Tier %d of %d" % [tier, RoadGrid.MAX_TIER]
	_upkeep_label.text = "Upkeep: %.2f cp/day" % upkeep_rate

	if tier < RoadGrid.MAX_TIER:
		var next_name: String = RoadGrid.TIER_NAMES[tier + 1]
		_upgrade_btn.text     = "Upgrade → %s  (%s)" % [
			next_name, CurrencySystem.format(upgrade_cost, true)
		]
		_upgrade_btn.disabled = not EconomyState.can_afford(upgrade_cost)
		_upgrade_btn.visible  = true
	else:
		_upgrade_btn.visible = false

# ── Actions ───────────────────────────────────────────────────────────────────

func _on_upgrade_pressed() -> void:
	if _road_grid == null or _current_tile == Vector2i(-1, -1):
		return
	var cost: int = _road_grid.get_upgrade_cost(_current_tile)
	if cost > 0 and not EconomyState.spend_gold(cost, "road_upgrade"):
		return
	_road_grid.upgrade_road(_current_tile)

func _on_remove_pressed() -> void:
	_remove_btn.hide()
	_confirm_row.show()

func _on_cancel_remove() -> void:
	_confirm_row.hide()
	_remove_btn.show()

func _on_confirm_remove() -> void:
	if _road_grid != null and _current_tile != Vector2i(-1, -1):
		_road_grid.remove_road(_current_tile)
	EventBus.road_tile_deselected.emit()

# ── UI ────────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)
	_title_label = Label.new()
	_title_label.text = "Road"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 14)
	header.add_child(_title_label)
	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.custom_minimum_size = Vector2(28, 28)
	close_btn.pressed.connect(func(): EventBus.road_tile_deselected.emit())
	header.add_child(close_btn)

	var _dragger := DraggablePanel.new()
	add_child(_dragger)
	_dragger.setup("road_info", DraggablePanel.Anchor.TOP_LEFT)

	_tile_label   = _lbl(vbox, 10, Color(0.65, 0.65, 0.65))
	_tier_label   = _lbl(vbox, 11)
	_upkeep_label = _lbl(vbox, 11)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	# Upgrade button
	_upgrade_btn = Button.new()
	_upgrade_btn.add_theme_font_size_override("font_size", 11)
	_upgrade_btn.custom_minimum_size.y = 28
	_upgrade_btn.modulate = Color(0.7, 0.9, 1.0)
	_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	vbox.add_child(_upgrade_btn)

	# Remove button
	_remove_btn = Button.new()
	_remove_btn.text = "Remove Road"
	_remove_btn.add_theme_font_size_override("font_size", 11)
	_remove_btn.custom_minimum_size.y = 28
	_remove_btn.modulate = Color(1.0, 0.5, 0.5)
	_remove_btn.pressed.connect(_on_remove_pressed)
	vbox.add_child(_remove_btn)

	# Confirm row
	_confirm_row = HBoxContainer.new()
	_confirm_row.add_theme_constant_override("separation", 6)
	_confirm_row.hide()
	vbox.add_child(_confirm_row)
	var confirm_btn := Button.new()
	confirm_btn.text = "Confirm"
	confirm_btn.add_theme_font_size_override("font_size", 11)
	confirm_btn.custom_minimum_size.y = 28
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.modulate = Color(1.0, 0.35, 0.35)
	confirm_btn.pressed.connect(_on_confirm_remove)
	_confirm_row.add_child(confirm_btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.add_theme_font_size_override("font_size", 11)
	cancel_btn.custom_minimum_size.y = 28
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(_on_cancel_remove)
	_confirm_row.add_child(cancel_btn)

func _lbl(parent: VBoxContainer, size: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.modulate = col
	parent.add_child(l)
	return l
