extends GutTest
## Tests for loot generation, the dungeon tax, adventurer inventory and the
## run summary. Issue #45.

var _saved_gold: int
var _saved_rate: float

func before_each() -> void:
	_saved_gold = EconomyState.gold
	_saved_rate = EconomyState.dungeon_tax_rate

func after_each() -> void:
	EconomyState.gold = _saved_gold
	EconomyState.dungeon_tax_rate = _saved_rate

func _rng(s: int = 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func _table(gmin: int, gmax: int, entries: Array, rolls: int = 1) -> LootTableData:
	var t := LootTableData.new()
	t.id = "t"
	t.guaranteed_gold_min = gmin
	t.guaranteed_gold_max = gmax
	t.item_rolls = rolls
	t.item_entries = entries
	return t

func _party() -> Array:
	var out: Array = []
	for c in ["fighter", "rogue", "wizard", "cleric"]:
		out.append(CombatSimulator.make_adventurer("adv_" + c, c, DataRegistry.get_adventurer(c)))
	return out

# ── LootTableData ────────────────────────────────────────────────────────────

func test_roll_returns_gold_and_items() -> void:
	var t := _table(100, 100, [{"item_id": "herbs", "weight": 1, "count_min": 2, "count_max": 2}])
	var r := t.roll(_rng())
	assert_eq(r["gold"], 100)
	assert_eq(r["items"], [{"item_id": "herbs", "count": 2}])

func test_empty_item_id_means_nothing_drops() -> void:
	var t := _table(0, 0, [{"item_id": "", "weight": 1}])
	assert_eq(t.roll(_rng())["items"], [])

func test_roll_is_seed_stable() -> void:
	var t := DataRegistry.get_loot_table("goblin_floor_boss") as LootTableData
	assert_eq(t.roll(_rng(9)), t.roll(_rng(9)))

func test_zone1_loot_tables_loaded_for_every_mob() -> void:
	for m in DataRegistry.get_mobs_for_depth(1):
		assert_not_null(DataRegistry.get_loot_table(m.loot_table_id), m.id)
	assert_not_null(DataRegistry.get_loot_table(DungeonRun.TREASURE_TABLE_ID))

func test_loot_items_catalog_covers_tables() -> void:
	for t in DataRegistry.loot_tables.values():
		for e in (t as LootTableData).item_entries:
			var id: String = str(e["item_id"])
			if not id.is_empty():
				assert_true(LootItems.ITEMS.has(id), id)

func test_describe_items() -> void:
	assert_eq(LootItems.describe({"herbs": 2, "gemstone": 1}), "Gemstone, Herbs ×2")

# ── Run loot ─────────────────────────────────────────────────────────────────

func test_mob_kill_adds_gold_and_items_to_pool() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), _party(), [] as Array[MobData], _rng())
	run.loot_tables = {"t": _table(10, 10, [{"item_id": "herbs", "weight": 1, "count_min": 1, "count_max": 1}])}
	run._on_mob_killed({"name": "Goblin", "rank": "common", "loot_table_id": "t", "gold_min": 5, "gold_max": 5})
	assert_eq(run.party_gold, 15)
	assert_eq(run.get_total_items(), {"herbs": 1})

func test_floor_boss_rolls_twice() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), _party(), [] as Array[MobData], _rng())
	run.loot_tables = {"t": _table(10, 10, [{"item_id": "herbs", "weight": 1, "count_min": 1, "count_max": 1}])}
	run._on_mob_killed({"name": "Boss", "rank": "floor_boss", "loot_table_id": "t", "gold_min": 0, "gold_max": 0})
	assert_eq(run.party_gold, 20)
	assert_eq(run.get_total_items(), {"herbs": 2})

func test_items_spread_round_robin() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), _party(), [] as Array[MobData], _rng())
	run.loot_tables = {"t": _table(0, 0, [{"item_id": "herbs", "weight": 1, "count_min": 1, "count_max": 1}], 4)}
	run._on_mob_killed({"name": "Goblin", "rank": "common", "loot_table_id": "t", "gold_min": 0, "gold_max": 0})
	assert_eq(run.items_by_adventurer.size(), 4, "Each party member carries one")

func test_downed_members_do_not_receive_items() -> void:
	var party := _party()
	party[0]["hp"] = 0
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), party, [] as Array[MobData], _rng())
	run.loot_tables = {"t": _table(0, 0, [{"item_id": "herbs", "weight": 1, "count_min": 1, "count_max": 1}], 3)}
	run._on_mob_killed({"name": "Goblin", "rank": "common", "loot_table_id": "t", "gold_min": 0, "gold_max": 0})
	assert_false(run.items_by_adventurer.has(party[0]["id"]))

func test_treasure_room_rolls_chest() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), _party(), [] as Array[MobData], _rng())
	run.loot_tables = DataRegistry.loot_tables
	run._open_treasure()
	assert_gte(run.party_gold, 5000)

func test_full_run_collects_loot_in_result() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 2), _party(), DataRegistry.get_mobs_for_depth(1), _rng(2))
	run.loot_tables = DataRegistry.loot_tables
	watch_signals(run)
	run.run_to_end()
	var result: Dictionary = get_signal_parameters(run, "finished")[0]
	assert_gt(int(result["gold_total"]), 0)
	assert_true(result.has("items_by_adventurer"))

func test_defeat_loses_half_the_gold() -> void:
	var party := _party()
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), party, [] as Array[MobData], _rng())
	run.party_gold = 1000
	run.outcome = DungeonRun.Outcome.DEFEATED
	run.state = DungeonRun.State.RETURNING
	run.step()
	assert_eq(run.party_gold, 500)
	assert_eq(run.gold_lost, 500)

func test_retreat_keeps_gold() -> void:
	var run := DungeonRun.new(DungeonFloor.generate(1, 1), _party(), [] as Array[MobData], _rng())
	run.party_gold = 1000
	run.outcome = DungeonRun.Outcome.RETREATED
	run.state = DungeonRun.State.RETURNING
	run.step()
	assert_eq(run.party_gold, 1000)

# ── Tax ──────────────────────────────────────────────────────────────────────

func test_tax_rate_clamped_to_gdd_range() -> void:
	EconomyState.set_dungeon_tax_rate(0.9)
	assert_eq(EconomyState.dungeon_tax_rate, EconomyState.DUNGEON_TAX_MAX)
	EconomyState.set_dungeon_tax_rate(0.0)
	assert_eq(EconomyState.dungeon_tax_rate, EconomyState.DUNGEON_TAX_MIN)

func test_tax_amount() -> void:
	EconomyState.set_dungeon_tax_rate(0.10)
	assert_eq(EconomyState.dungeon_tax_on(12345), 1235)
	assert_eq(EconomyState.dungeon_tax_on(0), 0)

func _manager_with_party(n: int) -> Array:
	var spawner := AdventurerSpawner.new()
	add_child_autofree(spawner)
	for i in range(n):
		spawner.spawn_adventurer()
	var m := DungeonRunManager.new()
	add_child_autofree(m)
	m.setup(DungeonFloor.generate(1, 4), spawner)
	m.rng.seed = 11
	return [m, spawner]

func test_return_deposits_tax_and_pays_party() -> void:
	EconomyState.set_dungeon_tax_rate(0.10)
	var p := _manager_with_party(4)
	var m: DungeonRunManager = p[0]
	var spawner: AdventurerSpawner = p[1]
	var gold_before_adv: Dictionary = {}
	for a in spawner.get_all_adventurers():
		gold_before_adv[a.id] = a.gold
	m.send_idle_party()
	watch_signals(EventBus)
	var gold_before: int = EconomyState.gold
	m.run.run_to_end()
	var result: Dictionary = get_signal_parameters(EventBus, "dungeon_party_run_finished")[0]
	var found: int = int(result["gold_total"])
	assert_gt(found, 0)
	assert_eq(int(result["tax"]), EconomyState.dungeon_tax_on(found))
	assert_eq(EconomyState.gold - gold_before, int(result["tax"]), "Only the tax reaches the treasury")
	var share: int = (found - int(result["tax"])) / 4
	var adv := spawner.get_adventurer("adv_0001")
	assert_eq(adv.gold - int(gold_before_adv["adv_0001"]), share)

func test_items_land_in_adventurer_inventory() -> void:
	var p := _manager_with_party(4)
	var m: DungeonRunManager = p[0]
	var spawner: AdventurerSpawner = p[1]
	m.send_idle_party()
	m.run.run_to_end()
	var total: int = 0
	for a in spawner.get_all_adventurers():
		for n in a.inventory.values():
			total += int(n)
	var expected: int = 0
	for n in m.run.get_total_items().values():
		expected += int(n)
	assert_eq(total, expected)

func test_run_writes_chronicle_entries() -> void:
	var p := _manager_with_party(4)
	var m: DungeonRunManager = p[0]
	var spawner: AdventurerSpawner = p[1]
	watch_signals(EventBus)
	m.send_idle_party()
	m.run.run_to_end()
	var wrote: bool = m.run.outcome == DungeonRun.Outcome.CLEARED
	for a in m.run.party:
		if int(a["hp"]) <= 0:
			wrote = true
	if wrote:
		assert_signal_emitted(EventBus, "chronicle_entry_added")
	else:
		pass_test("Retreat with nobody down writes no entry")
	var adv := spawner.get_adventurer("adv_0001")
	assert_gt(adv.chronicle.size(), 0)

# ── Persistence and loading ──────────────────────────────────────────────────

func test_inventory_survives_save_round_trip() -> void:
	var a := Adventurer.new()
	a.id = "adv_0001"
	a.add_loot({"herbs": 2})
	a.add_loot({"herbs": 1, "gemstone": 1})
	var b := Adventurer.from_dict(a.to_dict())
	assert_eq(b.inventory, {"herbs": 3, "gemstone": 1})

func test_game_load_brings_party_home() -> void:
	var p := _manager_with_party(2)
	var m: DungeonRunManager = p[0]
	var spawner: AdventurerSpawner = p[1]
	m.send_idle_party()
	assert_eq(spawner.get_idle_count(), 0)
	EventBus.game_loaded.emit(0)
	assert_false(m.is_running())
	assert_eq(spawner.get_idle_count(), 2)

# ── Summary panel ────────────────────────────────────────────────────────────

func test_summary_panel_shows_on_return() -> void:
	var panel := RunSummaryPanel.new()
	add_child_autofree(panel)
	EventBus.dungeon_party_run_finished.emit({
		"floor": 1, "outcome": DungeonRun.Outcome.CLEARED, "outcome_name": "Floor cleared",
		"rooms_cleared": 8, "rooms_total": 8, "kills": 12, "rounds": 40,
		"gold_total": 30000, "gold_lost": 0, "tax": 3000, "tax_rate": 0.1, "adventurer_share": 6750,
		"party": [{"id": "adv_0001", "name": "Aldus", "class_label": "Fighter", "hp": 50, "max_hp": 120}],
		"items_by_adventurer": {"adv_0001": {"gemstone": 1}},
	})
	assert_true(panel.visible)
	assert_string_contains(panel.get_body_text(), "Gemstone")
	assert_string_contains(panel.get_body_text(), "Dungeon tax")
	assert_string_contains(panel.get_body_text(), "Aldus")
