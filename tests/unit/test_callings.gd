extends GutTest
## Unit tests for callings, the B-rank subclass unlock and Higher Callings (#183).

const ALL_SUPPORT_LINES: Array = [
	"smith", "guard", "dojo", "monastery", "temple", "holy_sanctuary", "dark_shrine",
	"nature_shrine", "hunters_lodge", "mages_tower", "arcane", "thieves_guild",
	"library", "herb_garden", "bardic_college",
]

var _sys: CallingSystem

func before_each() -> void:
	_sys = CallingSystem.new(4242)

func _adv(class_id: String, calling: String, rank: String = "F") -> Adventurer:
	var a := Adventurer.new()
	a.id = "adv_test"
	a.first_name = "Test"
	a.last_name = "Subject"
	a.class_id = class_id
	a.calling = calling
	a.rank = rank
	return a

func _all_lines() -> Dictionary:
	var out: Dictionary = {}
	for l in ALL_SUPPORT_LINES:
		out[l] = 3
	return out

func _always(calling_id: String) -> void:
	## Make a Higher Calling certain for this test run.
	CallingSystem.higher_calling_def(calling_id)["chance"] = 1.0

func after_each() -> void:
	CallingSystem._data_cache = {}  # undo chance overrides

# ── Ranks ─────────────────────────────────────────────────────────────────────

func test_rank_for_level_follows_ladder() -> void:
	assert_eq(AdventurerRanks.rank_for_level(1), "F")
	assert_eq(AdventurerRanks.rank_for_level(3), "E")
	assert_eq(AdventurerRanks.rank_for_level(9), "D")
	assert_eq(AdventurerRanks.rank_for_level(10), "C")
	assert_eq(AdventurerRanks.rank_for_level(20), "B")
	assert_eq(AdventurerRanks.rank_for_level(50), "A+")
	assert_eq(AdventurerRanks.rank_for_level(100), "Legendary")

func test_rank_comparison() -> void:
	assert_true(AdventurerRanks.is_at_least("A+", "B"))
	assert_false(AdventurerRanks.is_at_least("C", "B"))
	assert_eq(AdventurerRanks.RANKS.size(), 11)

# ── Class data ────────────────────────────────────────────────────────────────

func test_support_and_fallback_reference_real_subclasses() -> void:
	for id in DataRegistry.get_all_adventurer_class_ids():
		var c := DataRegistry.get_adventurer(id) as AdventurerData
		for sub in c.subclass_support.keys():
			assert_has(c.subclasses, sub, "%s support key" % id)
		for sub in c.subclass_fallback.keys():
			assert_has(c.subclasses, sub, "%s fallback key" % id)
			var fb: String = c.subclass_fallback[sub]
			assert_has(c.subclasses, fb, "%s fallback target" % id)
			assert_false(c.is_rare_subclass(fb), "%s fallback %s must not be rare" % [id, fb])
		for sub in c.rare_subclasses:
			assert_has(c.subclasses, sub, "%s rare" % id)

func test_otherworlder_is_rare() -> void:
	var c := DataRegistry.get_adventurer("sorcerer") as AdventurerData
	assert_true(c.is_rare_subclass("Otherworlder"))

func test_every_class_has_a_subclass_needing_no_building() -> void:
	# So a fallback chain always ends somewhere any town supports.
	for id in DataRegistry.get_all_adventurer_class_ids():
		var c := DataRegistry.get_adventurer(id) as AdventurerData
		var any_free := false
		for sub in c.subclasses:
			if c.is_subclass_supported(sub, {}):
				any_free = true
		assert_true(any_free, id)

# ── Calling rolls ─────────────────────────────────────────────────────────────

func test_rare_calling_is_uncommon() -> void:
	var c := DataRegistry.get_adventurer("sorcerer") as AdventurerData
	var rare := 0
	for i in 2000:
		if _sys.roll_calling(c) == "Otherworlder":
			rare += 1
	assert_gt(rare, 0, "rare calling can still happen")
	assert_lt(rare, 150, "rare calling stays rare (~3%)")

func test_calling_hidden_until_c_rank() -> void:
	var a := _adv("fighter", "Samurai", "D")
	assert_eq(a.get_title(), "")
	assert_false(a.is_calling_revealed())
	a.rank = "C"
	assert_eq(a.get_title(), "Aspiring Samurai")

# ── Promotion ─────────────────────────────────────────────────────────────────

func test_reaching_c_reveals_calling_with_chronicle_entry() -> void:
	watch_signals(EventBus)
	var a := _adv("fighter", "Samurai", "D")
	var entries := _sys.set_rank(a, "C", {}, 12)
	assert_eq(entries.size(), 1)
	assert_eq(entries[0]["category"], "calling")
	assert_eq(a.subclass, "")
	assert_signal_emitted_with_parameters(EventBus, "adventurer_calling_revealed", ["adv_test", "Samurai"])

func test_reaching_b_with_support_takes_calling() -> void:
	watch_signals(EventBus)
	var a := _adv("fighter", "Samurai", "C")
	_sys.set_rank(a, "B", {"dojo": 1}, 30)
	assert_eq(a.subclass, "Samurai")
	assert_eq(a.chronicle.back()["category"], "subclass")
	assert_signal_emitted_with_parameters(EventBus, "adventurer_subclass_chosen", ["adv_test", "Samurai"])

func test_unsupported_calling_usually_settles_for_fallback() -> void:
	var settled := 0
	for i in 200:
		var a := _adv("fighter", "Samurai", "C")
		_sys.set_rank(a, "B", {"smith": 1}, 30)
		if a.subclass == "Weapon Master":
			settled += 1
		else:
			assert_eq(a.subclass, "Samurai", "stubborn ones keep the calling")
	assert_between(settled, 110, 170, "about 70% settle")

func test_fallback_chain_walks_to_a_supported_subclass() -> void:
	# No Dojo and no smith: Samurai → Weapon Master (unsupported) → Champion.
	var outcomes: Dictionary = {}
	for i in 200:
		var a := _adv("fighter", "Samurai", "C")
		_sys.set_rank(a, "B", {}, 30)
		outcomes[a.subclass] = true
	assert_true(outcomes.has("Champion"))
	assert_false(outcomes.has("Weapon Master"), "chain should not stop on an unsupported fallback")

func test_rare_calling_never_redirected() -> void:
	for i in 50:
		var a := _adv("sorcerer", "Otherworlder", "C")
		_sys.set_rank(a, "B", {}, 30)
		assert_eq(a.subclass, "Otherworlder")

func test_subclass_not_rerolled_on_later_promotion() -> void:
	var a := _adv("fighter", "Samurai", "C")
	_sys.set_rank(a, "B", _all_lines(), 30)
	var entries := _sys.set_rank(a, "A", {}, 60)
	assert_eq(a.subclass, "Samurai")
	assert_eq(entries.size(), 0)

func test_skipping_straight_to_b_reveals_and_chooses() -> void:
	var a := _adv("cleric", "Saintess", "D")
	var entries := _sys.set_rank(a, "B", _all_lines(), 40)
	assert_eq(entries.size(), 2)
	assert_eq(a.subclass, "Saintess")

func test_invalid_rank_rejected() -> void:
	var a := _adv("fighter", "Samurai", "C")
	_sys.set_rank(a, "Z", {}, 1)
	assert_push_error("unknown rank")
	assert_eq(a.rank, "C")

# ── Higher Callings ───────────────────────────────────────────────────────────

func test_last_one_standing_needs_three_losses() -> void:
	_always("last_one_standing")
	watch_signals(EventBus)
	var a := _adv("fighter", "Champion")
	assert_false(_sys.record_party_member_lost(a, 1))
	assert_false(_sys.record_party_member_lost(a, 2))
	assert_true(_sys.record_party_member_lost(a, 3))
	assert_true(a.has_higher_calling("last_one_standing"))
	assert_true(CallingSystem.is_trauma_blocked(a, "survivors_guilt"))
	assert_signal_emitted_with_parameters(EventBus, "higher_calling_gained", ["adv_test", "last_one_standing"])

func test_higher_calling_is_not_guaranteed() -> void:
	var granted := 0
	for i in 200:
		var a := _adv("fighter", "Champion")
		a.party_losses = 2
		if _sys.record_party_member_lost(a, 1):
			granted += 1
	assert_between(granted, 25, 80, "about 25% chance")

func test_higher_calling_granted_once() -> void:
	_always("unbreakable_will")
	var a := _adv("paladin", "Devotion")
	assert_true(_sys.record_ultimatum_carried(a, 1))
	assert_false(_sys.record_ultimatum_carried(a, 2))
	assert_eq(a.higher_callings.size(), 1)

func test_near_death_adds_fear_and_quest() -> void:
	var a := _adv("ranger", "Hunter")
	var quest := _sys.record_near_death(a, "spider", 5)
	assert_eq(quest["status"], "active")
	assert_eq(quest["needed"], 5)
	assert_almost_eq(CallingSystem.enemy_modifier(a, "spider"), -0.25, 0.001)
	assert_eq(CallingSystem.enemy_modifier(a, "goblin"), 0.0)
	# A second near death to the same enemy does not stack another trauma.
	_sys.record_near_death(a, "spider", 6)
	assert_eq(a.traumas.size(), 1)

func test_fears_reckoning_turns_fear_into_bonus() -> void:
	var a := _adv("ranger", "Hunter")
	_sys.record_near_death(a, "spider", 5)
	for i in 5:
		_sys.record_fight_vs(a, "spider", true, 6 + i)
	assert_true(a.has_higher_calling("fears_reckoning"))
	assert_almost_eq(CallingSystem.enemy_modifier(a, "spider"), 0.20, 0.001)
	assert_true(CallingSystem.get_fear_quest(a, "spider").is_empty())

func test_losing_deepens_fear_and_resets_progress() -> void:
	var a := _adv("ranger", "Hunter")
	var quest := _sys.record_near_death(a, "spider", 5)
	_sys.record_fight_vs(a, "spider", true, 6)
	_sys.record_fight_vs(a, "spider", false, 7)
	assert_eq(quest["wins"], 0)
	assert_almost_eq(CallingSystem.enemy_modifier(a, "spider"), -0.35, 0.001)
	for i in 5:
		_sys.record_fight_vs(a, "spider", false, 8 + i)
	assert_almost_eq(CallingSystem.enemy_modifier(a, "spider"), -0.50, 0.001, "penalty is capped")

func test_curse_eater_needs_thirty_days() -> void:
	_always("curse_eater")
	var a := _adv("cleric", "Life Domain")
	assert_false(_sys.record_curse_survived(a, "rot", 10, 10))
	assert_true(_sys.record_curse_survived(a, "rot", 30, 30))

func test_spite_forged_per_party() -> void:
	_always("spite_forged")
	var a := _adv("rogue", "Thief")
	assert_true(_sys.record_outranked_old_party(a, "party_1", 40))
	assert_false(_sys.record_outranked_old_party(a, "party_1", 41))

# ── Save data ─────────────────────────────────────────────────────────────────

func test_round_trip_keeps_callings() -> void:
	var a := _adv("ranger", "Spirit Archer", "C")
	_sys.record_near_death(a, "wolf", 3)
	_always("unbreakable_will")
	_sys.record_ultimatum_carried(a, 4)
	a.party_losses = 2
	var b := Adventurer.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq(b.to_dict(), a.to_dict())
	assert_almost_eq(CallingSystem.enemy_modifier(b, "wolf"), -0.25, 0.001)

func test_legacy_save_moves_low_rank_subclass_to_calling() -> void:
	var low := Adventurer.from_dict({"id": "a1", "class_id": "fighter", "subclass": "Samurai", "level": 4})
	assert_eq(low.rank, "E")
	assert_eq(low.calling, "Samurai")
	assert_eq(low.subclass, "")
	var high := Adventurer.from_dict({"id": "a2", "class_id": "fighter", "subclass": "Guardian", "level": 22})
	assert_eq(high.rank, "B")
	assert_eq(high.subclass, "Guardian")
	assert_eq(high.calling, "Guardian")
