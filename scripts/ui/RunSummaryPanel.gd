extends PanelContainer
class_name RunSummaryPanel
## Run summary shown when a party gets back to town (issue #45): outcome, rooms,
## kills, gold found, town tax, each adventurer's share, items, and party health.

const PANEL_W: float = 360.0
const PANEL_H: float = 340.0

var _title: Label
var _body: RichTextLabel
var _last_text: String = ""

func _ready() -> void:
	_build_ui()
	hide()
	var dragger := DraggablePanel.new()
	add_child(dragger)
	dragger.setup("run_summary", DraggablePanel.Anchor.CENTER)
	EventBus.dungeon_party_run_finished.connect(show_result)

func get_body_text() -> String:
	return _last_text

func show_result(result: Dictionary) -> void:
	var outcome: int = int(result.get("outcome", DungeonRun.Outcome.NONE))
	var col: String = "lime" if outcome == DungeonRun.Outcome.CLEARED else (
		"orange" if outcome == DungeonRun.Outcome.RETREATED else "red")
	_title.text = "Floor %d run — %s" % [int(result.get("floor", 1)), str(result.get("outcome_name", ""))]
	_title.add_theme_color_override("font_color", Color.from_string(col, Color.WHITE))

	var lines: Array[String] = []
	lines.append("Rooms cleared: %d / %d    Kills: %d    Rounds: %d" % [
		int(result.get("rooms_cleared", 0)), int(result.get("rooms_total", 0)),
		int(result.get("kills", 0)), int(result.get("rounds", 0))])
	lines.append("")
	lines.append("[b]Gold found:[/b] %s" % CurrencySystem.format(int(result.get("gold_total", 0))))
	if int(result.get("gold_lost", 0)) > 0:
		lines.append("[color=red]Lost in the retreat: %s[/color]" % CurrencySystem.format(int(result["gold_lost"])))
	lines.append("[color=gold]Dungeon tax to treasury (%d%%): +%s[/color]" % [
		roundi(float(result.get("tax_rate", 0.0)) * 100.0), CurrencySystem.format(int(result.get("tax", 0)))])
	lines.append("Each adventurer keeps: %s" % CurrencySystem.format(int(result.get("adventurer_share", 0))))
	lines.append("")
	lines.append("[b]Party[/b]")
	var items: Dictionary = result.get("items_by_adventurer", {})
	for m in result.get("party", []):
		var hp_col: String = "white" if int(m["hp"]) > 0 else "gray"
		var status: String = "%d/%d HP" % [int(m["hp"]), int(m["max_hp"])] if int(m["hp"]) > 0 else "carried out"
		var bag: Dictionary = items.get(m["id"], {})
		var carried: String = LootItems.describe(bag) if not bag.is_empty() else "no items"
		lines.append("[color=%s]%s (%s) — %s[/color]\n   [color=#aaa]%s[/color]" % [
			hp_col, m["name"], m["class_label"], status, carried])
	if not items.is_empty():
		lines.append("")
		lines.append("[color=#888]Items stay with the adventurers until a Guild Hall T2 opens the Materials Exchange.[/color]")
	_last_text = "\n".join(lines)
	_body.clear()
	_body.append_text(_last_text)
	show()

func _build_ui() -> void:
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var title_row := HBoxContainer.new()
	vbox.add_child(title_row)
	_title = Label.new()
	_title.text = "Run summary"
	_title.add_theme_font_size_override("font_size", 15)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.pressed.connect(hide)
	title_row.add_child(close)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 12)
	_body.add_theme_font_size_override("bold_font_size", 12)
	vbox.add_child(_body)
