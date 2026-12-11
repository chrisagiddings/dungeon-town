extends Node2D
class_name DungeonController
## Owns the dungeon's floors and the cross-section view (lives under DungeonRoot).
##
## First playable slice: floor 1 is generated and explorable; the floors below
## it are generated but stay UNEXPLORED (dark) so the cross-section shows depth.

const VISIBLE_FLOORS: int = 3

var floors: Array[DungeonFloor] = []
var grid_view: DungeonGridView

var actors_view: DungeonActorsView

func _ready() -> void:
	add_to_group("dungeon_controller")
	grid_view = DungeonGridView.new()
	grid_view.name = "DungeonGridView"
	add_child(grid_view)
	actors_view = DungeonActorsView.new()
	actors_view.name = "DungeonActorsView"
	actors_view.grid_view = grid_view
	add_child(actors_view)
	generate_floors(randi())

func generate_floors(base_seed: int) -> void:
	floors.clear()
	for i in range(VISIBLE_FLOORS):
		floors.append(DungeonFloor.generate(i + 1, base_seed + i * 7919))
	grid_view.set_floors(floors)

func get_floor(depth: int) -> DungeonFloor:
	## depth is 1-based (floor 1 = first floor under the entrance).
	if depth < 1 or depth > floors.size():
		return null
	return floors[depth - 1]

func get_bounds() -> Rect2:
	return grid_view.get_bounds()
