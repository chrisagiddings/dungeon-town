extends RefCounted
class_name DungeonFloor
## Data model for one dungeon floor in the cross-section view (GDD §8).
##
## A floor is a horizontal row of rooms, left to right, joined by doors.
## The Entry Chamber is always first, the Boss Chamber always last, and a
## Rest Alcove sits just before the boss. The middle rooms are shuffled
## from a seeded RNG so a floor layout is reproducible from its seed.
##
## Each room tracks a visual state: UNEXPLORED (dark) → ACTIVE (lit, party
## inside) → CLEARED (dimmed). Room contents (mobs, traps, chests) are filled
## in by the dungeon run, not here, so this class stays a pure layout model.

# ── Room types (subset of GDD §8 "Room Types" used by the first slice) ───────
enum RoomType { ENTRY, COMBAT, ELITE, TRAP, TREASURE, REST, BOSS }

enum RoomState { UNEXPLORED, ACTIVE, CLEARED }

const ROOM_TYPE_NAMES: Dictionary = {
	RoomType.ENTRY:    "Entry Chamber",
	RoomType.COMBAT:   "Combat Room",
	RoomType.ELITE:    "Elite Room",
	RoomType.TRAP:     "Trap Room",
	RoomType.TREASURE: "Treasure Room",
	RoomType.REST:     "Rest Alcove",
	RoomType.BOSS:     "Boss Chamber",
}

## Rooms between Entry and Rest, shuffled per floor.
## GDD: Combat is the most common room; Elite is ~20% of rooms.
const MIDDLE_ROOM_POOL: Array[int] = [
	RoomType.COMBAT, RoomType.COMBAT, RoomType.ELITE, RoomType.TRAP, RoomType.TREASURE,
]

signal room_state_changed(room_index: int, new_state: int)

# ── State ─────────────────────────────────────────────────────────────────────
var depth: int = 1             ## Floor number (1 = first floor below the entrance)
var seed_value: int = 0
var rooms: Array[Dictionary] = []
## Each room: { "index": int, "type": RoomType, "state": RoomState }

# ── Construction ──────────────────────────────────────────────────────────────

static func generate(floor_depth: int, floor_seed: int) -> DungeonFloor:
	var f := DungeonFloor.new()
	f.depth = floor_depth
	f.seed_value = floor_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = floor_seed

	var middle: Array[int] = MIDDLE_ROOM_POOL.duplicate()
	# Fisher–Yates with our own RNG so the order is seed-stable
	for i in range(middle.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = middle[i]
		middle[i] = middle[j]
		middle[j] = tmp

	var types: Array[int] = [RoomType.ENTRY]
	types.append_array(middle)
	types.append(RoomType.REST)
	types.append(RoomType.BOSS)

	for i in range(types.size()):
		f.rooms.append({ "index": i, "type": types[i], "state": RoomState.UNEXPLORED })
	return f

# ── Queries ───────────────────────────────────────────────────────────────────

func get_room_count() -> int:
	return rooms.size()

func get_room(index: int) -> Dictionary:
	if index < 0 or index >= rooms.size():
		return {}
	return rooms[index]

func get_room_type(index: int) -> int:
	return int(get_room(index).get("type", -1))

func get_room_state(index: int) -> int:
	return int(get_room(index).get("state", -1))

func get_connections(index: int) -> Array[int]:
	## Rooms joined to this one by a door. A floor is a single corridor of rooms,
	## so every room links to its left and right neighbours.
	var out: Array[int] = []
	if index > 0:
		out.append(index - 1)
	if index < rooms.size() - 1:
		out.append(index + 1)
	return out

func is_cleared() -> bool:
	for r in rooms:
		if int(r["state"]) != RoomState.CLEARED:
			return false
	return not rooms.is_empty()

static func room_type_name(type: int) -> String:
	return str(ROOM_TYPE_NAMES.get(type, "Unknown"))

# ── Mutation ──────────────────────────────────────────────────────────────────

func set_room_state(index: int, new_state: int) -> void:
	if index < 0 or index >= rooms.size():
		return
	if int(rooms[index]["state"]) == new_state:
		return
	rooms[index]["state"] = new_state
	room_state_changed.emit(index, new_state)

func reset_states() -> void:
	for i in range(rooms.size()):
		set_room_state(i, RoomState.UNEXPLORED)
