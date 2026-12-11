extends RefCounted
class_name DungeonRun
## One party's trip through one dungeon floor, played one beat at a time.
##
## Each call to step() is one visible beat: entering the floor, walking into
## the next room, one round of combat, or heading home. The run node calls
## step() on a timer so the player can watch; tests call it directly.
##
## Room handling (GDD §8 room types):
##   Entry    — a lone Goblin Scout
##   Combat   — 2–3 common mobs, weighted by spawn_weight
##   Elite    — one elite + one common
##   Trap     — damage to everyone; a Rogue may disarm it first
##   Treasure — a chest (rolls the floor's chest loot table)
##   Rest     — heal 30%, downed adventurers get back up
##   Boss     — the floor boss
## The party retreats before entering a new room if it is badly hurt.
##
## Loot (issue #45): every slain mob drops its MobData gold range plus a roll
## on its loot table (floor bosses roll twice, GDD §8 "2x standard"). Gold goes
## to the party pool; items are handed out round-robin to standing members.
## A defeated party drops half its gold getting out; a retreat keeps it all.

enum State { ENTERING, MOVING, FIGHTING, RETURNING, DONE }
enum Outcome { NONE, CLEARED, RETREATED, DEFEATED }

const OUTCOME_NAMES: Dictionary = {
	Outcome.NONE: "In progress",
	Outcome.CLEARED: "Floor cleared",
	Outcome.RETREATED: "Retreated",
	Outcome.DEFEATED: "Defeated",
}

const RETREAT_HP_RATIO: float = 0.35   ## Retreat if the party is below 35% total HP…
const RETREAT_MIN_STANDING: int = 2    ## …or fewer than 2 members are standing (party of 2+)
const TRAP_DAMAGE: int = 12
const ROGUE_DISARM_CHANCE: float = 0.6
const REST_HEAL: float = 0.30
const REST_REVIVE: float = 0.20
const TREASURE_TABLE_ID: String = "treasure_chest_f1"
const DEFEAT_GOLD_KEPT: float = 0.5

signal log_line(text: String)
signal updated()                       ## party/mobs/room changed — redraw
signal finished(result: Dictionary)

var floor_data: DungeonFloor
var party: Array = []                  ## Array[Dictionary] from CombatSimulator.make_adventurer
var mob_pool: Array[MobData] = []
var state: int = State.ENTERING
var outcome: int = Outcome.NONE
var room_index: int = -1
var combat: CombatSimulator = null
var current_mobs: Array = []
var rooms_cleared: int = 0
var kills: int = 0
var rounds_fought: int = 0
var log_lines: Array[String] = []
var loot_tables: Dictionary = {}       ## id → LootTableData (DataRegistry.loot_tables in game)
var party_gold: int = 0                ## Gold pool in copper
var gold_lost: int = 0
var items_by_adventurer: Dictionary = {}  ## adventurer id → { item_id: count }
var _loot_cursor: int = 0
var _rng: RandomNumberGenerator
var _next_mob_uid: int = 1

func _init(floor_ref: DungeonFloor, party_members: Array, mobs: Array[MobData],
		rng: RandomNumberGenerator = null) -> void:
	floor_data = floor_ref
	party = party_members
	mob_pool = mobs
	_rng = rng if rng else RandomNumberGenerator.new()

func is_done() -> bool:
	return state == State.DONE

# ── Beat ─────────────────────────────────────────────────────────────────────

func step() -> bool:
	## Advances one beat. Returns false once the run is over.
	match state:
		State.ENTERING:
			_log("[b]The party descends to floor %d.[/b]" % floor_data.depth)
			state = State.MOVING
		State.MOVING:
			_advance_room()
		State.FIGHTING:
			_fight_round()
		State.RETURNING:
			_return_home()
	updated.emit()
	return state != State.DONE

func run_to_end(max_steps: int = 2000) -> void:
	var n: int = 0
	while step() and n < max_steps:
		n += 1

# ── Rooms ────────────────────────────────────────────────────────────────────

func _advance_room() -> void:
	if room_index + 1 >= floor_data.get_room_count():
		outcome = Outcome.CLEARED
		state = State.RETURNING
		_log("[color=lime][b]Floor %d cleared![/b][/color]" % floor_data.depth)
		return
	if room_index >= 0 and _should_retreat():
		_log("[color=orange]Battered, the party turns back for town.[/color]")
		outcome = Outcome.RETREATED
		state = State.RETURNING
		return
	room_index += 1
	floor_data.set_room_state(room_index, DungeonFloor.RoomState.ACTIVE)
	var type: int = floor_data.get_room_type(room_index)
	_log("→ %s" % DungeonFloor.room_type_name(type))
	current_mobs = _populate(type)
	if not current_mobs.is_empty():
		var names: Array[String] = []
		for m in current_mobs:
			names.append(str(m["name"]))
		_log("Enemies: %s" % ", ".join(names))
		combat = CombatSimulator.new(party, current_mobs, _rng)
		state = State.FIGHTING
		return
	match type:
		DungeonFloor.RoomType.TRAP:
			_spring_trap()
		DungeonFloor.RoomType.TREASURE:
			_open_treasure()
		DungeonFloor.RoomType.REST:
			_rest()
	_clear_current_room()
	if CombatSimulator.alive(party).is_empty():
		outcome = Outcome.DEFEATED
		state = State.RETURNING

func _fight_round() -> void:
	var r: Dictionary = combat.resolve_round()
	rounds_fought += 1
	for line in r["lines"]:
		_log("  " + str(line))
	for mob in r["killed"]:
		kills += 1
		_on_mob_killed(mob)
	if not r["finished"]:
		var standing: int = CombatSimulator.alive(party).size()
		if party.size() >= RETREAT_MIN_STANDING and standing < RETREAT_MIN_STANDING:
			_log("[color=orange]The last one standing drags the fallen out of the fight![/color]")
			combat = null
			outcome = Outcome.RETREATED
			state = State.RETURNING
		return
	combat = null
	if r["victory"]:
		_clear_current_room()
		state = State.MOVING
	else:
		outcome = Outcome.DEFEATED if CombatSimulator.alive(party).is_empty() else Outcome.RETREATED
		state = State.RETURNING

func _clear_current_room() -> void:
	floor_data.set_room_state(room_index, DungeonFloor.RoomState.CLEARED)
	rooms_cleared += 1
	current_mobs = []

func _should_retreat() -> bool:
	var total: int = 0
	var max_total: int = 0
	for a in party:
		total += int(a["hp"])
		max_total += int(a["max_hp"])
	var standing: int = CombatSimulator.alive(party).size()
	if standing == 0:
		return true
	if party.size() >= RETREAT_MIN_STANDING and standing < RETREAT_MIN_STANDING:
		return true
	return float(total) / float(max(1, max_total)) < RETREAT_HP_RATIO

func _populate(type: int) -> Array:
	var out: Array = []
	match type:
		DungeonFloor.RoomType.ENTRY:
			_add_mob(out, _find_mob("goblin_scout", "common"))
		DungeonFloor.RoomType.COMBAT:
			for i in range(_rng.randi_range(2, 3)):
				_add_mob(out, _weighted_pick("common"))
		DungeonFloor.RoomType.ELITE:
			_add_mob(out, _weighted_pick("elite"))
			_add_mob(out, _weighted_pick("common"))
		DungeonFloor.RoomType.BOSS:
			_add_mob(out, _weighted_pick("floor_boss"))
	return out

func _add_mob(out: Array, data: MobData) -> void:
	if data == null:
		return
	out.append(CombatSimulator.make_mob(data, _next_mob_uid))
	_next_mob_uid += 1

func _find_mob(id: String, fallback_rank: String) -> MobData:
	for m in mob_pool:
		if m.id == id:
			return m
	return _weighted_pick(fallback_rank)

func _weighted_pick(rank: String) -> MobData:
	var candidates: Array[MobData] = mob_pool.filter(func(m): return m.rank == rank)
	if candidates.is_empty():
		return null
	var total: float = 0.0
	for m in candidates:
		total += max(0.0, m.spawn_weight)
	var roll: float = _rng.randf() * total
	var acc: float = 0.0
	for m in candidates:
		acc += max(0.0, m.spawn_weight)
		if roll <= acc:
			return m
	return candidates[-1]

func _spring_trap() -> void:
	for a in party:
		if CombatSimulator.archetype(str(a["class_id"])) == "rogue" and CombatSimulator.is_alive(a):
			if _rng.randf() < ROGUE_DISARM_CHANCE:
				_log("  %s spots and disarms a pressure plate." % a["name"])
				return
	_log("  [color=orange]Spikes spring from the floor![/color]")
	for a in CombatSimulator.alive(party):
		var dmg: int = max(1, TRAP_DAMAGE - int(a["defense"]) / 2)
		a["hp"] = max(0, int(a["hp"]) - dmg)
		_log("  %s takes %d" % [a["name"], dmg])

func _open_treasure() -> void:
	_log("  The party pries open a chest.")
	_grant_loot(_roll_table(TREASURE_TABLE_ID, 1), "Chest")

func _rest() -> void:
	for a in party:
		if CombatSimulator.is_alive(a):
			a["hp"] = min(int(a["max_hp"]), int(a["hp"]) + roundi(a["max_hp"] * REST_HEAL))
		else:
			a["hp"] = roundi(a["max_hp"] * REST_REVIVE)
			_log("  %s is back on their feet." % a["name"])
	_log("  The party rests by a bonfire.")

# ── Hooks ────────────────────────────────────────────────────────────────────

func _on_mob_killed(mob: Dictionary) -> void:
	var rolls: int = 2 if str(mob.get("rank", "")) == "floor_boss" else 1
	var drop := _roll_table(str(mob.get("loot_table_id", "")), rolls)
	drop["gold"] = int(drop["gold"]) + _rng.randi_range(int(mob.get("gold_min", 0)),
		max(int(mob.get("gold_min", 0)), int(mob.get("gold_max", 0))))
	_grant_loot(drop, str(mob["name"]))

func _roll_table(table_id: String, times: int) -> Dictionary:
	var out: Dictionary = { "gold": 0, "items": [] }
	var table := loot_tables.get(table_id) as LootTableData
	if table == null:
		return out
	for i in range(times):
		var r := table.roll(_rng)
		out["gold"] = int(out["gold"]) + int(r["gold"])
		(out["items"] as Array).append_array(r["items"])
	return out

func _grant_loot(drop: Dictionary, source: String) -> void:
	var gold: int = int(drop.get("gold", 0))
	party_gold += gold
	var got: Dictionary = {}
	var receivers := CombatSimulator.alive(party)
	if receivers.is_empty():
		receivers = party
	for entry in drop.get("items", []):
		var item_id: String = str(entry["item_id"])
		var count: int = int(entry["count"])
		var who: Dictionary = receivers[_loot_cursor % receivers.size()]
		_loot_cursor += 1
		var bag: Dictionary = items_by_adventurer.get(who["id"], {})
		bag[item_id] = int(bag.get(item_id, 0)) + count
		items_by_adventurer[who["id"]] = bag
		got[item_id] = int(got.get(item_id, 0)) + count
	if gold > 0 or not got.is_empty():
		var parts: Array[String] = []
		if gold > 0:
			parts.append(CurrencySystem.format(gold, true))
		if not got.is_empty():
			parts.append(LootItems.describe(got))
		_log("  [color=gold]%s loot: %s[/color]" % [source, ", ".join(parts)])

func get_total_items() -> Dictionary:
	var total: Dictionary = {}
	for bag in items_by_adventurer.values():
		for id in bag.keys():
			total[id] = int(total.get(id, 0)) + int(bag[id])
	return total

# ── Finish ───────────────────────────────────────────────────────────────────

func _return_home() -> void:
	if room_index >= 0 and room_index < floor_data.get_room_count() \
			and floor_data.get_room_state(room_index) == DungeonFloor.RoomState.ACTIVE:
		floor_data.set_room_state(room_index, DungeonFloor.RoomState.UNEXPLORED)
	current_mobs = []
	state = State.DONE
	if outcome == Outcome.DEFEATED and party_gold > 0:
		gold_lost = party_gold - roundi(party_gold * DEFEAT_GOLD_KEPT)
		party_gold -= gold_lost
		_log("[color=red]%s of gold is lost in the scramble out.[/color]" % CurrencySystem.format(gold_lost, true))
	_log("[b]%s.[/b] The party returns to town." % OUTCOME_NAMES[outcome])
	finished.emit(build_result())

func build_result() -> Dictionary:
	var members: Array = []
	for a in party:
		members.append({
			"id": a["id"], "name": a["name"], "class_label": a["class_label"],
			"hp": a["hp"], "max_hp": a["max_hp"],
		})
	return {
		"floor": floor_data.depth,
		"outcome": outcome,
		"outcome_name": OUTCOME_NAMES[outcome],
		"success": outcome == Outcome.CLEARED,
		"rooms_cleared": rooms_cleared,
		"rooms_total": floor_data.get_room_count(),
		"kills": kills,
		"rounds": rounds_fought,
		"party": members,
		"gold_total": party_gold,
		"gold_lost": gold_lost,
		"items_by_adventurer": items_by_adventurer.duplicate(true),
	}

func _log(text: String) -> void:
	log_lines.append(text)
	log_line.emit(text)
