extends Node
class_name ViewModeController
## Switches between Town view and the Dungeon cross-section view (issue #38).
##
## Town view: TownRoot visible and processing, camera free to pan/zoom/rotate.
## Dungeon view: TownRoot hidden and its input disabled (no accidental building
## placement), DungeonRoot shown, camera locked to 0° and clamped to the dungeon.
##
## Toggle: Tab key, or the Dungeon/Town button in the TopBar.
## The zoom + dissolve transition (#37/#39) is out of scope; this is a cut.

enum ViewMode { TOWN, DUNGEON }

var mode: int = ViewMode.TOWN

var _town_root: Node2D = null
var _dungeon_root: Node2D = null
var _camera: CameraRig = null

func _ready() -> void:
	if _town_root != null or _dungeon_root != null:
		return  # Already wired by setup() (tests)
	var parent := get_parent()
	setup(
		parent.get_node_or_null("TownRoot") as Node2D,
		parent.get_node_or_null("DungeonRoot") as Node2D,
		parent.get_node_or_null("Camera2D") as CameraRig,
	)

func setup(town_root: Node2D, dungeon_root: Node2D, camera: CameraRig) -> void:
	_town_root = town_root
	_dungeon_root = dungeon_root
	_camera = camera
	_apply()

func toggle() -> void:
	set_mode(ViewMode.TOWN if mode == ViewMode.DUNGEON else ViewMode.DUNGEON)

func set_mode(new_mode: int) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	_apply()
	EventBus.view_mode_changed.emit(mode)
	EventBus.debug_log_message.emit(
		"View: %s" % ("Dungeon (Tab to return)" if mode == ViewMode.DUNGEON else "Town")
	)

func is_dungeon_view() -> bool:
	return mode == ViewMode.DUNGEON

func _apply() -> void:
	var in_dungeon: bool = mode == ViewMode.DUNGEON
	if _town_root:
		_town_root.visible = not in_dungeon
		_town_root.process_mode = Node.PROCESS_MODE_DISABLED if in_dungeon else Node.PROCESS_MODE_INHERIT
	if _dungeon_root:
		_dungeon_root.visible = in_dungeon
	if _camera:
		_camera.set_dungeon_mode(in_dungeon, _dungeon_bounds())

func _dungeon_bounds() -> Rect2:
	if _dungeon_root == null:
		return Rect2()
	for child in _dungeon_root.get_children():
		if child.has_method("get_bounds"):
			var local: Rect2 = child.get_bounds()
			return Rect2(local.position + (child as Node2D).position + _dungeon_root.position, local.size)
	return Rect2()

func _input(event: InputEvent) -> void:
	## Handled in _input (before the GUI) so Tab still toggles the view after a
	## toolbar button has taken keyboard focus; otherwise Godot's ui_focus_next
	## would consume it (#238). Text fields keep Tab for themselves.
	if is_tab_toggle(event) and not _text_field_has_focus():
		toggle()
		get_viewport().set_input_as_handled()

static func is_tab_toggle(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_TAB \
		and not key.shift_pressed and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed

func _text_field_has_focus() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit
