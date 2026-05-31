extends PanelContainer
class_name ShortagePanel
## Shows all buildings currently in shortage with the missing resource and
## a suggested fix. Opens from the TopBar shortage badge.

const PANEL_W: float = 340.0
const PANEL_H: float = 300.0

## Suggested fix text per resource_id
const FIX_HINTS: Dictionary = {
	"grain":         "Build a Farm",
	"wood":          "Build a Lumber Camp",
	"stone":         "Build a Quarry",
	"herbs":         "Build a Herb Garden",
	"leather":       "Build a Tannery",
	"iron_ore":      "Build a Mine",
	"iron_ingot":    "Build a Smelter (needs iron ore)",
	"ale":           "Build a Brewery (needs grain)",
	"bread":         "Build a Bakery (needs grain)",
	"cloth":         "Build a Weaver",
	"rope_lumber":   "Build a Sawmill (needs wood)",
	"steel":         "Upgrade Smelter to T2 (needs coal + iron ingot)",
	"coal":          "Build a Deep Mine",
	"arcane_dust":   "Non-importable — needs dungeon drops",
	"crystal":       "Non-importable — needs dungeon drops",
	"fine_cloth":    "Build a Weaver T2",
	"basic_potions": "Build an Apothecary (needs herbs)",
	"carved_stone":  "Build a Stonemason (coming soon)",
	"water":         "Build a Well",
	"firewood":      "Build a Lumber Camp (alt output)",
}

var _list_container: VBoxContainer
var _empty_label:    Label
var _grid:           BuildingGrid = null

func _ready() -> void:
	_build_ui()
	hide()
	await get_tree().process_frame
	_grid = get_tree().root.find_child("BuildingGrid", true, false) as BuildingGrid
	EventBus.production_halted.connect(func(_a, _b): _refresh())
	EventBus.shortage_cleared.connect(func(_a): _refresh())
	EventBus.day_started.connect(func(_d): _refresh())
	EventBus.game_loaded.connect(func(_s): _refresh())

func open_toggle() -> void:
	if visible:
		hide()
	else:
		_refresh()
		show()

# ── Refresh ───────────────────────────────────────────────────────────────────

func _refresh() -> void:
	for child in _list_container.get_children():
		child.queue_free()

	var shortages := ShortageTracker.get_shortages()
	if shortages.is_empty():
		_empty_label.visible = true
		return
	_empty_label.visible = false

	for instance_id in shortages.keys():
		var missing_res: String = str(shortages[instance_id])
		var data_id: String = ""
		if _grid:
			data_id = _grid.get_data_id_for_instance(instance_id)
		var data := DataRegistry.get_building(data_id) as BuildingData
		var bldg_name: String = data.display_name if data else data_id

		var res_name: String = ResourceInventory.get_display_name(missing_res)
		var fix_hint: String = FIX_HINTS.get(missing_res, "Check supply chain")
		var importable: bool = ResourceInventory.is_importable(missing_res)

		_add_shortage_row(bldg_name, res_name, fix_hint, importable)

func _add_shortage_row(bldg: String, resource: String, fix: String, importable: bool) -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	_list_container.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var icon := Label.new()
	icon.text = "⚠"
	icon.modulate = Color(1.0, 0.55, 0.1)
	icon.add_theme_font_size_override("font_size", 13)
	top.add_child(icon)

	var bldg_lbl := Label.new()
	bldg_lbl.text = "  %s" % bldg
	bldg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bldg_lbl.add_theme_font_size_override("font_size", 12)
	top.add_child(bldg_lbl)

	var res_lbl := Label.new()
	var import_note: String = "" if importable else "  (can't import)"
	res_lbl.text = "Missing: %s%s" % [resource, import_note]
	res_lbl.add_theme_font_size_override("font_size", 10)
	res_lbl.modulate = Color(1.0, 0.4, 0.4) if not importable else Color(1.0, 0.75, 0.35)
	vbox.add_child(res_lbl)

	var fix_lbl := Label.new()
	fix_lbl.text = "→ %s" % fix
	fix_lbl.add_theme_font_size_override("font_size", 10)
	fix_lbl.modulate = Color(0.65, 0.85, 0.65)
	vbox.add_child(fix_lbl)

	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 2)
	_list_container.add_child(sep)

# ── UI ────────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "  ⚠  Production Shortages"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 13)
	title.modulate = Color(1.0, 0.75, 0.3)
	header.add_child(title)
	var close := Button.new()
	close.text = "×"
	close.add_theme_font_size_override("font_size", 14)
	close.custom_minimum_size = Vector2(28, 28)
	close.pressed.connect(func(): hide())
	header.add_child(close)

	var _dragger := DraggablePanel.new()
	add_child(_dragger)
	_dragger.setup("shortage", DraggablePanel.Anchor.TOP_LEFT)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	_empty_label = Label.new()
	_empty_label.text = "  No shortages — all buildings operating."
	_empty_label.add_theme_font_size_override("font_size", 11)
	_empty_label.modulate = Color(0.6, 0.9, 0.6)
	vbox.add_child(_empty_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 220)
	vbox.add_child(scroll)

	_list_container = VBoxContainer.new()
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", 4)
	scroll.add_child(_list_container)
