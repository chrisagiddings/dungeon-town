extends GutTest
## Tests for CombatSimulator, DungeonRun and DungeonRunManager. Issue #43.

const BALANCED_PARTY: Array[String] = ["fighter", "rogue", "wizard", "cleric"]

func _rng(s: int = 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func _adv(class_id: String, hp: int = 100, atk: int = 10, def: int = 3) -> Dictionary:
	return {
		"id": "adv_" + class_id, "name": class_id.capitalize(), "class_id": class_id,
		"class_label": class_id.capitalize(), "hp": hp, "max_hp": hp, "attack": atk,
		"defense": def, "used_second_wind": false,
	}

func _mob(hp: int = 30, atk: int = 5, def: int = 1, abilities: Array = [], rank: String = "common") -> Dictionary:
	return {
		"uid": 1, "mob_id": "test", "name": "Mob", "rank": rank, "hp": hp, "max_hp": hp,
		"attack": atk, "defense": def, "abilities": abilities, "enraged": false,
		"loot_table_id": "", "gold_min": 0, "gold_max": 0,
	}

func _mob_data(id: String, rank: String, hp: int, atk: int, def: int = 1) -> MobData:
	var m := MobData.new()
	m.id = id
	m.display_name = id
	m.rank = rank
	m.hp = hp
	m.attack = atk
	m.defense = def
	return m

func _pool(boss_hp: int = 100, boss_atk: int = 5) -> Array[MobData]:
	var pool: Array[MobData] = [
		_mob_data("goblin_scout", "common", 10, 2),
		_mob_data("goblin_warrior", "common", 15, 3),
		_mob_data("goblin_elite", "elite", 30, 4),
		_mob_data("goblin_floor_boss", "floor_boss", boss_hp, boss_atk),
	]
	return pool

func _party() -> Array:
	return [_adv("fighter", 120, 12, 6), _adv("rogue", 90, 11, 3), _adv("wizard", 70, 13, 2), _adv("cleric", 100, 8, 5)]

# ── Damage formula ───────────────────────────────────────────────────────────

func test_damage_formula() -> void:
	# 10 attack × 1.2 bonus × 1.0 variance − 2 defense = 10
	assert_eq(CombatSimulator.compute_damage(10, 1.2, 1.0, 2), 10)

func test_damage_minimum_is_one() -> void:
	assert_eq(CombatSimulator.compute_damage(1, 1.0, 1.0, 50), 1)

func test_class_bonus_lookup() -> void:
	assert_eq(CombatSimulator.class_bonus("wizard"), 1.3)
	assert_eq(CombatSimulator.class_bonus("unknown"), 1.0)

# ── Rounds ───────────────────────────────────────────────────────────────────

func test_round_damages_mob_and_party() -> void:
	var party := [_adv("fighter")]
	var mobs := [_mob(500, 10, 0)]
	var sim := CombatSimulator.new(party, mobs, _rng())
	var r := sim.resolve_round()
	assert_eq(r["round"], 1)
	assert_lt(int(mobs[0]["hp"]), 500)
	assert_lt(int(party[0]["hp"]), 100)
	assert_false(r["finished"])
	assert_gt((r["lines"] as Array).size(), 0, "Round produces log lines")

func test_mob_killed_and_reported() -> void:
	var sim := CombatSimulator.new([_adv("fighter", 100, 50)], [_mob(5)], _rng())
	var r := sim.resolve_round()
	assert_eq((r["killed"] as Array).size(), 1)
	assert_true(r["finished"])
	assert_true(r["victory"])

func test_dead_mobs_do_not_attack() -> void:
	var party := [_adv("fighter", 100, 50)]
	var sim := CombatSimulator.new(party, [_mob(5, 100)], _rng())
	sim.resolve_round()
	assert_eq(int(party[0]["hp"]), 100, "Mob died before acting")

func test_party_wipe_is_defeat() -> void:
	var party := [_adv("fighter", 5, 1, 0)]
	var sim := CombatSimulator.new(party, [_mob(1000, 50)], _rng())
	var r := sim.resolve_round()
	assert_true(r["finished"])
	assert_false(r["victory"])
	assert_eq((r["downed"] as Array).size(), 1)

func test_round_cap_ends_fight() -> void:
	var sim := CombatSimulator.new([_adv("fighter", 10000, 1, 1000)], [_mob(100000, 1, 1000)], _rng())
	var r: Dictionary
	for i in range(CombatSimulator.MAX_ROUNDS):
		r = sim.resolve_round()
	assert_true(r["finished"])
	assert_false(r["victory"])

func test_resolve_after_finish_is_noop() -> void:
	var sim := CombatSimulator.new([_adv("fighter", 100, 50)], [_mob(5)], _rng())
	sim.resolve_round()
	var r := sim.resolve_round()
	assert_eq(r["round"], 0)

# ── Class abilities ──────────────────────────────────────────────────────────

func test_rogue_sneak_attack_round_one() -> void:
	var mobs := [_mob(1000, 0, 0)]
	var sim := CombatSimulator.new([_adv("rogue", 100, 10)], mobs, _rng())
	var r := sim.resolve_round()
	# 10 × 1.1 × 2.0 × [0.85..1.15] ≈ 18.7–25.3
	assert_gt(1000 - int(mobs[0]["hp"]), 17)
	assert_string_contains(str(r["lines"]), "sneak-attacks")

func test_fighter_second_wind_once() -> void:
	var f := _adv("fighter", 100)
	f["hp"] = 30
	var sim := CombatSimulator.new([f], [_mob(1000, 0, 0)], _rng())
	sim.resolve_round()
	assert_true(f["used_second_wind"])
	assert_gt(int(f["hp"]), 30)
	f["hp"] = 30
	var r := sim.resolve_round()
	assert_false(str(r["lines"]).contains("Second Wind"), "Only once per fight")

func test_cleric_heals_hurt_ally() -> void:
	var fighter := _adv("fighter", 100)
	fighter["hp"] = 20
	fighter["used_second_wind"] = true
	var cleric := _adv("cleric", 100, 8)
	var sim := CombatSimulator.new([fighter, cleric], [_mob(1000, 0, 100)], _rng())
	var r := sim.resolve_round()
	assert_string_contains(str(r["lines"]), "heals")
	assert_gt(int(fighter["hp"]), 20)

func test_wizard_fireball_every_third_round_hits_all() -> void:
	var mobs := [_mob(1000, 0, 0), _mob(1000, 0, 0)]
	mobs[1]["uid"] = 2
	var sim := CombatSimulator.new([_adv("wizard", 100, 13)], mobs, _rng())
	sim.resolve_round()
	sim.resolve_round()
	var hp2_before: int = mobs[1]["hp"]
	var r := sim.resolve_round()
	assert_string_contains(str(r["lines"]), "Fireball")
	assert_lt(int(mobs[1]["hp"]), hp2_before, "Fireball reaches the back mob")

# ── Mob abilities ────────────────────────────────────────────────────────────

func test_block_reduces_damage() -> void:
	var plain := [_mob(1000, 0, 0)]
	var blocker := [_mob(1000, 0, 0, ["block"])]
	CombatSimulator.new([_adv("fighter", 100, 50)], plain, _rng(5)).resolve_round()
	CombatSimulator.new([_adv("fighter", 100, 50)], blocker, _rng(5)).resolve_round()
	assert_gt(int(blocker[0]["hp"]), int(plain[0]["hp"]))

func test_enrage_below_half() -> void:
	var m := _mob(100, 5, 0, ["enrage"])
	m["hp"] = 40
	var sim := CombatSimulator.new([_adv("cleric", 1000, 0, 0)], [m], _rng())
	var r := sim.resolve_round()
	assert_true(m["enraged"])
	assert_string_contains(str(r["lines"]), "enraged")

func test_poison_ignores_armor() -> void:
	var tank := _adv("fighter", 1000, 0, 100)
	CombatSimulator.new([tank], [_mob(1000, 20, 1000, ["poison"])], _rng()).resolve_round()
	assert_lt(int(tank["hp"]), 1000 - 10)

# ── DungeonRun ───────────────────────────────────────────────────────────────

func test_strong_party_clears_floor() -> void:
	var f := DungeonFloor.generate(1, 3)
	var run := DungeonRun.new(f, _party(), _pool(), _rng())
	run.run_to_end()
	assert_true(run.is_done())
	assert_eq(run.outcome, DungeonRun.Outcome.CLEARED)
	assert_true(f.is_cleared())
	assert_eq(run.rooms_cleared, f.get_room_count())
	assert_gt(run.kills, 0)

func test_run_starts_entering_and_marks_rooms_active() -> void:
	var f := DungeonFloor.generate(1, 3)
	var run := DungeonRun.new(f, _party(), _pool(), _rng())
	run.step()  # enter
	run.step()  # walk into entry chamber
	assert_eq(run.room_index, 0)
	assert_eq(f.get_room_state(0), DungeonFloor.RoomState.ACTIVE)
	assert_eq(run.state, DungeonRun.State.FIGHTING)
	assert_eq(str(run.current_mobs[0]["mob_id"]), "goblin_scout")

func test_boss_room_has_floor_boss() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 3), _party(), _pool(), _rng())
	var mobs: Array = run._populate(DungeonFloor.RoomType.BOSS)
	assert_eq(str(mobs[0]["rank"]), "floor_boss")

func test_overwhelming_boss_ends_run_early() -> void:
	var f := DungeonFloor.generate(1, 3)
	var run := DungeonRun.new(f, _party(), _pool(100000, 500), _rng())
	run.run_to_end()
	assert_ne(run.outcome, DungeonRun.Outcome.CLEARED)
	assert_lt(run.rooms_cleared, f.get_room_count())
	assert_ne(f.get_room_state(f.get_room_count() - 1), DungeonFloor.RoomState.CLEARED)

func test_retreats_when_badly_hurt() -> void:
	var party := _party()
	var f := DungeonFloor.generate(1, 3)
	var run := DungeonRun.new(f, party, _pool(), _rng())
	run.step()
	run.step()
	while run.state == DungeonRun.State.FIGHTING:
		run.step()
	for a in party:
		a["hp"] = 1
	run.step()
	assert_eq(run.outcome, DungeonRun.Outcome.RETREATED)

func test_rest_alcove_heals_and_revives() -> void:
	var party := _party()
	party[0]["hp"] = 0
	party[1]["hp"] = 10
	var run := DungeonRun.new(DungeonFloor.generate(1, 3), party, _pool(), _rng())
	run._rest()
	assert_gt(int(party[0]["hp"]), 0)
	assert_gt(int(party[1]["hp"]), 10)

func test_trap_damages_party_without_rogue() -> void:
	var party := [_adv("fighter", 100, 10, 0), _adv("cleric", 100, 8, 0)]
	var run := DungeonRun.new(DungeonFloor.generate(1, 3), party, _pool(), _rng())
	run._spring_trap()
	assert_eq(int(party[0]["hp"]), 100 - DungeonRun.TRAP_DAMAGE)

func test_finished_signal_carries_result() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 3), _party(), _pool(), _rng())
	watch_signals(run)
	run.run_to_end()
	assert_signal_emitted(run, "finished")
	var result: Dictionary = get_signal_parameters(run, "finished")[0]
	assert_eq(result["floor"], 1)
	assert_true(result["success"])
	assert_eq((result["party"] as Array).size(), 4)

func test_same_seed_same_run() -> void:
	var a := DungeonRun.new(DungeonFloor.generate(1, 9), _party(), _pool(300, 20), _rng(42))
	var b := DungeonRun.new(DungeonFloor.generate(1, 9), _party(), _pool(300, 20), _rng(42))
	a.run_to_end()
	b.run_to_end()
	assert_eq(a.log_lines, b.log_lines)

# ── Real zone 1 data ─────────────────────────────────────────────────────────

func test_zone1_mobs_and_classes_loaded() -> void:
	assert_eq(DataRegistry.get_mobs_for_depth(1).size(), 6)
	for c in BALANCED_PARTY:
		assert_not_null(DataRegistry.get_adventurer(c), c)
	var boss := DataRegistry.get_mob("goblin_floor_boss") as MobData
	assert_eq(boss.hp, 800, "GDD §9 floor boss HP")
	assert_eq(boss.rank, "floor_boss")

func test_zone1_balance_mostly_clears() -> void:
	## A party of four freshly generated level-1 adventurers (what the town
	## actually sends) should usually, but not always, clear floor 1.
	var cleared: int = 0
	var n: int = 60
	for s in range(n):
		var gen := AdventurerGenerator.new(s)
		var party: Array = []
		for i in range(4):
			party.append(CombatSimulator.make_from_adventurer(gen.generate()))
		var run := DungeonRun.new(DungeonFloor.generate(1, s), party, DataRegistry.get_mobs_for_depth(1), _rng(s))
		run.run_to_end()
		if run.outcome == DungeonRun.Outcome.CLEARED:
			cleared += 1
	assert_between(cleared, int(n * 0.4), int(n * 0.9))

# ── Class archetypes ─────────────────────────────────────────────────────────

func test_every_class_profile_has_an_ability_archetype() -> void:
	for id in DataRegistry.get_all_adventurer_class_ids():
		assert_ne(CombatSimulator.archetype(id), "", id)
		assert_true(CombatSimulator.CLASS_BONUS.has(id), id)

func test_ranger_uses_rogue_sneak_attack() -> void:
	var sim := CombatSimulator.new([_adv("ranger", 100, 10)], [_mob(1000, 0, 0)], _rng())
	assert_string_contains(str(sim.resolve_round()["lines"]), "sneak-attacks")

func test_make_from_adventurer_uses_rolled_stats() -> void:
	var a := Adventurer.new()
	a.id = "adv_0009"
	a.first_name = "Tessa"
	a.class_id = "fighter"
	a.max_hp = 133
	a.attack = 14
	a.defense = 8
	var c := CombatSimulator.make_from_adventurer(a)
	assert_eq(c["name"], "Tessa")
	assert_eq(c["max_hp"], 133)
	assert_eq(c["attack"], 14)
	assert_eq(c["class_label"], "Fighter")

# ── DungeonRunManager ────────────────────────────────────────────────────────

func _manager() -> Array:
	var spawner := AdventurerSpawner.new()
	add_child_autofree(spawner)
	var f := DungeonFloor.generate(1, 3)
	var m := DungeonRunManager.new()
	add_child_autofree(m)
	m.setup(f, spawner)
	m.rng.seed = 7
	return [m, spawner, f]

func test_send_idle_party_takes_up_to_four() -> void:
	var p := _manager()
	var m: DungeonRunManager = p[0]
	var spawner: AdventurerSpawner = p[1]
	for i in range(6):
		spawner.spawn_adventurer()
	assert_true(m.send_idle_party())
	assert_eq(m.run.party.size(), DungeonRunManager.MAX_PARTY_SIZE)
	assert_eq(spawner.get_idle_count(), 2, "Party members marked as in the dungeon")

func test_send_spawns_when_nobody_idle() -> void:
	var p := _manager()
	var m: DungeonRunManager = p[0]
	assert_true(m.send_idle_party())
	assert_eq(m.run.party.size(), 1)

func test_only_one_party_at_a_time() -> void:
	var p := _manager()
	var m: DungeonRunManager = p[0]
	(p[1] as AdventurerSpawner).spawn_adventurer()
	m.send_idle_party()
	assert_false(m.send_idle_party())

func test_run_completion_returns_adventurers() -> void:
	var p := _manager()
	var m: DungeonRunManager = p[0]
	var spawner: AdventurerSpawner = p[1]
	for i in range(4):
		spawner.spawn_adventurer()
	watch_signals(EventBus)
	m.send_idle_party()
	m.run.run_to_end()
	assert_false(m.is_running())
	assert_eq(spawner.get_idle_count(), 4)
	assert_signal_emitted(EventBus, "dungeon_party_run_finished")
	assert_signal_emit_count(EventBus, "adventurer_returned", 4)

func test_manager_paces_by_beats() -> void:
	var p := _manager()
	var m: DungeonRunManager = p[0]
	(p[1] as AdventurerSpawner).spawn_adventurer()
	m.send_idle_party()
	m._process(DungeonRunManager.BEAT_SECONDS * 0.5 / max(GameState.sim_speed, 0.01))
	assert_eq(m.run.state, DungeonRun.State.ENTERING, "No beat before BEAT_SECONDS")

func test_manager_emits_log_and_updates() -> void:
	var p := _manager()
	var m: DungeonRunManager = p[0]
	(p[1] as AdventurerSpawner).spawn_adventurer()
	watch_signals(EventBus)
	m.send_idle_party()
	m.step()
	assert_signal_emitted(EventBus, "dungeon_log")
	assert_signal_emitted(EventBus, "dungeon_party_updated")

# ── UI smoke ─────────────────────────────────────────────────────────────────

func test_sidebar_shows_log_and_party() -> void:
	var sb := DungeonSidebar.new()
	add_child_autofree(sb)
	EventBus.dungeon_log.emit("hello")
	EventBus.dungeon_party_updated.emit(_party(), [_mob()], 0)
	assert_eq(sb.get_log_lines()[-1], "hello")
	assert_eq(sb.get_party_row_count(), 4)

func test_actors_view_tracks_room() -> void:
	var v := DungeonActorsView.new()
	add_child_autofree(v)
	EventBus.dungeon_party_updated.emit(_party(), [], 3)
	assert_eq(v.get_room_index(), 3)
