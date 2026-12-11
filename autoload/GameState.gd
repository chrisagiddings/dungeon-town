extends Node
## GameState — authoritative source for simulation state.
## Owns the time tick loop and phase transitions.

enum Phase { MORNING, DAY, EVENING, NIGHT }
enum MapSize { SMALL = 0, MEDIUM = 1, LARGE = 2 }

## Grid dimensions per map size
const MAP_GRID_SIZES: Dictionary = {
	MapSize.SMALL:  16,
	MapSize.MEDIUM: 20,
	MapSize.LARGE:  28,
}

## Valid dungeon entrance footprint sizes per map size
const MAP_ENTRANCE_SIZES: Dictionary = {
	MapSize.SMALL:  [Vector2i(1, 1), Vector2i(2, 2)],
	MapSize.MEDIUM: [Vector2i(2, 2), Vector2i(3, 3)],
	MapSize.LARGE:  [Vector2i(3, 3), Vector2i(5, 5)],
}

# ── Constants ─────────────────────────────────────────────────────────────────
const HOURS_PER_DAY: int = 24
const TICK_REAL_SECONDS: float = 1.0   ## Real seconds per game tick at 1× speed
const HOURS_PER_TICK: float = 0.5      ## Game hours advanced per tick
const STARTING_FAME: int = 10          ## Enough for arrivals from day one (AdventurerSpawner.MIN_FAME_FOR_ARRIVALS)

# ── State ─────────────────────────────────────────────────────────────────────
var current_day: int = 1
var current_hour: float = 6.0          ## Starts at 6 AM
var current_phase: Phase = Phase.MORNING
var is_paused: bool = false
var sim_speed: float = 1.0
var town_name:       String = "Dungeon Town"
var town_morale:     int    = 50  ## 0–100; 50 = neutral starting point
var fame_score:      int    = STARTING_FAME  ## Drives adventurer arrivals; formula lands with #34
var map_size:        int    = MapSize.MEDIUM
var grid_size:       int    = MAP_GRID_SIZES[MapSize.MEDIUM]
var imports_enabled: bool   = true   ## Set false to block auto-import (challenge mode)

var dungeon_entrance_origin: Vector2i = Vector2i(-1, -1)  ## -1 = not yet placed
var dungeon_entrance_size:   Vector2i = Vector2i(3, 3)

var _tick_accumulator: float = 0.0

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	if is_paused:
		return
	_tick_accumulator += delta * sim_speed
	if _tick_accumulator >= TICK_REAL_SECONDS:
		_tick_accumulator -= TICK_REAL_SECONDS
		_advance_time()

# ── Public API ────────────────────────────────────────────────────────────────

func advance_one_tick() -> void:
	## Manually advance time by one tick (used by debug panel).
	_advance_time()

func set_paused(paused: bool) -> void:
	is_paused = paused
	EventBus.sim_paused.emit(paused)

func set_sim_speed(speed: float) -> void:
	sim_speed = clamp(speed, 0.25, 8.0)
	EventBus.sim_speed_changed.emit(sim_speed)

func get_time_string() -> String:
	var hour: int = int(current_hour)
	var minutes: int = int((current_hour - float(hour)) * 60.0)
	var period: String = "AM" if hour < 12 else "PM"
	var display_hour: int = hour % 12
	if display_hour == 0:
		display_hour = 12
	return "%02d:%02d %s" % [display_hour, minutes, period]

func set_map_size(size: int) -> void:
	map_size  = size
	grid_size = MAP_GRID_SIZES.get(size, MAP_GRID_SIZES[MapSize.MEDIUM])

func get_map_size_name() -> String:
	match map_size:
		MapSize.SMALL:  return "Small (16×16)"
		MapSize.MEDIUM: return "Medium (20×20)"
		MapSize.LARGE:  return "Large (28×28)"
	return "Medium (20×20)"

func get_phase_name() -> String:
	match current_phase:
		Phase.MORNING: return "Morning"
		Phase.DAY:     return "Day"
		Phase.EVENING: return "Evening"
		Phase.NIGHT:   return "Night"
	return "Unknown"

# ── Internal ──────────────────────────────────────────────────────────────────

func _advance_time() -> void:
	current_hour += HOURS_PER_TICK
	if current_hour >= float(HOURS_PER_DAY):
		current_hour -= float(HOURS_PER_DAY)
		current_day += 1
		EventBus.day_started.emit(current_day)
	_update_phase()
	EventBus.time_tick.emit(current_hour)

func _update_phase() -> void:
	var new_phase: Phase
	if current_hour >= 6.0 and current_hour < 9.0:
		new_phase = Phase.MORNING
	elif current_hour >= 9.0 and current_hour < 18.0:
		new_phase = Phase.DAY
	elif current_hour >= 18.0 and current_hour < 21.0:
		new_phase = Phase.EVENING
	else:
		new_phase = Phase.NIGHT

	if new_phase != current_phase:
		current_phase = new_phase
		EventBus.phase_changed.emit(int(current_phase))
