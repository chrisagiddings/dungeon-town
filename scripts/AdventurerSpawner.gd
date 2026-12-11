extends Node
class_name AdventurerSpawner
## Adventurer arrival system (issue #28) and roster owner.
##
## An adventurer arrives at the town gate when all of these hold:
##   • town fame (GameState.fame_score) is at least MIN_FAME_FOR_ARRIVALS
##   • there is a free adventurer bed (no lodging = no arrivals)
##   • the arrival cooldown has elapsed (shorter at higher fame)
##   • the roster is below MAX_ADVENTURERS
## Which class arrives is weighted by the class-specific buildings in town
## (AdventurerGenerator.class_weights). Each arrival posts a HUD toast and an
## "Arrival & Origin" Chronicle entry.
##
## spawn_adventurer() is the forced path (debug button, dungeon-run stub): it
## skips the fame / lodging / cooldown checks but still respects MAX_ADVENTURERS.

# ── Constants ─────────────────────────────────────────────────────────────────
const MAX_ADVENTURERS: int = 10

const MIN_FAME_FOR_ARRIVALS: int = 5
const BASE_COOLDOWN_HOURS: float = 12.0   ## Game hours between arrivals at fame 0
const MIN_COOLDOWN_HOURS: float = 2.0
const FAME_PER_COOLDOWN_HOUR: int = 10    ## Every 10 fame shaves an hour off the cooldown

## Building lines whose capacity counts as adventurer beds (party lodges are for
## bonded parties only — see #138 — so they are not counted here).
const BED_LINES: Array[String] = ["lodging"]
## Mixed-occupancy housing: adventurer beds per building, by data id.
const MIXED_HOUSING_BEDS: Dictionary = {
	"boarding_house_t3": 4, "guild_dormitory_t3": 6,
	"estate_home_t4": 2, "adventurer_lodge_t4": 8,
}

## Why an arrival can't happen right now (get_arrival_block_reason()).
const BLOCK_NONE: String = ""
const BLOCK_ROSTER_FULL: String = "roster_full"
const BLOCK_LOW_FAME: String = "low_fame"
const BLOCK_NO_LODGING: String = "no_lodging"
const BLOCK_COOLDOWN: String = "cooldown"

# ── State ─────────────────────────────────────────────────────────────────────
var _next_id: int = 1
var _adventurers: Dictionary = {}          ## id → Adventurer
var _cooldown_remaining: float = 0.0       ## Game hours until the next arrival may happen
var _last_hour: float = -1.0
var _last_block_reason: String = BLOCK_NONE

var _grid: BuildingGrid = null
var _manager: UpgradeManager = null
var _generator: AdventurerGenerator = AdventurerGenerator.new()
var _callings: CallingSystem = CallingSystem.new()

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	EventBus.adventurer_entered_dungeon.connect(_on_adventurer_entered_dungeon)
	EventBus.adventurer_returned.connect(_on_adventurer_returned)
	EventBus.time_tick.connect(_on_time_tick)
	if is_inside_tree() and get_tree().root.find_child("BuildingGrid", true, false) != null:
		_grid    = get_tree().root.find_child("BuildingGrid",   true, false) as BuildingGrid
		_manager = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
	EventBus.debug_log_message.emit("AdventurerSpawner: ready (cap: %d)" % MAX_ADVENTURERS)

func setup(grid: BuildingGrid, manager: UpgradeManager = null, generator: AdventurerGenerator = null) -> void:
	## Dependency injection for tests (and anything that builds the spawner by hand).
	_grid = grid
	_manager = manager
	if generator != null:
		_generator = generator

# ── Arrival rules ─────────────────────────────────────────────────────────────

func get_arrival_block_reason() -> String:
	if _adventurers.size() >= MAX_ADVENTURERS:
		return BLOCK_ROSTER_FULL
	if GameState.fame_score < MIN_FAME_FOR_ARRIVALS:
		return BLOCK_LOW_FAME
	if get_free_beds() <= 0:
		return BLOCK_NO_LODGING
	if _cooldown_remaining > 0.0:
		return BLOCK_COOLDOWN
	return BLOCK_NONE

func can_arrive() -> bool:
	return get_arrival_block_reason() == BLOCK_NONE

func try_arrival() -> String:
	## Spawns one adventurer if every arrival rule passes. Returns its id or "".
	var reason := get_arrival_block_reason()
	if reason != BLOCK_NONE:
		if reason != _last_block_reason and reason != BLOCK_COOLDOWN:
			EventBus.debug_log_message.emit("Arrivals paused: %s" % reason)
		_last_block_reason = reason
		return ""
	_last_block_reason = BLOCK_NONE
	var adv_id := _spawn(true)
	_cooldown_remaining = get_cooldown_hours()
	return adv_id

func get_cooldown_hours() -> float:
	var hours: float = BASE_COOLDOWN_HOURS - float(GameState.fame_score) / float(FAME_PER_COOLDOWN_HOUR)
	return clampf(hours, MIN_COOLDOWN_HOURS, BASE_COOLDOWN_HOURS)

func get_cooldown_remaining() -> float:
	return _cooldown_remaining

func get_total_beds() -> int:
	var beds: int = 0
	for data_id in get_active_building_ids():
		if MIXED_HOUSING_BEDS.has(data_id):
			beds += int(MIXED_HOUSING_BEDS[data_id])
		elif BED_LINES.has(AdventurerData.building_line(data_id)):
			var bd := DataRegistry.get_building(data_id) as BuildingData
			if bd:
				beds += bd.capacity
	return beds

func get_free_beds() -> int:
	return maxi(0, get_total_beds() - _adventurers.size())

func get_active_building_ids() -> Array[String]:
	## Data ids of buildings that are built and switched on.
	var out: Array[String] = []
	if _grid == null:
		return out
	for p in _grid.get_placements():
		var iid: String = p.get("instance_id", "")
		if not p.get("enabled", true):
			continue
		if _manager != null and _manager.is_under_construction(iid):
			continue
		out.append(str(p.get("data_id", "")))
	return out

func get_gate_tile() -> Vector2i:
	## Town gate: centre of the south map edge (where arrivals walk in once
	## adventurers have scene nodes).
	return Vector2i(GameState.grid_size / 2, GameState.grid_size - 1)

# ── Roster API ────────────────────────────────────────────────────────────────

func spawn_adventurer() -> String:
	## Forced spawn (debug / dungeon stub). Returns its ID, or "" if at capacity.
	if _adventurers.size() >= MAX_ADVENTURERS:
		return ""
	return _spawn(false)

func promote_adventurer(adv_id: String) -> bool:
	## Debug / test hook (#244): moves an adventurer up one rank, raising their
	## level to that rank's minimum, through CallingSystem so the calling reveal
	## (C) and subclass choice (B) happen as they will once #32 lands.
	var a: Adventurer = _adventurers.get(adv_id, null)
	if a == null:
		return false
	var idx := AdventurerRanks.index_of(a.rank)
	if idx < 0 or idx >= AdventurerRanks.RANKS.size() - 1:
		return false
	var next_rank: String = AdventurerRanks.RANKS[idx + 1]
	a.level = maxi(a.level, int(AdventurerRanks.MIN_LEVEL[next_rank]))
	_callings.set_rank(a, next_rank, AdventurerData.line_tiers(get_active_building_ids()), GameState.current_day)
	return true

func get_lowest_ranked_adventurer() -> String:
	## ID of the adventurer with the lowest rank (ties: lowest ID), or "".
	var best: String = ""
	var best_idx: int = 999
	var ids: Array = _adventurers.keys()
	ids.sort()
	for id in ids:
		var idx := AdventurerRanks.index_of(_adventurers[id].rank)
		if idx < best_idx:
			best_idx = idx
			best = id
	return best

static func describe_calling(a: Adventurer) -> String:
	## One debug line: rank, level, calling (even while hidden), subclass, Higher Callings.
	var hc: Array[String] = []
	for h in a.higher_callings:
		hc.append(str(h.get("id", "")))
	return "%s [%s, lv %d] calling %s%s, subclass %s%s" % [
		a.get_full_name(), a.rank, a.level, a.calling,
		"" if a.is_calling_revealed() else " (hidden)",
		a.subclass if not a.subclass.is_empty() else "none",
		"" if hc.is_empty() else ", higher: " + ", ".join(hc)]

func get_adventurer(adv_id: String) -> Adventurer:
	return _adventurers.get(adv_id, null)

func get_all_adventurers() -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for a in _adventurers.values():
		out.append(a)
	return out

func get_idle_adventurer() -> String:
	## Returns an available (not-in-dungeon) adventurer ID, or "".
	for id in _adventurers.keys():
		if not _adventurers[id].in_dungeon:
			return id
	return ""

func get_idle_adventurers(max_count: int) -> Array[String]:
	## Up to max_count idle adventurer IDs, oldest first (dungeon party picker).
	var out: Array[String] = []
	var ids: Array = _adventurers.keys()
	ids.sort()
	for id in ids:
		if out.size() >= max_count:
			break
		if not _adventurers[id].in_dungeon:
			out.append(str(id))
	return out

func get_active_count() -> int:
	return _adventurers.size()

func get_idle_count() -> int:
	var count: int = 0
	for a in _adventurers.values():
		if not a.in_dungeon:
			count += 1
	return count

func get_save_data() -> Dictionary:
	var advs: Dictionary = {}
	for id in _adventurers.keys():
		advs[id] = _adventurers[id].to_dict()
	return {
		"version":            2,
		"next_id":            _next_id,
		"cooldown_remaining": _cooldown_remaining,
		"adventurers":        advs,
	}

func restore_from_save(data: Dictionary) -> void:
	_next_id            = int(data.get("next_id", 1))
	_cooldown_remaining = float(data.get("cooldown_remaining", 0.0))
	_adventurers.clear()
	var advs: Dictionary = data.get("adventurers", {})
	for id in advs.keys():
		var entry = advs[id]
		if entry is Dictionary:
			var a := Adventurer.from_dict(entry)
			a.id = str(id)
			_adventurers[str(id)] = a
		else:
			# v1 saves stored { id → in_dungeon: bool } — regenerate a profile for them.
			var legacy := _generator.generate(get_active_building_ids())
			legacy.id = str(id)
			legacy.in_dungeon = bool(entry)
			legacy.arrival_day = GameState.current_day
			_adventurers[str(id)] = legacy

# ── Internal ──────────────────────────────────────────────────────────────────

func _spawn(natural_arrival: bool) -> String:
	var a := _generator.generate(get_active_building_ids())
	if a == null:
		return ""
	a.id = "adv_%04d" % _next_id
	_next_id += 1
	a.arrival_day = GameState.current_day
	_adventurers[a.id] = a

	var cls := a.get_class_data()
	var class_name_str: String = cls.display_name if cls else a.class_id
	var title := a.get_title()
	var text := "%s, a level %d %s%s, arrived at the town gate." % [
		a.get_full_name(), a.level, class_name_str, " (%s)" % title if not title.is_empty() else ""]
	var entry := a.add_chronicle_entry(a.arrival_day, "arrival", "Arrived in %s." % GameState.town_name)

	EventBus.adventurer_spawned.emit(a.id)
	EventBus.adventurer_arrived.emit(a.id, get_gate_tile())
	EventBus.chronicle_entry_added.emit(a.id, entry)
	EventBus.toast_requested.emit(text, "arrival")
	EventBus.debug_log_message.emit(
		"%s  [%d/%d]%s" % [text, _adventurers.size(), MAX_ADVENTURERS, "" if natural_arrival else " (forced)"]
	)
	return a.id

func _on_time_tick(hour: float) -> void:
	var elapsed: float = GameState.HOURS_PER_TICK
	if _last_hour >= 0.0:
		elapsed = hour - _last_hour
		if elapsed <= 0.0:
			elapsed += float(GameState.HOURS_PER_DAY)
	_last_hour = hour
	advance_hours(elapsed)

func advance_hours(hours: float) -> void:
	## Counts down the cooldown and attempts an arrival once it has elapsed.
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - hours)
	if _cooldown_remaining <= 0.0 and not GameState.is_paused:
		try_arrival()

func _on_adventurer_entered_dungeon(adv_id: String) -> void:
	if adv_id in _adventurers:
		_adventurers[adv_id].in_dungeon = true

func _on_adventurer_returned(adv_id: String, _result: Dictionary) -> void:
	if adv_id in _adventurers:
		_adventurers[adv_id].in_dungeon = false
