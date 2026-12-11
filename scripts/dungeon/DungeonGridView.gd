extends Node2D
class_name DungeonGridView
## Cross-section renderer for the dungeon (GDD §8, issue #40).
##
## Draws one or more DungeonFloor models stacked vertically on a TileMapLayer:
##   • each room is a block of tiles coloured by room type (placeholder art)
##   • room state changes the shade: unexplored = dark, active = lit, cleared = dimmed
##   • rooms are separated by rock walls with a door gap at floor level
##   • floors are separated by a band of rock with a separator line
##
## The TileSet is generated in code from flat colours so no art assets are
## needed yet. Swap `_build_tileset()` for a real atlas when art lands.

# ── Layout (in tiles) ─────────────────────────────────────────────────────────
const TILE_PX: int = 16
const ROOM_W: int = 12      ## Interior width of a room
const ROOM_H: int = 7       ## Interior height of a room
const WALL: int = 1         ## Wall thickness between rooms / above / below
const DOOR_H: int = 3       ## Door gap height (from the room floor up)
const FLOOR_GAP: int = 3    ## Rock rows between two floors
const ROCK_MARGIN: int = 40 ## Rock drawn beyond the rooms so panning never shows the void

# ── Atlas layout: column = room type, row = room state; last column = terrain ─
const SOURCE_ID: int = 0
const TERRAIN_COL: int = 7
const ROCK_TILE: Vector2i = Vector2i(TERRAIN_COL, 0)
const WALL_TILE: Vector2i = Vector2i(TERRAIN_COL, 1)
const DOOR_TILE: Vector2i = Vector2i(TERRAIN_COL, 2)

const ROOM_COLORS: Dictionary = {
	DungeonFloor.RoomType.ENTRY:    Color(0.48, 0.45, 0.58),
	DungeonFloor.RoomType.COMBAT:   Color(0.58, 0.32, 0.30),
	DungeonFloor.RoomType.ELITE:    Color(0.66, 0.26, 0.58),
	DungeonFloor.RoomType.TRAP:     Color(0.70, 0.52, 0.20),
	DungeonFloor.RoomType.TREASURE: Color(0.85, 0.72, 0.22),
	DungeonFloor.RoomType.REST:     Color(0.26, 0.58, 0.42),
	DungeonFloor.RoomType.BOSS:     Color(0.80, 0.16, 0.16),
}
const ROCK_COLOR: Color = Color(0.16, 0.14, 0.20)  ## GDD §15: dungeon env = dark grey/purple
const WALL_COLOR: Color = Color(0.28, 0.25, 0.33)
const DOOR_COLOR: Color = Color(0.42, 0.30, 0.18)
const SEPARATOR_COLOR: Color = Color(0.55, 0.50, 0.70, 0.8)

# ── State ─────────────────────────────────────────────────────────────────────
var _layer: TileMapLayer
var _floors: Array[DungeonFloor] = []
var _labels: Dictionary = {}       ## "f:r" → Label
var _separators: Array[Line2D] = []

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _init() -> void:
	_layer = TileMapLayer.new()
	_layer.name = "RoomTiles"
	_layer.tile_set = _build_tileset()
	add_child(_layer)

# ── Public API ────────────────────────────────────────────────────────────────

func set_floors(floors: Array[DungeonFloor]) -> void:
	for f in _floors:
		if f.room_state_changed.is_connected(_on_room_state_changed):
			f.room_state_changed.disconnect(_on_room_state_changed)
	_floors = floors
	for i in range(_floors.size()):
		_floors[i].room_state_changed.connect(_on_room_state_changed.bind(i))
	_rebuild()

func get_floor_count() -> int:
	return _floors.size()

func get_tile_layer() -> TileMapLayer:
	return _layer

func get_room_tile_rect(floor_idx: int, room_idx: int) -> Rect2i:
	## Interior tiles of a room, in TileMapLayer cell coordinates.
	var x: int = WALL + room_idx * (ROOM_W + WALL)
	var y: int = floor_idx * _floor_stride() + WALL
	return Rect2i(x, y, ROOM_W, ROOM_H)

func get_room_rect(floor_idx: int, room_idx: int) -> Rect2:
	## Interior of a room in this node's local pixel space.
	var r := get_room_tile_rect(floor_idx, room_idx)
	return Rect2(Vector2(r.position * TILE_PX), Vector2(r.size * TILE_PX))

func get_bounds() -> Rect2:
	## Pixel bounds of everything drawn (used to clamp the dungeon camera).
	var max_rooms: int = 0
	for f in _floors:
		max_rooms = max(max_rooms, f.get_room_count())
	var w: int = WALL + max_rooms * (ROOM_W + WALL)
	var h: int = _floors.size() * _floor_stride() - FLOOR_GAP
	return Rect2(Vector2.ZERO, Vector2(w, max(h, 0)) * TILE_PX)

static func atlas_coords_for(room_type: int, room_state: int) -> Vector2i:
	return Vector2i(room_type, room_state)

# ── Building the grid ─────────────────────────────────────────────────────────

func _floor_stride() -> int:
	return ROOM_H + 2 * WALL + FLOOR_GAP

func _rebuild() -> void:
	_layer.clear()
	for l in _labels.values():
		(l as Node).queue_free()
	_labels.clear()
	for s in _separators:
		s.queue_free()
	_separators.clear()

	var bounds_tiles: Vector2i = Vector2i(get_bounds().size) / TILE_PX
	# Rock background behind everything
	for x in range(-ROCK_MARGIN, bounds_tiles.x + ROCK_MARGIN):
		for y in range(-ROCK_MARGIN, bounds_tiles.y + ROCK_MARGIN):
			_layer.set_cell(Vector2i(x, y), SOURCE_ID, ROCK_TILE)

	for fi in range(_floors.size()):
		var f: DungeonFloor = _floors[fi]
		var top: int = fi * _floor_stride()
		var floor_w: int = WALL + f.get_room_count() * (ROOM_W + WALL)
		# Ceiling and floor walls
		for x in range(floor_w):
			_layer.set_cell(Vector2i(x, top), SOURCE_ID, WALL_TILE)
			_layer.set_cell(Vector2i(x, top + ROOM_H + WALL), SOURCE_ID, WALL_TILE)
		# Side walls with door gaps between connected rooms
		for ri in range(f.get_room_count() + 1):
			var wx: int = ri * (ROOM_W + WALL)
			for y in range(top + WALL, top + WALL + ROOM_H):
				var is_door: bool = ri > 0 and ri < f.get_room_count() \
					and y >= top + WALL + ROOM_H - DOOR_H
				_layer.set_cell(Vector2i(wx, y), SOURCE_ID, DOOR_TILE if is_door else WALL_TILE)
		for ri in range(f.get_room_count()):
			_paint_room(fi, ri)
			_add_label(fi, ri)
		if fi > 0:
			_add_separator(top)

func _paint_room(floor_idx: int, room_idx: int) -> void:
	var f: DungeonFloor = _floors[floor_idx]
	var coords := atlas_coords_for(f.get_room_type(room_idx), f.get_room_state(room_idx))
	var r := get_room_tile_rect(floor_idx, room_idx)
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			_layer.set_cell(Vector2i(x, y), SOURCE_ID, coords)

func _add_label(floor_idx: int, room_idx: int) -> void:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	var rect := get_room_rect(floor_idx, room_idx)
	lbl.position = rect.position + Vector2(4, 2)
	lbl.size = Vector2(rect.size.x - 8, 14)
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)
	_labels["%d:%d" % [floor_idx, room_idx]] = lbl
	_update_label(floor_idx, room_idx)

func _update_label(floor_idx: int, room_idx: int) -> void:
	var lbl: Label = _labels.get("%d:%d" % [floor_idx, room_idx])
	if lbl == null:
		return
	var f: DungeonFloor = _floors[floor_idx]
	if f.get_room_state(room_idx) == DungeonFloor.RoomState.UNEXPLORED:
		lbl.text = "?"
	else:
		lbl.text = DungeonFloor.room_type_name(f.get_room_type(room_idx))

func _add_separator(floor_top: int) -> void:
	var line := Line2D.new()
	var y: float = (floor_top - FLOOR_GAP / 2.0) * TILE_PX
	line.points = PackedVector2Array([
		Vector2(-2 * TILE_PX, y), Vector2(get_bounds().size.x + 2 * TILE_PX, y)
	])
	line.width = 2.0
	line.default_color = SEPARATOR_COLOR
	add_child(line)
	_separators.append(line)

func get_label_text(floor_idx: int, room_idx: int) -> String:
	var lbl: Label = _labels.get("%d:%d" % [floor_idx, room_idx])
	return lbl.text if lbl else ""

func _on_room_state_changed(room_idx: int, _new_state: int, floor_idx: int) -> void:
	_paint_room(floor_idx, room_idx)
	_update_label(floor_idx, room_idx)

# ── Placeholder TileSet ──────────────────────────────────────────────────────

static func shade_for_state(base: Color, state: int) -> Color:
	match state:
		DungeonFloor.RoomState.UNEXPLORED:
			return base.darkened(0.82)
		DungeonFloor.RoomState.ACTIVE:
			return base.lightened(0.08)
		DungeonFloor.RoomState.CLEARED:
			var dim := base.darkened(0.45)
			return dim.lerp(Color(dim.get_luminance(), dim.get_luminance(), dim.get_luminance()), 0.4)
	return base

func _build_tileset() -> TileSet:
	var cols: int = TERRAIN_COL + 1
	var img := Image.create(cols * TILE_PX, 3 * TILE_PX, false, Image.FORMAT_RGBA8)
	for type in ROOM_COLORS.keys():
		for state in [DungeonFloor.RoomState.UNEXPLORED, DungeonFloor.RoomState.ACTIVE,
				DungeonFloor.RoomState.CLEARED]:
			_fill_tile(img, Vector2i(int(type), int(state)),
				shade_for_state(ROOM_COLORS[type], int(state)), false)
	_fill_tile(img, ROCK_TILE, ROCK_COLOR, false)
	_fill_tile(img, WALL_TILE, WALL_COLOR, true)
	_fill_tile(img, DOOR_TILE, DOOR_COLOR, true)

	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(TILE_PX, TILE_PX)
	for x in range(cols):
		for y in range(3):
			src.create_tile(Vector2i(x, y))

	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_PX, TILE_PX)
	ts.add_source(src, SOURCE_ID)
	return ts

func _fill_tile(img: Image, coords: Vector2i, color: Color, bordered: bool) -> void:
	var origin := coords * TILE_PX
	img.fill_rect(Rect2i(origin, Vector2i(TILE_PX, TILE_PX)), color)
	if bordered:
		var edge := color.darkened(0.35)
		img.fill_rect(Rect2i(origin, Vector2i(TILE_PX, 1)), edge)
		img.fill_rect(Rect2i(origin, Vector2i(1, TILE_PX)), edge)
