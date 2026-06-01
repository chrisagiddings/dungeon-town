extends Node
class_name MoraleManager
## Calculates town morale (0–100) each day based on building presence,
## resource availability, shortage state, and housing.
##
## Morale affects (M3+): adventurer attraction rate, adventurer spending,
## worker productivity, and event probability.
##
## Morale drifts toward the calculated target gradually (±5/day) rather
## than snapping instantly — prevents jarring one-day swings.

const MORALE_MIN: int = 0
const MORALE_MAX: int = 100
const DRIFT_RATE: int = 5   ## Max points morale moves per day toward target

## Threshold events
const THRESHOLD_UNREST:   int = 20   ## Below this → Unrest alert
const THRESHOLD_THRIVING: int = 80   ## Above this → Thriving bonus

## Contributor weights
const CONTRIB: Dictionary = {
	"tavern_t1":     10,   "tavern_t2":     12,   "tavern_t3":     15,
	"farm_t1":        5,   "farm_t2":        6,   "farm_t3":        8,
	"bakery_t1":      8,
	"guard_t1":       5,   "guard_t2":       7,   "guard_t3":      10,
	"temple_t1":      5,   "temple_t2":      8,   "temple_t3":     12,
	"house_t1":       3,   "bunkhouse_t1":   2,
	"bardic_college_t1": 6, "bardic_college_t2": 10,
}

var _grid:    BuildingGrid   = null
var _manager: UpgradeManager = null

func _ready() -> void:
	await get_tree().process_frame
	_grid    = get_tree().root.find_child("BuildingGrid",   true, false) as BuildingGrid
	_manager = get_tree().root.find_child("UpgradeManager", true, false) as UpgradeManager
	EventBus.day_started.connect(_on_day_started)
	EventBus.game_loaded.connect(func(_s): _recalculate())
	EventBus.debug_log_message.emit("MoraleManager: ready")

# ── Day tick ──────────────────────────────────────────────────────────────────

func _on_day_started(_day: int) -> void:
	_recalculate()

func _recalculate() -> void:
	var target: int = _calculate_target()
	var old:    int = GameState.town_morale

	# Drift toward target at DRIFT_RATE per day
	var diff:  int = target - old
	var delta: int = clampi(diff, -DRIFT_RATE, DRIFT_RATE)
	var new_val: int = clampi(old + delta, MORALE_MIN, MORALE_MAX)

	if new_val != old:
		GameState.town_morale = new_val
		EventBus.morale_changed.emit(new_val, delta)
		_check_thresholds(old, new_val)

# ── Target calculation ────────────────────────────────────────────────────────

func _calculate_target() -> int:
	var score: int = 50  # neutral baseline

	if _grid == null:
		return score

	var building_counts: Dictionary = {}  # data_id → count of active (non-construction) instances

	for placement in _grid.get_placements():
		var instance_id: String = placement.get("instance_id", "")
		var data_id:     String = placement.get("data_id", "")
		if _manager != null and _manager.is_under_construction(instance_id):
			score -= 2  # each building under construction is a nuisance
			continue
		building_counts[data_id] = building_counts.get(data_id, 0) + 1

	# ── Positive contributors (buildings) ─────────────────────────────────────
	for data_id in CONTRIB.keys():
		if building_counts.get(data_id, 0) > 0:
			score += CONTRIB[data_id]

	# ── Food supply ───────────────────────────────────────────────────────────
	if ResourceInventory.get_amount("grain") > 20 or ResourceInventory.get_amount("bread") > 10:
		score += 8

	# ── Resource shortages ────────────────────────────────────────────────────
	score -= ShortageTracker.shortage_count() * 15

	# ── Housing capacity check ────────────────────────────────────────────────
	# Simple proxy: if residential buildings exist, baseline satisfied
	var has_housing: bool = building_counts.get("house_t1", 0) > 0 \
		or building_counts.get("bunkhouse_t1", 0) > 0 \
		or building_counts.get("row_houses_t2", 0) > 0
	if has_housing:
		score += 5

	# ── Economic health ───────────────────────────────────────────────────────
	if EconomyState.get_today_net() > 0:
		score += 3   # profitable town feels more stable
	elif EconomyState.gold < 500:  # 5gp — feeling broke
		score -= 5

	return clampi(score, MORALE_MIN, MORALE_MAX)

# ── Threshold events ──────────────────────────────────────────────────────────

func _check_thresholds(old: int, new_val: int) -> void:
	# Crossed into Unrest
	if old >= THRESHOLD_UNREST and new_val < THRESHOLD_UNREST:
		EventBus.debug_log_message.emit(
			"⚠ Morale: Unrest — workers are unhappy (%d/100). Build a tavern or fix shortages." % new_val
		)
	# Recovered from Unrest
	elif old < THRESHOLD_UNREST and new_val >= THRESHOLD_UNREST:
		EventBus.debug_log_message.emit("Morale recovering — out of Unrest (%d/100)" % new_val)

	# Crossed into Thriving
	if old <= THRESHOLD_THRIVING and new_val > THRESHOLD_THRIVING:
		EventBus.debug_log_message.emit(
			"✨ Morale: Thriving! Town is flourishing (%d/100). Adventurers will take notice." % new_val
		)
	elif old > THRESHOLD_THRIVING and new_val <= THRESHOLD_THRIVING:
		EventBus.debug_log_message.emit("Morale: no longer Thriving (%d/100)" % new_val)
