extends PanelContainer
class_name TopBarUI
## Top-of-screen HUD: day counter, time, phase, gold balance, sim speed.
## Builds its own child nodes in _ready() so the .tscn stays simple.

# ── State ─────────────────────────────────────────────────────────────────────
var _day_label:   Label
var _time_label:  Label
var _phase_label: Label
var _gold_label:   Button   ## Clickable — opens TreasuryPanel
var _speed_label:  Label
var _import_label:   Label    ## Import alert — hidden when no imports active
var _shortage_btn:  Button   ## Shortage badge — shows halted building count
var _morale_label:  Label    ## Town morale indicator
var _view_btn:      Button   ## Town ↔ Dungeon view toggle

# ── Phase label colors ────────────────────────────────────────────────────────
const PHASE_COLORS: Dictionary = {
	0: Color(1.0, 0.90, 0.50),  # MORNING
	1: Color(0.8, 1.00, 0.80),  # DAY
	2: Color(1.0, 0.60, 0.30),  # EVENING
	3: Color(0.6, 0.60, 1.00),  # NIGHT
}

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_build_ui()
	_connect_signals()
	_refresh_all()

func _build_ui() -> void:
	# Anchor + offsets to guarantee full-width coverage regardless of CanvasLayer scaling
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor_left   = 0.0
	anchor_right  = 1.0
	anchor_top    = 0.0
	anchor_bottom = 0.0
	offset_left   = 0
	offset_right  = 0
	offset_top    = 0
	offset_bottom = 40
	custom_minimum_size = Vector2(0, 40)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 16)
	add_child(hbox)

	_day_label   = _label("Day 1", 14)
	_time_label  = _label("06:00 AM", 14)
	_phase_label = _label("[Morning]", 14, PHASE_COLORS[0])
	_speed_label = _label("Speed: 1x", 13, Color(0.8, 0.8, 0.8))

	# Gold label is a clickable Button to open the Treasury panel
	var gold_btn := Button.new()
	gold_btn.text = "Gold: 0"
	gold_btn.add_theme_font_size_override("font_size", 14)
	gold_btn.flat = true
	gold_btn.modulate = Color(1.0, 0.85, 0.20)
	gold_btn.pressed.connect(_on_gold_pressed)
	_gold_label = gold_btn  # reuse the label ref for text updates

	hbox.add_child(_day_label)
	_sep(hbox)
	hbox.add_child(_time_label)
	hbox.add_child(_phase_label)
	_sep(hbox)
	hbox.add_child(_gold_label)
	_sep(hbox)
	hbox.add_child(_speed_label)
	_sep(hbox)

	# Stockpile shortcut button — opens StockpilePanel without needing
	# to select a storage building first.
	var stock_btn := Button.new()
	stock_btn.text = "📦 Stockpile"
	stock_btn.add_theme_font_size_override("font_size", 12)
	stock_btn.flat = true
	stock_btn.modulate = Color(0.85, 0.95, 0.85)
	stock_btn.pressed.connect(_on_stockpile_pressed)
	hbox.add_child(stock_btn)

	# Town ↔ Dungeon view toggle (also bound to Tab)
	_view_btn = Button.new()
	_view_btn.text = "⛏ Dungeon"
	_view_btn.tooltip_text = "Switch to the dungeon cross-section (Tab)"
	_view_btn.add_theme_font_size_override("font_size", 12)
	_view_btn.flat = true
	_view_btn.modulate = Color(0.80, 0.75, 1.0)
	_view_btn.pressed.connect(_on_view_pressed)
	hbox.add_child(_view_btn)

	# Import alert (hidden by default, shown when auto-importing)
	_import_label = Label.new()
	_import_label.add_theme_font_size_override("font_size", 11)
	_import_label.modulate = Color(1.0, 0.65, 0.2)
	_import_label.visible = false
	hbox.add_child(_import_label)

	# Shortage badge — opens ShortagePanel
	_shortage_btn = Button.new()
	_shortage_btn.text = ""
	_shortage_btn.add_theme_font_size_override("font_size", 12)
	_shortage_btn.flat = true
	_shortage_btn.modulate = Color(1.0, 0.55, 0.1)
	_shortage_btn.visible = false
	_shortage_btn.pressed.connect(_on_shortage_pressed)
	hbox.add_child(_shortage_btn)

	# Morale indicator
	_sep(hbox)
	_morale_label = Label.new()
	_morale_label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(_morale_label)
	_update_morale_label(GameState.town_morale)

func _label(txt: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.modulate = color
	return l

func _sep(parent: HBoxContainer) -> void:
	var s := Label.new()
	s.text = "|"
	s.modulate = Color(1, 1, 1, 0.25)
	parent.add_child(s)

# ── Signals ───────────────────────────────────────────────────────────────────

func _connect_signals() -> void:
	EventBus.time_tick.connect(_on_time_tick)
	EventBus.day_started.connect(_on_day_started)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.gold_changed.connect(_on_gold_changed)
	EventBus.sim_speed_changed.connect(_on_speed_changed)
	EventBus.sim_paused.connect(_on_paused)
	EventBus.resource_imported.connect(_on_resource_imported)
	EventBus.morale_changed.connect(func(v, _d): _update_morale_label(v))
	EventBus.production_halted.connect(func(_a,_b): _on_shortage_changed())
	EventBus.shortage_cleared.connect(func(_a): _on_shortage_changed())
	EventBus.day_started.connect(func(_d): _on_shortage_changed())
	EventBus.view_mode_changed.connect(_on_view_mode_changed)

func _refresh_all() -> void:
	_day_label.text   = "Day %d" % GameState.current_day
	_time_label.text  = GameState.get_time_string()
	_phase_label.text = "[%s]" % GameState.get_phase_name()
	_gold_label.text  = CurrencySystem.format(EconomyState.gold, true)

func _on_time_tick(_hour: float) -> void:
	_time_label.text = GameState.get_time_string()
	_day_label.text  = "Day %d" % GameState.current_day

func _on_day_started(day: int) -> void:
	_day_label.text = "Day %d" % day
	if _import_label:
		_import_label.visible = false  # cleared at day start; re-shown if imports fire

func _on_phase_changed(phase_int: int) -> void:
	_phase_label.text    = "[%s]" % GameState.get_phase_name()
	_phase_label.modulate = PHASE_COLORS.get(phase_int, Color.WHITE)

func _on_gold_changed(new_amount: int, _delta: int) -> void:
	_gold_label.text = CurrencySystem.format(new_amount, true)

func _on_speed_changed(speed: float) -> void:
	_speed_label.text = "Speed: %sx" % str(snappedf(speed, 0.01))

func _on_paused(paused: bool) -> void:
	_speed_label.text = "PAUSED" if paused else "Speed: %sx" % str(snappedf(GameState.sim_speed, 0.01))
	_speed_label.modulate = Color(1.0, 0.5, 0.5) if paused else Color(0.8, 0.8, 0.8)

func _on_shortage_changed() -> void:
	var count: int = ShortageTracker.shortage_count()
	if count > 0:
		_shortage_btn.text    = "⚠ %d halted" % count
		_shortage_btn.visible = true
	else:
		_shortage_btn.visible = false

func _on_shortage_pressed() -> void:
	var panel: ShortagePanel = get_tree().root.find_child("ShortagePanel", true, false)
	if panel:
		panel.open_toggle()

func _update_morale_label(value: int) -> void:
	var icon: String
	var col: Color
	if value >= 80:
		icon = "✨"; col = Color(0.4, 1.0, 0.6)
	elif value >= 60:
		icon = "😊"; col = Color(0.7, 1.0, 0.7)
	elif value >= 40:
		icon = "😐"; col = Color(0.9, 0.9, 0.6)
	elif value >= 20:
		icon = "😟"; col = Color(1.0, 0.65, 0.3)
	else:
		icon = "😠"; col = Color(1.0, 0.3, 0.3)
	_morale_label.text    = "%s %d" % [icon, value]
	_morale_label.modulate = col

func _on_gold_pressed() -> void:
	var panel: TreasuryPanel = get_tree().root.find_child("TreasuryPanel", true, false)
	if panel:
		panel.open_toggle()

func _on_resource_imported(_id: String, _amt: int, _cost: int) -> void:
	var imports := ImportManager.get_active_imports()
	if imports.is_empty():
		_import_label.visible = false
		return
	var names := imports.map(func(r): return ResourceInventory.get_display_name(r))
	# Deduplicate
	var seen := {}
	var unique: Array[String] = []
	for n in names:
		if not seen.has(n): unique.append(n); seen[n] = true
	_import_label.text    = "⚠ Importing: %s" % ", ".join(unique)
	_import_label.visible = true

func _on_stockpile_pressed() -> void:
	var panel: StockpilePanel = get_tree().root.find_child("StockpilePanel", true, false)
	if panel == null:
		return
	if panel.visible:
		panel.hide()
	else:
		panel.open_global()
		panel.show()

func _on_view_pressed() -> void:
	var vmc: ViewModeController = get_tree().root.find_child("ViewModeController", true, false)
	if vmc:
		vmc.toggle()

func _on_view_mode_changed(mode: int) -> void:
	if mode == ViewModeController.ViewMode.DUNGEON:
		_view_btn.text = "🏘 Town"
		_view_btn.tooltip_text = "Return to town view (Tab)"
	else:
		_view_btn.text = "⛏ Dungeon"
		_view_btn.tooltip_text = "Switch to the dungeon cross-section (Tab)"
