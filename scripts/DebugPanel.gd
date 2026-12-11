extends PanelContainer
class_name DebugPanel
## Debug panel: action buttons + scrolling log output.
## Positioned bottom-right. Builds its own UI in _ready().

# ── Constants ─────────────────────────────────────────────────────────────────
const MAX_LOG_LINES: int = 30
const PANEL_WIDTH:   float = 320.0
const PANEL_HEIGHT:  float = 270.0
const MARGIN:        float = 10.0

# ── State ─────────────────────────────────────────────────────────────────────
var _log_output:   RichTextLabel
var _log_lines:    Array[String] = []
var _place_idx:    int    = 0
var _place_btn:    Button = null
var _road_btn:     Button = null
var _map_size_btn: Button = null
var _content_vbox: VBoxContainer = null
var _minimize_btn: Button = null

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_build_ui()
	EventBus.debug_log_message.connect(_on_log)
	# Restore minimized state
	var minimized := UIStateManager.get_minimized("debug_panel", false)
	if minimized:
		_content_vbox.hide()
		_minimize_btn.text    = "▲"
		custom_minimum_size.y = 32.0

# ── UI Construction ───────────────────────────────────────────────────────────

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	add_child(outer)

	# ── Title bar (drag handle + minimize) ────────────────────────────────────
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 4)
	outer.add_child(title_row)

	var title := Label.new()
	title.text = "  Debug Panel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	title.modulate = Color(0.75, 0.80, 1.0)
	title_row.add_child(title)

	_minimize_btn = Button.new()
	_minimize_btn.text = "▼"
	_minimize_btn.add_theme_font_size_override("font_size", 10)
	_minimize_btn.custom_minimum_size = Vector2(24, 24)
	_minimize_btn.pressed.connect(_on_minimize_toggle)
	title_row.add_child(_minimize_btn)

	# DraggablePanel — must be set up here (same pattern as all other panels)
	var _dragger := DraggablePanel.new()
	add_child(_dragger)
	_dragger.setup("debug_panel", DraggablePanel.Anchor.BOTTOM_RIGHT)

	# ── Content (collapsible) ─────────────────────────────────────────────────
	_content_vbox = VBoxContainer.new()
	_content_vbox.add_theme_constant_override("separation", 5)
	outer.add_child(_content_vbox)
	var vbox := _content_vbox  # alias for the rest of the method

	# Row 1 buttons
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 4)
	vbox.add_child(row1)
	_btn(row1, "Spawn Adventurer", _on_spawn)
	_btn(row1, "Advance Time",     _on_advance_time)

	# Row 2 buttons
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 4)
	vbox.add_child(row2)
	_btn(row2, "Dungeon Run",    _on_dungeon_run)
	_btn(row2, "Speed Cycle",    _on_speed_cycle)
	_btn(row2, "Pause/Play",     _on_pause_toggle)

	# Row 3 buttons
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 4)
	vbox.add_child(row3)
	_place_btn = _btn_ref(row3, "Place Building", _on_place_building)
	_road_btn  = _btn_ref(row3, "Road Tool",      _on_road_tool)
	_btn(row3, "Save/Load", _on_save_load)

	# Row 4 — new game controls
	var row4 := HBoxContainer.new()
	row4.add_theme_constant_override("separation", 4)
	vbox.add_child(row4)
	_map_size_btn = _btn_ref(row4, "Medium (20×20)", _on_map_size_cycle)
	_btn(row4, "New Game", _on_new_game)

	# Row 5 — callings (#244)
	var row5 := HBoxContainer.new()
	row5.add_theme_constant_override("separation", 4)
	vbox.add_child(row5)
	_btn(row5, "List Callings", _on_list_callings)
	_btn(row5, "Promote Adventurer", _on_promote)
	EventBus.building_placement_cancelled.connect(_on_placement_cancelled)
	EventBus.building_placed.connect(func(_id, _origin): _on_placement_cancelled())
	EventBus.road_mode_exited.connect(func(): _road_btn.text = "Road Tool")

	# Log label
	var log_hdr := Label.new()
	log_hdr.text = "Log:"
	log_hdr.add_theme_font_size_override("font_size", 11)
	log_hdr.modulate = Color(0.7, 0.7, 0.7)
	vbox.add_child(log_hdr)

	# Log output
	_log_output = RichTextLabel.new()
	_log_output.custom_minimum_size = Vector2(PANEL_WIDTH - 16, 170)
	_log_output.scroll_following  = true
	_log_output.selection_enabled = true
	_log_output.add_theme_font_size_override("normal_font_size", 11)
	vbox.add_child(_log_output)

func _btn(parent: HBoxContainer, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size.y = 26
	b.pressed.connect(cb)
	parent.add_child(b)

func _btn_ref(parent: HBoxContainer, label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size.y = 26
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

# ── Button Callbacks ──────────────────────────────────────────────────────────

func _on_spawn() -> void:
	var spawner: AdventurerSpawner = _find("AdventurerSpawner")
	if spawner:
		spawner.spawn_adventurer()
	else:
		EventBus.debug_log_message.emit("ERROR: AdventurerSpawner not found in scene")

func _on_list_callings() -> void:
	var spawner: AdventurerSpawner = _find("AdventurerSpawner")
	if not spawner:
		EventBus.debug_log_message.emit("ERROR: AdventurerSpawner not found in scene")
		return
	var all := spawner.get_all_adventurers()
	if all.is_empty():
		EventBus.debug_log_message.emit("Callings: no adventurers yet")
		return
	for a in all:
		EventBus.debug_log_message.emit(AdventurerSpawner.describe_calling(a))

func _on_promote() -> void:
	var spawner: AdventurerSpawner = _find("AdventurerSpawner")
	if not spawner:
		EventBus.debug_log_message.emit("ERROR: AdventurerSpawner not found in scene")
		return
	var id := spawner.get_lowest_ranked_adventurer()
	if id.is_empty() or not spawner.promote_adventurer(id):
		EventBus.debug_log_message.emit("Promote: no adventurer to promote")
		return
	EventBus.debug_log_message.emit("Promoted: " + AdventurerSpawner.describe_calling(spawner.get_adventurer(id)))

func _on_advance_time() -> void:
	GameState.advance_one_tick()

func _on_dungeon_run() -> void:
	var manager: DungeonRunManager = _find("DungeonRunManager")
	if not manager:
		EventBus.debug_log_message.emit("ERROR: DungeonRunManager not found in scene")
		return
	if not manager.send_idle_party():
		EventBus.debug_log_message.emit("Dungeon Run: could not send a party (one may already be inside)")

func _on_speed_cycle() -> void:
	# Cycle: 1× → 2× → 4× → 0.25× → 1×
	var speeds: Array[float] = [1.0, 2.0, 4.0, 0.25]
	var current: float = GameState.sim_speed
	var next_idx: int = 0
	for i in range(speeds.size()):
		if absf(speeds[i] - current) < 0.01:
			next_idx = (i + 1) % speeds.size()
			break
	GameState.set_sim_speed(speeds[next_idx])

func _on_pause_toggle() -> void:
	GameState.set_paused(not GameState.is_paused)

func _on_place_building() -> void:
	var placer: BuildingPlacer = _find("BuildingPlacer")
	if not placer:
		EventBus.debug_log_message.emit("ERROR: BuildingPlacer not found in scene")
		return
	if placer.is_placing():
		placer.exit_placement_mode()
		if _place_btn:
			_place_btn.text = "Place Building"
		return
	var buildings := DataRegistry.get_buildings_by_tier(1)
	# Filter out fixed-position buildings (dungeon entrance)
	buildings = buildings.filter(func(b: BuildingData) -> bool: return not b.fixed_position)
	if buildings.is_empty():
		EventBus.debug_log_message.emit("No T1 buildings registered")
		return
	# Sort by id for consistent cycling order
	buildings.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.id < b.id)
	_place_idx = _place_idx % buildings.size()
	var data: BuildingData = buildings[_place_idx]
	_place_idx = (_place_idx + 1) % buildings.size()
	if _place_btn:
		_place_btn.text = "Place: %s" % data.display_name
	placer.enter_placement_mode(data)

func _on_placement_cancelled() -> void:
	if _place_btn:
		_place_btn.text = "Place Building"

func _on_road_tool() -> void:
	var placer: RoadPlacer = _find("RoadPlacer")
	if not placer:
		EventBus.debug_log_message.emit("ERROR: RoadPlacer not found in scene")
		return
	if placer.is_road_mode():
		placer.exit_road_mode()
	else:
		# Exit building placement if active
		var bplacer: BuildingPlacer = _find("BuildingPlacer")
		if bplacer and bplacer.is_placing():
			bplacer.exit_placement_mode()
			if _place_btn:
				_place_btn.text = "Place Building"
		placer.enter_road_mode()
		if _road_btn:
			_road_btn.text = "Road Tool [ON]"

func _on_map_size_cycle() -> void:
	var next: int = (GameState.map_size + 1) % 3
	GameState.map_size = next
	if _map_size_btn:
		_map_size_btn.text = GameState.get_map_size_name()

func _on_new_game() -> void:
	SaveSystem.new_game(GameState.map_size)
	if _map_size_btn:
		_map_size_btn.text = GameState.get_map_size_name()

func _on_minimize_toggle() -> void:
	if _content_vbox == null:
		return
	var now_minimized := _content_vbox.visible  # true = currently visible → about to collapse
	_content_vbox.visible  = not now_minimized
	_minimize_btn.text     = "▲" if now_minimized else "▼"
	# Shrink the panel to just the title bar when collapsed so no empty background shows
	custom_minimum_size.y  = 32.0 if now_minimized else PANEL_HEIGHT
	UIStateManager.save_minimized("debug_panel", now_minimized)

func _on_save_load() -> void:
	var panel: SaveLoadPanel = _find("SaveLoadPanel")
	if panel:
		if panel.visible:
			panel.hide()
		else:
			panel.show()

# ── Log ───────────────────────────────────────────────────────────────────────

func _on_log(message: String) -> void:
	_log_lines.append(message)
	if _log_lines.size() > MAX_LOG_LINES:
		_log_lines.pop_front()
	_log_output.clear()
	for line in _log_lines:
		_log_output.add_text(line + "\n")

# ── Helpers ───────────────────────────────────────────────────────────────────

func _find(node_name: String) -> Node:
	return get_tree().root.find_child(node_name, true, false)
