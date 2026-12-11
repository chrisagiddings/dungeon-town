extends Node
class_name DungeonRunManager
## Sends a party into the dungeon and plays the run at a watchable pace (issue #43).
## Replaces DungeonRunStub. One party on floor 1 at a time for the first slice.
##
## Pacing: one DungeonRun beat (room move or combat round) every BEAT_SECONDS of
## real time at 1× speed; scales with sim speed and stops while paused.

const BEAT_SECONDS: float = 0.8
const MAX_PARTY_SIZE: int = 4
const FLOOR_DEPTH: int = 1

var run: DungeonRun = null
var party_ids: Array[String] = []
var _accum: float = 0.0
var _floor_override: DungeonFloor = null
var _spawner_override: AdventurerSpawner = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	EventBus.game_loaded.connect(_on_game_loaded)

# ── Setup (tests can inject the floor/spawner) ───────────────────────────────

func setup(floor_ref: DungeonFloor, spawner: AdventurerSpawner) -> void:
	_floor_override = floor_ref
	_spawner_override = spawner

func _floor() -> DungeonFloor:
	if _floor_override:
		return _floor_override
	var dc := get_tree().get_first_node_in_group("dungeon_controller") as DungeonController
	return dc.get_floor(FLOOR_DEPTH) if dc else null

func _spawner() -> AdventurerSpawner:
	if _spawner_override:
		return _spawner_override
	return get_tree().root.find_child("AdventurerSpawner", true, false) as AdventurerSpawner

# ── Public API ───────────────────────────────────────────────────────────────

func is_running() -> bool:
	return run != null and not run.is_done()

func send_idle_party() -> bool:
	## Gathers up to MAX_PARTY_SIZE idle adventurers (spawning one if none are
	## idle) and sends them in. Returns false if a run is already underway.
	var spawner := _spawner()
	if spawner == null:
		EventBus.dungeon_log.emit("[color=red]No adventurer roster found.[/color]")
		return false
	var ids: Array[String] = spawner.get_idle_adventurers(MAX_PARTY_SIZE)
	if ids.is_empty():
		var new_id := spawner.spawn_adventurer()
		if new_id.is_empty():
			EventBus.dungeon_log.emit("No idle adventurers and the roster is full.")
			return false
		ids.append(new_id)
	return start_party_run(ids)

func start_party_run(ids: Array[String]) -> bool:
	if is_running():
		EventBus.dungeon_log.emit("A party is already on floor %d." % FLOOR_DEPTH)
		return false
	var f := _floor()
	if f == null or ids.is_empty():
		return false
	f.reset_states()

	var spawner := _spawner()
	var party: Array = []
	for id in ids:
		var adv: Adventurer = spawner.get_adventurer(id) if spawner else null
		if adv == null:
			continue
		party.append(CombatSimulator.make_from_adventurer(adv))
	if party.is_empty():
		return false

	var mobs: Array[MobData] = DataRegistry.get_mobs_for_depth(FLOOR_DEPTH)
	run = DungeonRun.new(f, party, mobs, rng)
	run.loot_tables = DataRegistry.loot_tables
	run.log_line.connect(func(t): EventBus.dungeon_log.emit(t))
	run.updated.connect(_emit_update)
	run.finished.connect(_on_run_finished)
	party_ids.clear()
	for a in party:
		party_ids.append(str(a["id"]))
	_accum = 0.0

	for id in party_ids:
		EventBus.adventurer_entered_dungeon.emit(id)
		EventBus.dungeon_run_started.emit(id)
	var names: Array[String] = []
	for a in party:
		names.append("%s (%s)" % [a["name"], a["class_label"]])
	EventBus.dungeon_log.emit("Party formed: %s" % ", ".join(names))
	EventBus.debug_log_message.emit("Dungeon: party of %d sent to floor %d" % [party.size(), FLOOR_DEPTH])
	_emit_update()
	return true

func step() -> void:
	if is_running():
		run.step()

# ── Pacing ───────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	if not is_running() or GameState.is_paused:
		return
	_accum += delta * GameState.sim_speed
	while _accum >= BEAT_SECONDS and is_running():
		_accum -= BEAT_SECONDS
		run.step()

# ── Internal ─────────────────────────────────────────────────────────────────

func _emit_update() -> void:
	if run == null:
		return
	var room: int = -1 if run.is_done() else run.room_index
	EventBus.dungeon_party_updated.emit(run.party, run.current_mobs, room)

func _on_run_finished(result: Dictionary) -> void:
	_settle_loot(result)
	for member in result["party"]:
		var id: String = member["id"]
		EventBus.adventurer_returned.emit(id, result)
		EventBus.dungeon_run_completed.emit(id, result)
	EventBus.dungeon_party_run_finished.emit(result)
	EventBus.debug_log_message.emit("Dungeon: party returned — %s (%d/%d rooms), tax +%s" % [
		result["outcome_name"], result["rooms_cleared"], result["rooms_total"],
		CurrencySystem.format(int(result["tax"]), true)])
	party_ids.clear()

func _settle_loot(result: Dictionary) -> void:
	## Issue #45: the town takes its dungeon tax from the party's gold pool; the
	## rest is split evenly into the adventurers' own gold. Items go to whoever
	## carried them, and each member's Chronicle notes the run.
	var gold: int = int(result.get("gold_total", 0))
	var tax: int = EconomyState.dungeon_tax_on(gold)
	if tax > 0:
		EconomyState.add_gold(tax, "Dungeon tax (floor %d)" % int(result["floor"]))
	var members: Array = result["party"]
	var share: int = (gold - tax) / max(1, members.size())
	var spawner := _spawner()
	var items: Dictionary = result.get("items_by_adventurer", {})
	if spawner:
		for m in members:
			var adv: Adventurer = spawner.get_adventurer(m["id"])
			if adv == null:
				continue
			adv.gold += share
			adv.add_loot(items.get(m["id"], {}))
			_chronicle(adv, m, result)
	result["tax"] = tax
	result["tax_rate"] = EconomyState.dungeon_tax_rate
	result["adventurer_share"] = share

func _chronicle(adv: Adventurer, member: Dictionary, result: Dictionary) -> void:
	var floor_n: int = int(result["floor"])
	var entry: Dictionary = {}
	if int(member["hp"]) <= 0:
		entry = adv.add_chronicle_entry(GameState.current_day, "injury",
			"Fell in battle on floor %d and was carried back to town." % floor_n)
	elif result["outcome"] == DungeonRun.Outcome.CLEARED:
		entry = adv.add_chronicle_entry(GameState.current_day, "combat",
			"Helped clear floor %d and defeat its floor boss." % floor_n)
	if not entry.is_empty():
		EventBus.chronicle_entry_added.emit(adv.id, entry)

func _on_game_loaded(_slot: int) -> void:
	## Runs are not saved. Abandon any run in progress and bring everyone home
	## so nobody is stuck "in the dungeon" after a load.
	if run != null and not run.is_done():
		run.floor_data.reset_states()
	run = null
	party_ids.clear()
	var spawner := _spawner()
	if spawner == null:
		return
	for adv in spawner.get_all_adventurers():
		if adv.in_dungeon:
			EventBus.adventurer_returned.emit(adv.id, {"abandoned": true})
	EventBus.dungeon_party_updated.emit([], [], -1)
