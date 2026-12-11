extends GutTest
## Unit tests for the 12 adventurer class profiles (issue #27).
## Profiles live in resources/adventurers/*.tres and load through DataRegistry.

const EXPECTED_CLASSES: Array[String] = [
	"barbarian", "bard", "cleric", "druid", "fighter", "monk",
	"paladin", "ranger", "rogue", "sorcerer", "warlock", "wizard",
]
const FULL_CASTERS: Array[String] = ["wizard", "sorcerer", "warlock", "cleric", "druid"]
const HALF_CASTERS: Array[String] = ["paladin", "ranger", "bard"]
const NON_CASTERS:  Array[String] = ["fighter", "barbarian", "rogue", "monk"]
const VALID_ROLES:  Array[String] = ["tank", "dps", "healer", "support", "scout", "control", "utility"]

func _cls(id: String) -> AdventurerData:
	return DataRegistry.get_adventurer(id) as AdventurerData

# ── Registry ──────────────────────────────────────────────────────────────────

func test_registry_loads_all_twelve_classes() -> void:
	assert_eq(DataRegistry.get_all_adventurer_class_ids(), EXPECTED_CLASSES)

func test_every_class_is_adventurer_data() -> void:
	for id in EXPECTED_CLASSES:
		assert_true(_cls(id) is AdventurerData, "%s should be AdventurerData" % id)

func test_class_label_matches_display_name() -> void:
	for id in EXPECTED_CLASSES:
		assert_eq(_cls(id).class_label, _cls(id).display_name, id)

# ── Profile completeness ──────────────────────────────────────────────────────

func test_every_class_has_needs_and_attractions() -> void:
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		assert_gt(c.key_needs.size(), 0, "%s needs list" % id)
		assert_gt(c.attraction_buildings.size(), 0, "%s attraction buildings" % id)

func test_every_class_has_valid_dungeon_roles() -> void:
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		assert_gt(c.dungeon_roles.size(), 0, "%s roles" % id)
		for role in c.dungeon_roles:
			assert_has(VALID_ROLES, role, "%s role %s" % [id, role])

func test_every_class_has_four_subclasses() -> void:
	for id in EXPECTED_CLASSES:
		assert_eq(_cls(id).subclasses.size(), 4, "%s subclasses" % id)

func test_every_subclass_has_two_distinct_evolutions() -> void:
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		for sub in c.subclasses:
			var evos: Array = c.subclass_evolutions.get(sub, [])
			assert_eq(evos.size(), 2, "%s / %s evolutions" % [id, sub])
			if evos.size() == 2:
				assert_ne(evos[0], evos[1], "%s / %s evolutions differ" % [id, sub])
				assert_ne(str(evos[0]), "", "%s / %s evolution A" % [id, sub])
				assert_ne(str(evos[1]), "", "%s / %s evolution B" % [id, sub])

func test_shared_evolutions_cross_subclasses() -> void:
	# Design: a few evolutions are shared by two subclasses (e.g. Demon Tamer).
	var owners: Dictionary = {}
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		for sub in c.subclasses:
			for evo in c.subclass_evolutions.get(sub, []):
				owners[evo] = int(owners.get(evo, 0)) + 1
	assert_eq(owners.get("Demon Tamer", 0), 2)
	assert_eq(owners.get("Storm Titan", 0), 2)

func test_subclass_names_unique_within_class() -> void:
	for id in EXPECTED_CLASSES:
		var seen: Dictionary = {}
		for sub in _cls(id).subclasses:
			assert_false(seen.has(sub), "%s duplicate subclass %s" % [id, sub])
			seen[sub] = true

func test_starting_proficiencies_are_within_weapon_access() -> void:
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		assert_gt(c.starting_weapon_proficiencies.size(), 0, "%s proficiencies" % id)
		for w in c.starting_weapon_proficiencies:
			assert_true(c.can_use_weapon(w), "%s should be able to use starting weapon %s" % [id, w])

func test_gold_range_is_valid() -> void:
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		assert_gt(c.starting_gold_min, 0, id)
		assert_true(c.starting_gold_max >= c.starting_gold_min, "%s gold max >= min" % id)

func test_gold_heavy_classes_start_richer_than_scrappy_ones() -> void:
	# GDD §7: Wizard and Paladin sit at the top of the gold range; Barbarian and Rogue at the bottom.
	for rich in ["wizard", "paladin"]:
		for scrappy in ["barbarian", "rogue"]:
			assert_gt(_cls(rich).starting_gold_max, _cls(scrappy).starting_gold_max, "%s > %s" % [rich, scrappy])

func test_every_class_has_gear_names_and_color() -> void:
	for id in EXPECTED_CLASSES:
		var c := _cls(id)
		assert_true(c.starting_gear.has("weapon"), "%s weapon slot" % id)
		assert_true(c.starting_gear.has("armor"), "%s armor slot" % id)
		assert_gt(c.first_names.size(), 0, "%s first names" % id)
		assert_gt(c.last_names.size(), 0, "%s last names" % id)
		assert_ne(c.placeholder_color, Color.WHITE, "%s color" % id)

func test_class_colors_are_unique() -> void:
	var seen: Dictionary = {}
	for id in EXPECTED_CLASSES:
		var key := _cls(id).placeholder_color.to_html()
		assert_false(seen.has(key), "%s shares a color with %s" % [id, seen.get(key, "")])
		seen[key] = id

# ── Magic tiers (GDD §7 Magic Tier Classification) ────────────────────────────

func test_magic_tiers_match_gdd() -> void:
	for id in FULL_CASTERS:
		assert_eq(_cls(id).magic_tier, "full", id)
	for id in HALF_CASTERS:
		assert_eq(_cls(id).magic_tier, "half", id)
	for id in NON_CASTERS:
		assert_eq(_cls(id).magic_tier, "none", id)

func test_casters_have_at_least_three_starting_spells_in_pool() -> void:
	for id in FULL_CASTERS + HALF_CASTERS:
		assert_true(_cls(id).starting_spells.size() >= 3, "%s spell pool" % id)
		assert_true(_cls(id).is_caster(), id)

func test_non_casters_have_no_spells() -> void:
	for id in NON_CASTERS:
		assert_eq(_cls(id).starting_spells.size(), 0, id)
		assert_false(_cls(id).is_caster(), id)

func test_signature_spells() -> void:
	assert_eq(_cls("warlock").starting_spells[0], "eldritch_blast")
	assert_eq(_cls("bard").starting_spells[0], "bardic_inspiration")
	assert_eq(_cls("paladin").starting_spells[0], "divine_smite")
	assert_true(_cls("druid").starting_spells.has("wild_shape"))
	for id in EXPECTED_CLASSES:
		if id != "druid":
			assert_false(_cls(id).starting_spells.has("wild_shape"), "wild_shape is druid-only (%s)" % id)

# ── Weapon access (GDD §7 Class Weapon Access) ────────────────────────────────

func test_martial_classes_have_full_access() -> void:
	for id in ["fighter", "paladin", "barbarian", "ranger"]:
		var c := _cls(id)
		assert_eq(c.weapon_access_tier, "martial", id)
		for w in ["greatsword", "longbow", "dagger", "sling"]:
			assert_true(c.can_use_weapon(w), "%s → %s" % [id, w])

func test_rogue_and_bard_finesse_only() -> void:
	for id in ["rogue", "bard"]:
		var c := _cls(id)
		for w in ["rapier", "shortsword", "longsword", "hand_crossbow"]:
			assert_true(c.can_use_weapon(w), "%s → %s" % [id, w])
		for w in ["greataxe", "longbow", "heavy_crossbow"]:
			assert_false(c.can_use_weapon(w), "%s ✗ %s" % [id, w])

func test_monk_has_unarmed_and_shortsword_only_martial() -> void:
	var c := _cls("monk")
	assert_true(c.can_use_weapon("unarmed"))
	assert_true(c.can_use_weapon("shortsword"))
	assert_false(c.can_use_weapon("longsword"))
	assert_false(c.can_use_weapon("longbow"))

func test_cleric_martial_only_for_war_domain() -> void:
	var c := _cls("cleric")
	assert_false(c.can_use_weapon("warhammer", "Life Domain"))
	assert_true(c.can_use_weapon("warhammer", "War Domain"))
	assert_true(c.can_use_weapon("mace", "Life Domain"))

func test_druid_avoids_metal_martial_weapons() -> void:
	var c := _cls("druid")
	assert_true(c.can_use_weapon("scimitar"))
	assert_false(c.can_use_weapon("longsword"))
	assert_false(c.can_use_weapon("handaxe"))
	assert_false(c.can_use_weapon("shortbow"))

func test_wizard_and_sorcerer_limited_weapons() -> void:
	for id in ["wizard", "sorcerer"]:
		var c := _cls(id)
		assert_eq(c.weapon_access.size(), 5, id)
		assert_true(c.can_use_weapon("quarterstaff"), id)
		assert_false(c.can_use_weapon("mace"), id)

# ── Building helpers ──────────────────────────────────────────────────────────

func test_building_line_and_tier_parsing() -> void:
	assert_eq(AdventurerData.building_line("temple_t2"), "temple")
	assert_eq(AdventurerData.building_tier("temple_t2"), 2)
	assert_eq(AdventurerData.building_line("herb_garden_t3"), "herb_garden")
	assert_eq(AdventurerData.building_line("dungeon_entrance"), "dungeon_entrance")
	assert_eq(AdventurerData.building_tier("dungeon_entrance"), 1)

func test_line_tiers_keeps_highest_tier() -> void:
	var lines := AdventurerData.line_tiers(["temple_t1", "temple_t3", "smith_t1"])
	assert_eq(lines, {"temple": 3, "smith": 1})

func test_count_attractions_respects_min_tier() -> void:
	var cleric := _cls("cleric")  # temple T2+, holy_sanctuary T1+
	assert_eq(cleric.count_attractions({"temple": 1}), 0)
	assert_eq(cleric.count_attractions({"temple": 2}), 1)
	assert_eq(cleric.count_attractions({"temple": 3, "holy_sanctuary": 1}), 2)

func test_missing_needs() -> void:
	var paladin := _cls("paladin")  # temple T2, smith T1
	assert_eq(paladin.missing_needs({"temple": 1, "smith": 1}), ["temple_t2"] as Array[String])
	assert_eq(paladin.missing_needs({"temple": 2, "smith": 1}).size(), 0)
