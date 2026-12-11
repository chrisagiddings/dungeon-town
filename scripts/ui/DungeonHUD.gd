extends PanelContainer
class_name DungeonHUD
## Small overlay shown only in dungeon view (issue #38): floor/zone name,
## moon phase indicator (GDD §10), and the camera controls hint.

var _zone_label: Label
var _moon_label: Label

func _ready() -> void:
	_build_ui()
	hide()
	EventBus.view_mode_changed.connect(_on_view_mode_changed)
	EventBus.day_started.connect(func(_d): refresh())
	refresh()

func refresh() -> void:
	_moon_label.text = MoonPhase.describe(GameState.current_day)

func get_moon_text() -> String:
	return _moon_label.text

func _on_view_mode_changed(mode: int) -> void:
	visible = mode == ViewModeController.ViewMode.DUNGEON
	if visible:
		refresh()

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 10
	offset_top = 50
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	add_child(vbox)

	_zone_label = Label.new()
	_zone_label.text = "Zone 1 · Goblin Warrens"
	_zone_label.add_theme_font_size_override("font_size", 14)
	_zone_label.modulate = Color(0.75, 0.85, 0.45)
	vbox.add_child(_zone_label)

	_moon_label = Label.new()
	_moon_label.add_theme_font_size_override("font_size", 12)
	_moon_label.modulate = Color(0.85, 0.85, 1.0)
	vbox.add_child(_moon_label)

	var hint := Label.new()
	hint.text = "WASD/drag: pan rooms & floors · scroll: zoom · Home: floor 1 · Tab: town"
	hint.add_theme_font_size_override("font_size", 10)
	hint.modulate = Color(1, 1, 1, 0.5)
	vbox.add_child(hint)
