extends PanelContainer
class_name DungeonSidebar
## Right-hand sidebar in dungeon view (issue #43): send-party button, party HP,
## enemies in the current room, and the scrolling combat log. Watch-only: the
## player can send a party but has no input during the fight.

const PANEL_W: float = 300.0
const PANEL_H: float = 520.0
const MAX_LOG_LINES: int = 120

var _send_btn: Button
var _status_label: Label
var _party_box: VBoxContainer
var _enemy_label: RichTextLabel
var _log_output: RichTextLabel
var _log_lines: Array[String] = []

func _ready() -> void:
	_build_ui()
	hide()
	EventBus.view_mode_changed.connect(_on_view_mode_changed)
	EventBus.dungeon_log.connect(_on_log)
	EventBus.dungeon_party_updated.connect(_on_party_updated)
	EventBus.dungeon_party_run_finished.connect(func(_r): _set_running(false))
	EventBus.dungeon_run_started.connect(func(_id): _set_running(true))

func get_log_lines() -> Array[String]:
	return _log_lines

func get_party_row_count() -> int:
	return _party_box.get_child_count()

# ── Signals ──────────────────────────────────────────────────────────────────

func _on_view_mode_changed(mode: int) -> void:
	visible = mode == ViewModeController.ViewMode.DUNGEON

func _on_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > MAX_LOG_LINES:
		_log_lines = _log_lines.slice(_log_lines.size() - MAX_LOG_LINES)
	_log_output.append_text(line + "\n")
	if _log_output.get_line_count() > MAX_LOG_LINES * 2:
		_log_output.clear()
		_log_output.append_text("\n".join(_log_lines) + "\n")

func _on_party_updated(party: Array, mobs: Array, _room_index: int) -> void:
	for c in _party_box.get_children():
		_party_box.remove_child(c)
		c.queue_free()
	for a in party:
		_party_box.add_child(_party_row(a))
	var lines: Array[String] = []
	for m in mobs:
		if CombatSimulator.is_alive(m):
			lines.append("%s  %d/%d" % [m["name"], m["hp"], m["max_hp"]])
	_enemy_label.text = "[color=gray]No enemies in sight[/color]" if lines.is_empty() \
		else "[color=#cc8]%s[/color]" % "\n".join(lines)

func _set_running(running: bool) -> void:
	_send_btn.disabled = running
	_status_label.text = "Party on floor 1…" if running else "Party is in town."

func _on_send_pressed() -> void:
	var manager := get_tree().root.find_child("DungeonRunManager", true, false) as DungeonRunManager
	if manager:
		manager.send_idle_party()

# ── UI ───────────────────────────────────────────────────────────────────────

func _party_row(a: Dictionary) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var lbl := Label.new()
	var down: String = "" if CombatSimulator.is_alive(a) else "  (down)"
	lbl.text = "%s · %s  %d/%d%s" % [a["name"], a["class_label"], a["hp"], a["max_hp"], down]
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.modulate = Color(0.6, 0.95, 1.0) if CombatSimulator.is_alive(a) else Color(0.6, 0.6, 0.6)
	row.add_child(lbl)
	var bar := ProgressBar.new()
	bar.max_value = float(a["max_hp"])
	bar.value = float(a["hp"])
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 5)
	row.add_child(bar)
	return row

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_right = -10
	offset_left = -10 - PANEL_W
	offset_top = 50
	offset_bottom = 50 + PANEL_H
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var title := Label.new()
	title.text = "Floor 1 · Expedition"
	title.add_theme_font_size_override("font_size", 14)
	title.modulate = Color(0.75, 0.80, 1.0)
	vbox.add_child(title)

	_send_btn = Button.new()
	_send_btn.text = "⚔ Send Party"
	_send_btn.tooltip_text = "Send up to 4 idle adventurers into floor 1"
	_send_btn.pressed.connect(_on_send_pressed)
	vbox.add_child(_send_btn)

	_status_label = Label.new()
	_status_label.text = "Party is in town."
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.modulate = Color(1, 1, 1, 0.7)
	vbox.add_child(_status_label)

	_party_box = VBoxContainer.new()
	_party_box.add_theme_constant_override("separation", 3)
	vbox.add_child(_party_box)

	_enemy_label = RichTextLabel.new()
	_enemy_label.bbcode_enabled = true
	_enemy_label.fit_content = true
	_enemy_label.add_theme_font_size_override("normal_font_size", 11)
	_enemy_label.text = "[color=gray]No enemies in sight[/color]"
	vbox.add_child(_enemy_label)

	var log_title := Label.new()
	log_title.text = "Combat log"
	log_title.add_theme_font_size_override("font_size", 11)
	log_title.modulate = Color(1, 1, 1, 0.6)
	vbox.add_child(log_title)

	_log_output = RichTextLabel.new()
	_log_output.bbcode_enabled = true
	_log_output.scroll_following = true
	_log_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_output.add_theme_font_size_override("normal_font_size", 10)
	_log_output.add_theme_font_size_override("bold_font_size", 10)
	vbox.add_child(_log_output)
