extends VBoxContainer
class_name ToastNotifier
## Minimal HUD toast stack (top-centre). Listens to EventBus.toast_requested.
## Placeholder until the full notification system (#61) lands.

const MAX_TOASTS: int = 4
const TOAST_SECONDS: float = 4.0
const TOAST_WIDTH: float = 420.0
const CATEGORY_COLORS: Dictionary = {
	"arrival": Color(0.98, 0.80, 0.35),   # Chronicle "Arrival & Origin" warm gold
}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	custom_minimum_size = Vector2(TOAST_WIDTH, 0)
	position = Vector2(-TOAST_WIDTH / 2.0, 48.0)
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
		get_tree().create_timer(TOAST_SECONDS).timeout.connect(func():
			if is_instance_valid(panel):
				panel.queue_free())
	return panel

func get_toast_count() -> int:
	return get_child_count()
