extends VBoxContainer
class_name ToastNotifier
## Minimal HUD toast stack (top-centre). Listens to EventBus.toast_requested.
## Placeholder until the full notification system (#61) lands.

const MAX_TOASTS: int = 4
const TOAST_SECONDS: float = 4.0
const TOAST_WIDTH: float = 420.0
const TOP_MARGIN: float = 48.0   ## Just below the TopBar
const CATEGORY_COLORS: Dictionary = {
	"arrival": Color(0.98, 0.80, 0.35),   # Chronicle "Arrival & Origin" warm gold
}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(TOAST_WIDTH, 0)
	# Anchor to the top centre and offset from the anchor, so the stack stays
	# centred at any window size. (Setting `position` here placed the stack's
	# left edge at x = -210 in screen space, half off the left edge.)
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -TOAST_WIDTH / 2.0
	offset_right = TOAST_WIDTH / 2.0
	offset_top = TOP_MARGIN
	offset_bottom = TOP_MARGIN
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_END
	add_theme_constant_override("separation", 4)
	EventBus.toast_requested.connect(show_toast)

func show_toast(message: String, category: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(TOAST_WIDTH - 16.0, 0)
	label.add_theme_font_size_override("font_size", 13)
	label.modulate = CATEGORY_COLORS.get(category, Color.WHITE)
	panel.add_child(label)
	add_child(panel)
	while get_child_count() > MAX_TOASTS:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	if is_inside_tree():
		# Connect straight to the panel: Godot drops the connection if the panel
		# is freed first (trimmed, or the scene closed). A lambda capturing the
		# panel raised "Lambda capture was freed" when the timer fired late.
		get_tree().create_timer(TOAST_SECONDS).timeout.connect(panel.queue_free)
	return panel

func get_toast_count() -> int:
	return get_child_count()
