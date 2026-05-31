extends PanelContainer
class_name TreasuryPanel
## Treasury panel — shows gold balance, daily income/expenses, trend, and
## a recent transaction log. Opened by clicking the gold display in the TopBar.

const PANEL_W: float = 320.0
const PANEL_H: float = 400.0

var _balance_label:    Label
var _today_in_label:   Label
var _today_out_label:  Label
var _net_label:        Label
var _trend_label:      Label
var _bankruptcy_label: Label
var _log_output:       RichTextLabel

func _ready() -> void:
	_build_ui()
	hide()
	var _dragger := DraggablePanel.new()
	add_child(_dragger)
	_dragger.setup("treasury", DraggablePanel.Anchor.TOP_RIGHT)
	EventBus.gold_changed.connect(func(_a, _b): _refresh())
	EventBus.day_started.connect(func(_d): _refresh())

func open_toggle() -> void:
	if visible:
		hide()
	else:
		_refresh()
		show()

# ── Refresh ───────────────────────────────────────────────────────────────────

func _refresh() -> void:
	_balance_label.text   = "Balance:   %s" % CurrencySystem.format(EconomyState.gold)

	var today_in:  int = EconomyState.today_income
	var today_out: int = EconomyState.today_expenses
	var today_net: int = today_in - today_out

	_today_in_label.text  = "+%s income today" % CurrencySystem.format(today_in, true)
	_today_out_label.text = "-%s expenses today" % CurrencySystem.format(today_out, true)

	var net_col: Color
	if today_net > 0:
		_net_label.text = "Net today: +%s  ↑" % CurrencySystem.format(today_net, true)
		_trend_label.text = "↑ Profitable"
		net_col = Color(0.3, 1.0, 0.4)
	elif today_net < 0:
		_net_label.text = "Net today: -%s  ↓" % CurrencySystem.format(abs(today_net), true)
		_trend_label.text = "↓ Running deficit"
		net_col = Color(1.0, 0.35, 0.35)
	else:
		_net_label.text = "Net today: 0 g  →"
		_trend_label.text = "→ Breaking even"
		net_col = Color(0.9, 0.9, 0.5)

	_net_label.modulate   = net_col
	_trend_label.modulate = net_col

	# Days until bankruptcy (only meaningful when running a deficit)
	if today_net < 0 and EconomyState.gold > 0:
		var days: int = EconomyState.gold / abs(today_net)
		_bankruptcy_label.text    = "Runway: ~%d days at current burn" % days
		_bankruptcy_label.visible = true
	else:
		_bankruptcy_label.visible = false

	# Transaction log — last 20 entries, newest first
	_log_output.clear()
	var log := EconomyState.transaction_log.duplicate()
	log.reverse()
	var shown: int = 0
	for entry in log:
		if shown >= 20:
			break
		var day_str: String = "Day %d" % int(entry.get("day", 0))
		var delta:   int    = int(entry.get("delta", 0))
		var label:   String = str(entry.get("label", ""))
		var col:     String = "green" if delta > 0 else "red"
		var sign:    String = "+" if delta > 0 else ""
		_log_output.append_text(
			"[color=gray]%s[/color]  [color=%s]%s%dg[/color]  %s\n" % [
				day_str, col, sign, delta, label
			]
		)
		shown += 1

# ── UI ────────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "  Treasury"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	header.add_child(title)
	var close := Button.new()
	close.text = "×"
	close.add_theme_font_size_override("font_size", 14)
	close.custom_minimum_size = Vector2(28, 28)
	close.pressed.connect(func(): hide())
	header.add_child(close)

	_add_sep(vbox)

	# Balance
	_balance_label = _stat(vbox, 15)
	_balance_label.modulate = Color(1.0, 0.85, 0.2)

	_add_sep(vbox)

	# Today's flow
	_today_in_label  = _stat(vbox, 12)
	_today_in_label.modulate = Color(0.5, 1.0, 0.5)
	_today_out_label = _stat(vbox, 12)
	_today_out_label.modulate = Color(1.0, 0.5, 0.5)
	_net_label       = _stat(vbox, 12)
	_trend_label     = _stat(vbox, 11)

	# Bankruptcy runway
	_bankruptcy_label = _stat(vbox, 11)
	_bankruptcy_label.modulate = Color(1.0, 0.6, 0.2)
	_bankruptcy_label.visible  = false

	_add_sep(vbox)

	var log_hdr := Label.new()
	log_hdr.text = "Recent Transactions"
	log_hdr.add_theme_font_size_override("font_size", 11)
	log_hdr.modulate = Color(0.65, 0.65, 0.65)
	vbox.add_child(log_hdr)

	_log_output = RichTextLabel.new()
	_log_output.bbcode_enabled   = true
	_log_output.scroll_following = true
	_log_output.fit_content      = false
	_log_output.custom_minimum_size = Vector2(PANEL_W - 16, 200)
	_log_output.add_theme_font_size_override("normal_font_size", 10)
	vbox.add_child(_log_output)

func _stat(parent: VBoxContainer, size: int = 12) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l

func _add_sep(parent: VBoxContainer) -> void:
	var s := HSeparator.new()
	s.add_theme_constant_override("separation", 3)
	parent.add_child(s)
