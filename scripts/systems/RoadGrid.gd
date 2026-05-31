extends Node
class_name RoadGrid
## Authoritative road data and 2D navigation grid.
## Tracks which tiles have roads, and maintains an AStar2D graph so future
## adventurer pathfinding can prefer roads over bare ground.
##
## Navigation costs:
##   Road tile       → weight 1.0 (fast)
##   Open ground     → weight 3.0 (slow, passable)
##   Building tile   → disconnected (impassable)

var GRID_SIZE: int = 20
const COST_GROUND: float = 3.0

## Path cost per road tier (lower = faster/preferred by pathfinder)
const COST_PER_TIER: Array[float] = [0.0, 1.0, 0.8, 0.6, 0.4]

## Upkeep in cp per tile per day per tier (fractional, accumulated daily)
const UPKEEP_PER_TIER: Array[float] = [0.0, 0.25, 0.5, 1.0, 2.0]

## Monthly resource upkeep per tile per tier — Array of Dictionaries {resource_id: amount}
## Charged once every 30 in-game days. Empty dict = no resource cost.
const MONTHLY_RESOURCE_UPKEEP: Array = [
	{},                                          # T0 (unused)
	{},                                          # T1 Dirt — no resource cost
	{"carved_stone": 1},                         # T2 Cobblestone — 1 carved stone/tile/month
	{"carved_stone": 2},                         # T3 Brick — 2 carved stone/tile/month
	{"carved_stone": 2, "iron_ingot": 1},        # T4 Paved — 2 carved stone + 1 iron ingot/tile/month
]

## Upgrade cost in copper per tile (tier N → N+1)
const UPGRADE_COST_PER_TILE: Array[int] = [0, 0, 50, 150, 500]

## Human-readable tier names
const TIER_NAMES: Array[String] = ["", "Dirt Road", "Cobblestone", "Brick Road", "Paved Road"]

const MAX_TIER: int = 4

# ── State ─────────────────────────────────────────────────────────────────────
var _roads: Dictionary = {}   # Vector2i → int (tier 1–4)
var _astar: AStar2D    = AStar2D.new()

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_build_nav_grid()
	EventBus.building_placed.connect(_on_building_placed)
	EventBus.building_demolished.connect(_on_building_demolished)
	EventBus.debug_log_message.emit("RoadGrid: ready")

# ── Public road API ───────────────────────────────────────────────────────────

func place_road(tile: Vector2i, tier: int = 1) -> void:
	if not _is_valid_tile(tile) or _roads.has(tile):
		return
	var t: int = clampi(tier, 1, MAX_TIER)
	_roads[tile] = t
	_astar.set_point_weight_scale(_tile_id(tile), COST_PER_TIER[t])
	EventBus.road_placed.emit(tile)

func upgrade_road(tile: Vector2i) -> bool:
	## Upgrade an existing road to the next tier. Returns false if already max tier
	## or tile has no road. Does NOT deduct gold — caller handles payment.
	if not _roads.has(tile):
		return false
	var current_tier: int = int(_roads[tile])
	if current_tier >= MAX_TIER:
		return false
	var new_tier: int = current_tier + 1
	_roads[tile] = new_tier
	_astar.set_point_weight_scale(_tile_id(tile), COST_PER_TIER[new_tier])
	EventBus.road_upgraded.emit(tile, new_tier)
	return true

func remove_road(tile: Vector2i) -> void:
	if not _roads.has(tile):
		return
	_roads.erase(tile)
	_astar.set_point_weight_scale(_tile_id(tile), COST_GROUND)
	EventBus.road_removed.emit(tile)

func has_road(tile: Vector2i) -> bool:
	return _roads.has(tile)

func get_road_tier(tile: Vector2i) -> int:
	return int(_roads.get(tile, 0))

func get_upgrade_cost(tile: Vector2i) -> int:
	var tier: int = get_road_tier(tile)
	if tier <= 0 or tier >= MAX_TIER:
		return 0
	return UPGRADE_COST_PER_TILE[tier + 1]

func get_road_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for t in _roads.keys():
		tiles.append(t as Vector2i)
	return tiles

func get_road_tiles_with_tiers() -> Dictionary:
	## Returns a copy of the full roads dict (Vector2i → tier int)
	return _roads.duplicate()

func get_road_count() -> int:
	return _roads.size()

func get_monthly_resource_cost() -> Dictionary:
	## Returns total resource quantities needed for one month of road upkeep.
	## Caller charges these once every 30 in-game days.
	var totals: Dictionary = {}
	for tile_var in _roads.keys():
		var tier: int = int(_roads[tile_var])
		if tier < 1 or tier >= MONTHLY_RESOURCE_UPKEEP.size():
			continue
		var cost: Dictionary = MONTHLY_RESOURCE_UPKEEP[tier]
		for res_id in cost.keys():
			totals[res_id] = totals.get(res_id, 0) + int(cost[res_id])
	return totals

func get_total_upkeep_per_day() -> float:
	## Returns total road upkeep in cp/day across all tiers
	var total: float = 0.0
	for tier in _roads.values():
		total += UPKEEP_PER_TIER[int(tier)]
	return total

func clear_roads() -> void:
	for tile in _roads.keys().duplicate():
		remove_road(tile as Vector2i)

func update_grid_size() -> void:
	## Rebuilds the navigation grid for the current GameState.grid_size.
	GRID_SIZE = GameState.grid_size
	_roads.clear()
	_astar = AStar2D.new()
	_build_nav_grid()

# ── Navigation API ────────────────────────────────────────────────────────────

func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	## Returns an array of tile coordinates from from→to, preferring roads.
	## Returns empty array if no path exists.
	var from_id := _tile_id(from)
	var to_id   := _tile_id(to)
	if not _astar.has_point(from_id) or not _astar.has_point(to_id):
		return []
	var raw: PackedVector2Array = _astar.get_point_path(from_id, to_id)
	var result: Array[Vector2i] = []
	for v in raw:
		result.append(Vector2i(int(v.x), int(v.y)))
	return result

func set_tile_passable(tile: Vector2i, passable: bool) -> void:
	## Used when buildings are placed (impassable) or demolished (passable).
	var id := _tile_id(tile)
	if not _astar.has_point(id):
		return
	_astar.set_point_disabled(id, not passable)

# ── EventBus handlers ─────────────────────────────────────────────────────────

func _on_building_placed(_instance_id: String, _origin: Vector2i) -> void:
	# Defer one frame so BuildingGrid is updated before we query it
	call_deferred("_sync_building_passability")

func _on_building_demolished(_instance_id: String) -> void:
	call_deferred("_sync_building_passability")

func _sync_building_passability() -> void:
	var grid: BuildingGrid = get_tree().root.find_child("BuildingGrid", true, false)
	if grid == null:
		return
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var tile := Vector2i(col, row)
			var passable := not grid.is_tile_occupied(tile)
			set_tile_passable(tile, passable)

# ── Nav grid construction ─────────────────────────────────────────────────────

func _build_nav_grid() -> void:
	# Add all points
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var tile := Vector2i(col, row)
			var id   := _tile_id(tile)
			_astar.add_point(id, Vector2(col, row), COST_GROUND)

	# Connect 4-directional neighbors
	for row in range(GRID_SIZE):
		for col in range(GRID_SIZE):
			var id := _tile_id(Vector2i(col, row))
			if col + 1 < GRID_SIZE:
				_astar.connect_points(id, _tile_id(Vector2i(col + 1, row)))
			if row + 1 < GRID_SIZE:
				_astar.connect_points(id, _tile_id(Vector2i(col, row + 1)))

func _tile_id(tile: Vector2i) -> int:
	return tile.y * GRID_SIZE + tile.x

func _is_valid_tile(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < GRID_SIZE and tile.y < GRID_SIZE
