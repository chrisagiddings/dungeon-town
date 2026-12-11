extends GutTest
## Unit tests for AdventurerGenerator and the Adventurer data object (issue #26).

const SAMPLES: int = 200

var _gen: AdventurerGenerator

func before_each() -> void:
	_gen = AdventurerGenerator.new(12345)

func _all_ids(key: String) -> Array:
	var out: Array = []
	for e in AdventurerGenerator.characteristics()[key]:
		out.append(e["id"])
	return out

# ── Basics ────────────────────────────────────────────────────────────────────

func test_generate_returns_adventurer_with_name_and_class() -> void:
	var a := _gen.generate()
	assert_not_null(a)
	assert_ne(a.first_name, "")
	assert_ne(a.last_name, "")
	assert_has(DataRegistry.get_all_adventurer_class_ids(), a.class_id)
	assert_eq(a.level, 1)

func test_forced_class_is_respected() -> void:
	var a := _gen.generate([], 1, "druid")
	assert_eq(a.class_id, "druid")

func test_unknown_class_returns_null() -> void:
	var a := _gen.generate([], 1, "space_marine")
	assert_null(a)
	assert_push_error("unknown class")

func test_same_seed_gives_same_adventurer() -> void:
	var a := AdventurerGenerator.new(99).generate()
	var b := AdventurerGenerator.new(99).generate()
	assert_eq(a.to_dict(), b.to_dict())

func test_calling_belongs_to_class_and_no_subclass_below_b() -> void:
	# #183: arrivals below B rank carry a hidden calling, not a subclass.
	for i in SAMPLES:
		var a := _gen.generate()
		assert_has(a.get_class_data().subclasses, a.calling)
		assert_eq(a.subclass, "")
		assert_eq(a.rank, "F")

func test_high_level_arrival_has_rank_and_subclass() -> void:
	for i in 50:
		var a := _gen.generate([], 25)
		assert_eq(a.rank, "B")
		assert_has(a.get_class_data().subclasses, a.subclass)

func test_name_uses_shared_or_class_pool() -> void:
	var shared_first: Array = AdventurerGenerator.names()["first_names"]
	for i in 50:
		var a := _gen.generate([], 1, "barbarian")
		var cls := a.get_class_data()
		assert_true(shared_first.has(a.first_name) or cls.first_names.has(a.first_name), a.first_name)

func test_class_flavored_names_appear() -> void:
	var cls := DataRegistry.get_adventurer("wizard") as AdventurerData
	var hits: int = 0
	for i in SAMPLES:
		if cls.last_names.has(_gen.generate([], 1, "wizard").last_name):
			hits += 1
	assert_gt(hits, SAMPLES / 4, "class-flavored last names should be common for wizards")

# ── Class weighting ───────────────────────────────────────────────────────────

func test_all_classes_possible_with_empty_town() -> void:
	var weights := _gen.class_weights([])
	assert_eq(weights.size(), 12)
	for cid in weights.keys():
		assert_eq(weights[cid], AdventurerGenerator.BASE_CLASS_WEIGHT, cid)

func test_attraction_buildings_raise_weight() -> void:
	var weights := _gen.class_weights(["temple_t2", "holy_sanctuary_t1"])
	assert_eq(weights["cleric"], 1.0 + 2.0 * 2)
	assert_eq(weights["paladin"], 1.0 + 2.0 * 2)
	assert_eq(weights["rogue"], 1.0)

func test_tier_requirement_applies_to_weighting() -> void:
	var weights := _gen.class_weights(["temple_t1"])
	assert_eq(weights["cleric"], 1.0, "cleric is drawn by Temple T2+, not T1")

func test_weighted_roll_favors_attracted_class() -> void:
	var town := ["thieves_guild_t1", "guild_t1"]  # rogue gets 2 attractions; warlock 1
	var rogues: int = 0
	var fighters: int = 0
	for i in 1000:
		var cid := _gen.pick_class(town)
		if cid == "rogue":
			rogues += 1
		elif cid == "fighter":
			fighters += 1
	assert_gt(rogues, fighters * 2, "rogues %d vs fighters %d" % [rogues, fighters])

# ── Gear & gold ───────────────────────────────────────────────────────────────

func test_level_one_gear_is_common_and_matches_class() -> void:
	var a := _gen.generate([], 1, "fighter")
	assert_eq(a.gear.size(), a.get_class_data().starting_gear.size())
	for g in a.gear:
		assert_eq(g["quality"], "common")
		assert_eq(g["tier"], 1)
		assert_eq(g["base"], a.get_class_data().starting_gear[g["slot"]])

func test_gear_quality_scales_with_level() -> void:
	assert_eq(AdventurerGenerator.gear_quality_for_level(1), "common")
	assert_eq(AdventurerGenerator.gear_quality_for_level(6), "uncommon")
	assert_eq(AdventurerGenerator.gear_quality_for_level(10), "rare")
	assert_eq(AdventurerGenerator.gear_quality_for_level(14), "epic")
	assert_eq(AdventurerGenerator.gear_quality_for_level(20), "legendary")
	assert_eq(AdventurerGenerator.gear_tier_for_level(20), 5)
	var a := _gen.generate([], 12, "ranger")
	assert_eq(a.gear[0]["quality"], "rare")

func test_gold_within_class_range() -> void:
	for cid in DataRegistry.get_all_adventurer_class_ids():
		var cls := DataRegistry.get_adventurer(cid) as AdventurerData
		for i in 20:
			var a := _gen.generate([], 1, cid)
			assert_between(a.gold, cls.starting_gold_min, cls.starting_gold_max, cid)

func test_gold_scales_with_level() -> void:
	var cls := DataRegistry.get_adventurer("monk") as AdventurerData
	var a := _gen.generate([], 5, "monk")
	assert_between(a.gold, cls.starting_gold_min * 5, cls.starting_gold_max * 5)

# ── Spells & weapons ──────────────────────────────────────────────────────────

func test_casters_get_two_or_three_spells_including_signature() -> void:
	for cid in ["wizard", "warlock", "cleric", "bard", "paladin", "ranger", "druid", "sorcerer"]:
		var cls := DataRegistry.get_adventurer(cid) as AdventurerData
		for i in 20:
			var a := _gen.generate([], 1, cid)
			assert_between(a.spells.size(), 2, 3, cid)
			assert_eq(a.spells[0], cls.starting_spells[0], "%s signature spell" % cid)
			for s in a.spells:
				assert_has(cls.starting_spells, s)

func test_non_casters_get_no_spells() -> void:
	for cid in ["fighter", "barbarian", "rogue", "monk"]:
		assert_eq(_gen.generate([], 1, cid).spells.size(), 0, cid)

func test_weapon_proficiencies_start_at_initiate() -> void:
	var a := _gen.generate([], 1, "rogue")
	var cls := a.get_class_data()
	assert_eq(a.weapon_proficiencies.size(), cls.starting_weapon_proficiencies.size())
	for w in cls.starting_weapon_proficiencies:
		assert_eq(a.weapon_proficiencies[w], 1)

# ── Characteristics ───────────────────────────────────────────────────────────

func test_trait_counts_and_mix() -> void:
	var pos := _all_ids("traits_positive")
	var neg := _all_ids("traits_negative")
	for i in SAMPLES:
		var a := _gen.generate()
		assert_between(a.traits.size(), 2, 3)
		var has_pos := a.traits.any(func(t): return pos.has(t))
		var has_neg := a.traits.any(func(t): return neg.has(t))
		assert_true(has_pos and has_neg, "traits should mix positive and negative: %s" % [a.traits])

func test_habit_counts() -> void:
	var valid := _all_ids("habits")
	for i in SAMPLES:
		var a := _gen.generate()
		assert_between(a.habits.size(), 1, 2)
		for h in a.habits:
			assert_has(valid, h)

func test_no_conflicting_characteristics() -> void:
	var conflicts: Dictionary = {}
	var data := AdventurerGenerator.characteristics()
	for key in ["traits_positive", "traits_negative", "habits"]:
		for e in data[key]:
			conflicts[e["id"]] = e.get("conflicts", [])
	for i in SAMPLES:
		var a := _gen.generate()
		for list in [a.traits, a.habits]:
			for x in list:
				for y in list:
					assert_false(conflicts[x].has(y), "%s conflicts with %s" % [x, y])
			assert_eq(list.size(), _unique(list).size(), "no duplicates")

func test_traumas_zero_to_two_hidden_backstory_only() -> void:
	var counts := [0, 0, 0]
	var backstory: Array = []
	for t in AdventurerGenerator.characteristics()["traumas"]:
		if t["backstory"]:
			backstory.append(t["id"])
	for i in 500:
		var a := _gen.generate()
		assert_between(a.traumas.size(), 0, 2)
		counts[a.traumas.size()] += 1
		for t in a.traumas:
			assert_false(t["revealed"], "traumas start hidden")
			assert_has(backstory, t["id"])
		assert_eq(a.get_visible_traumas().size(), 0)
	assert_gt(counts[0], counts[1], "no trauma should be most common")
	assert_gt(counts[1], counts[2], "two traumas should be rarest")
	assert_gt(counts[2], 0, "two traumas should still happen")

func test_reveal_trauma() -> void:
	var a := Adventurer.new()
	a.traumas = [{"id": "arachnophobia", "revealed": false}] as Array[Dictionary]
	assert_true(a.reveal_trauma("arachnophobia"))
	assert_false(a.reveal_trauma("arachnophobia"), "second reveal is a no-op")
	assert_eq(a.get_visible_traumas(), ["arachnophobia"] as Array[String])

# ── Portrait & serialization ──────────────────────────────────────────────────

func test_portrait_is_class_colored_cylinder_with_label() -> void:
	var a := _gen.generate([], 1, "paladin")
	var cls := a.get_class_data()
	assert_eq(a.portrait["shape"], "cylinder")
	assert_eq(a.portrait["color"], cls.placeholder_color.to_html(false))
	assert_string_contains(a.portrait["label"], "Paladin")
	assert_string_contains(a.portrait["label"], a.first_name)

func test_to_dict_from_dict_round_trip() -> void:
	var a := _gen.generate([], 3)
	a.id = "adv_0042"
	a.add_chronicle_entry(4, "arrival", "Arrived in town.")
	var b := Adventurer.from_dict(a.to_dict())
	assert_eq(b.to_dict(), a.to_dict())
	assert_eq(b.get_full_name(), a.get_full_name())

func test_round_trip_survives_json() -> void:
	var a := _gen.generate([], 1, "cleric")
	var parsed = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := Adventurer.from_dict(parsed)
	assert_eq(b.class_id, "cleric")
	assert_eq(b.level, 1)
	assert_eq(b.traits, a.traits)
	assert_eq(b.weapon_proficiencies, a.weapon_proficiencies)

func _unique(arr: Array) -> Array:
	var out: Array = []
	for x in arr:
		if not out.has(x):
			out.append(x)
	return out
