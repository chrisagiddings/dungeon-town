extends Node2D
class_name RoadLayer
## Draws all placed road tiles as isometric diamonds, colour-coded by tier.

const TILE_W: int = 64
const TILE_H: int = 32
const BORDER_COLOR: Color = Color(0.20, 0.18, 0.16, 0.65)

var _grid: RoadGrid = null

func _ready() -> void:
	await get_tree().process_frame
	_grid = get_parent().get_node_or_null("RoadGrid") as RoadGrid
	if _grid == null:
		push_error("RoadLayer: RoadGrid sibling not found")
		return
	EventBus.road_placed.connect(_on_road_changed)
	EventBus.road_removed.connect(_on_road_changed)
	EventBus.road_upgraded.connect(_on_road_changed.bind(Vector2i.ZERO))
	EventBus.game_loaded.connect(func(_s): queue_redraw())

func _on_road_changed(_tile = null) -> void:
	queue_redraw()

func _draw() -> void:
	if _grid == null:
		return
	var roads := _grid.get_road_tiles_with_tiers()
	for tile_var in roads.keys():
		var tile: Vector2i = tile_var as Vector2i
		var tier: int = int(roads[tile_var])
		var col: Color = PlaceholderColors.get_road_color(tier)
		_draw_iso_tile(_iso_to_screen(tile), col)

# ── Drawing ───────────────────────────────────────────────────────────────────

func _draw_iso_tile(center: Vector2, fill: Color) -> void:
	var pts := _tile_polygon(center)
	draw_colored_polygon(pts, fill)
	draw_polyline(pts, BORDER_COLOR, 1.0)

func _tile_polygon(center: Vector2) -> PackedVector2Array:
	var hw: float = TILE_W * 0.5
	var hh: float = TILE_H * 0.5
	return PackedVector2Array([
		Vector2(center.x,       center.y - hh),
		Vector2(center.x + hw,  center.y),
		Vector2(center.x,       center.y + hh),
		Vector2(center.x - hw,  center.y),
		Vector2(center.x,       center.y - hh),
	])

func _iso_to_screen(tile: Vector2i) -> Vector2:
	return Vector2(
		float(tile.x - tile.y) * float(TILE_W) * 0.5,
		float(tile.x + tile.y) * float(TILE_H) * 0.5
	)
