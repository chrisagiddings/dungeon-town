extends GutTest
## Unit tests for #163 — production building tier chains.
##
## Validates that brewery, bakery, and alchemist have complete T1–T3 chains
## with produces/consumes fields at every tier, and that upgrade_to/upgrade_from
## pointers form a consistent linked list.

# ── Helpers ───────────────────────────────────────────────────────────────────

func _bld(id: String) -> BuildingData:
	return DataRegistry.get_building(id) as BuildingData

# ── Brewery chain ─────────────────────────────────────────────────────────────

func test_brewery_t1_exists() -> void:
	assert_not_null(_bld("brewery_t1"), "brewery_t1 not loaded")

func test_brewery_t2_exists() -> void:
	assert_not_null(_bld("brewery_t2"), "brewery_t2 not loaded")

func test_brewery_t3_exists() -> void:
	assert_not_null(_bld("brewery_t3"), "brewery_t3 not loaded")

func test_brewery_t1_produces_ale() -> void:
	var d := _bld("brewery_t1")
	assert_true("ale" in d.produces, "brewery_t1 must produce ale")
	assert_gt(int(d.produces["ale"]), 0)

func test_brewery_t2_produces_ale() -> void:
	var d := _bld("brewery_t2")
	assert_true("ale" in d.produces, "brewery_t2 must produce ale")
	assert_gt(int(d.produces["ale"]), 0)

func test_brewery_t3_produces_ale() -> void:
	var d := _bld("brewery_t3")
	assert_true("ale" in d.produces, "brewery_t3 must produce ale")
	assert_gt(int(d.produces["ale"]), 0)

func test_brewery_t1_consumes_grain() -> void:
	var d := _bld("brewery_t1")
	assert_true("grain" in d.consumes, "brewery_t1 must consume grain")

func test_brewery_t2_consumes_grain_and_wood() -> void:
	var d := _bld("brewery_t2")
	assert_true("grain" in d.consumes, "brewery_t2 must consume grain")
	assert_true("wood"  in d.consumes, "brewery_t2 must consume wood for barrels")

func test_brewery_t3_consumes_grain_and_wood() -> void:
	var d := _bld("brewery_t3")
	assert_true("grain" in d.consumes, "brewery_t3 must consume grain")
	assert_true("wood"  in d.consumes, "brewery_t3 must consume wood for barrels")

func test_brewery_production_scales_each_tier() -> void:
	var t1 := int(_bld("brewery_t1").produces.get("ale", 0))
	var t2 := int(_bld("brewery_t2").produces.get("ale", 0))
	var t3 := int(_bld("brewery_t3").produces.get("ale", 0))
	assert_gt(t2, t1, "brewery_t2 must produce more ale than T1")
	assert_gt(t3, t2, "brewery_t3 must produce more ale than T2")

func test_brewery_consumption_scales_each_tier() -> void:
	var t1 := int(_bld("brewery_t1").consumes.get("grain", 0))
	var t2 := int(_bld("brewery_t2").consumes.get("grain", 0))
	var t3 := int(_bld("brewery_t3").consumes.get("grain", 0))
	assert_gt(t2, t1, "brewery_t2 must consume more grain than T1")
	assert_gt(t3, t2, "brewery_t3 must consume more grain than T2")

func test_brewery_upgrade_chain_t1_to_t2() -> void:
	assert_eq(_bld("brewery_t1").upgrade_to, "brewery_t2")

func test_brewery_upgrade_chain_t2_from_t1() -> void:
	assert_eq(_bld("brewery_t2").upgrade_from, "brewery_t1")

func test_brewery_upgrade_chain_t2_to_t3() -> void:
	assert_eq(_bld("brewery_t2").upgrade_to, "brewery_t3")

func test_brewery_upgrade_chain_t3_from_t2() -> void:
	assert_eq(_bld("brewery_t3").upgrade_from, "brewery_t2")

func test_brewery_t3_is_terminal() -> void:
	assert_eq(_bld("brewery_t3").upgrade_to, "", "brewery_t3 has no next tier")

# ── Bakery chain ──────────────────────────────────────────────────────────────

func test_bakery_t1_exists() -> void:
	assert_not_null(_bld("bakery_t1"), "bakery_t1 not loaded")

func test_bakery_t2_exists() -> void:
	assert_not_null(_bld("bakery_t2"), "bakery_t2 not loaded")

func test_bakery_t3_exists() -> void:
	assert_not_null(_bld("bakery_t3"), "bakery_t3 not loaded")

func test_bakery_t1_produces_bread() -> void:
	var d := _bld("bakery_t1")
	assert_true("bread" in d.produces, "bakery_t1 must produce bread")

func test_bakery_t2_produces_bread() -> void:
	var d := _bld("bakery_t2")
	assert_true("bread" in d.produces, "bakery_t2 must produce bread")

func test_bakery_t3_produces_bread() -> void:
	var d := _bld("bakery_t3")
	assert_true("bread" in d.produces, "bakery_t3 must produce bread")

func test_bakery_all_tiers_consume_grain() -> void:
	for id in ["bakery_t1", "bakery_t2", "bakery_t3"]:
		var d := _bld(id)
		assert_true("grain" in d.consumes, "%s must consume grain" % id)

func test_bakery_production_scales_each_tier() -> void:
	var t1 := int(_bld("bakery_t1").produces.get("bread", 0))
	var t2 := int(_bld("bakery_t2").produces.get("bread", 0))
	var t3 := int(_bld("bakery_t3").produces.get("bread", 0))
	assert_gt(t2, t1, "bakery_t2 must produce more bread than T1")
	assert_gt(t3, t2, "bakery_t3 must produce more bread than T2")

func test_bakery_consumption_scales_each_tier() -> void:
	var t1 := int(_bld("bakery_t1").consumes.get("grain", 0))
	var t2 := int(_bld("bakery_t2").consumes.get("grain", 0))
	var t3 := int(_bld("bakery_t3").consumes.get("grain", 0))
	assert_gt(t2, t1, "bakery_t2 must consume more grain than T1")
	assert_gt(t3, t2, "bakery_t3 must consume more grain than T2")

func test_bakery_upgrade_chain_t1_to_t2() -> void:
	assert_eq(_bld("bakery_t1").upgrade_to, "bakery_t2")

func test_bakery_upgrade_chain_t2_from_t1() -> void:
	assert_eq(_bld("bakery_t2").upgrade_from, "bakery_t1")

func test_bakery_upgrade_chain_t2_to_t3() -> void:
	assert_eq(_bld("bakery_t2").upgrade_to, "bakery_t3")

func test_bakery_upgrade_chain_t3_from_t2() -> void:
	assert_eq(_bld("bakery_t3").upgrade_from, "bakery_t2")

func test_bakery_t3_is_terminal() -> void:
	assert_eq(_bld("bakery_t3").upgrade_to, "", "bakery_t3 has no next tier")

# ── Alchemist chain ───────────────────────────────────────────────────────────

func test_alchemist_t2_has_produces() -> void:
	var d := _bld("alchemist_t2")
	assert_false(d.produces.is_empty(), "alchemist_t2 must have produces dict")

func test_alchemist_t3_has_produces() -> void:
	var d := _bld("alchemist_t3")
	assert_false(d.produces.is_empty(), "alchemist_t3 must have produces dict")

func test_alchemist_t2_has_consumes() -> void:
	var d := _bld("alchemist_t2")
	assert_false(d.consumes.is_empty(), "alchemist_t2 must have consumes dict")

func test_alchemist_t3_has_consumes() -> void:
	var d := _bld("alchemist_t3")
	assert_false(d.consumes.is_empty(), "alchemist_t3 must have consumes dict")

func test_alchemist_t2_consumes_herbs() -> void:
	assert_true("herbs" in _bld("alchemist_t2").consumes)

func test_alchemist_t3_consumes_herbs() -> void:
	assert_true("herbs" in _bld("alchemist_t3").consumes)

func test_alchemist_t3_consumes_arcane_dust() -> void:
	## T3 alchemist requires dungeon materials; missing arcane_dust is a quality
	## penalty (-25%) rather than a halt (it's in QUALITY_INPUTS).
	assert_true("arcane_dust" in _bld("alchemist_t3").consumes)

func test_alchemist_produces_scale_each_tier() -> void:
	var t1 := int(_bld("alchemist_t1").produces.get("basic_potions", 0))
	var t2 := int(_bld("alchemist_t2").produces.get("basic_potions", 0))
	var t3 := int(_bld("alchemist_t3").produces.get("basic_potions", 0))
	assert_gt(t2, t1, "alchemist_t2 must produce more potions than T1")
	assert_gt(t3, t2, "alchemist_t3 must produce more potions than T2")

func test_alchemist_consumption_scales_each_tier() -> void:
	var t1 := int(_bld("alchemist_t1").consumes.get("herbs", 0))
	var t2 := int(_bld("alchemist_t2").consumes.get("herbs", 0))
	var t3 := int(_bld("alchemist_t3").consumes.get("herbs", 0))
	assert_gt(t2, t1, "alchemist_t2 must consume more herbs than T1")
	assert_gt(t3, t2, "alchemist_t3 must consume more herbs than T2")

func test_alchemist_upgrade_chain_t1_to_t2() -> void:
	assert_eq(_bld("alchemist_t1").upgrade_to, "alchemist_t2")

func test_alchemist_upgrade_chain_t2_from_t1() -> void:
	assert_eq(_bld("alchemist_t2").upgrade_from, "alchemist_t1")

func test_alchemist_upgrade_chain_t2_to_t3() -> void:
	assert_eq(_bld("alchemist_t2").upgrade_to, "alchemist_t3")

func test_alchemist_upgrade_chain_t3_from_t2() -> void:
	assert_eq(_bld("alchemist_t3").upgrade_from, "alchemist_t2")

# ── Net flow sanity checks ────────────────────────────────────────────────────

func test_brewery_ale_output_exceeds_grain_input() -> void:
	## Basic ratio check: brewing should produce more ale units than grain consumed
	for id in ["brewery_t1", "brewery_t2", "brewery_t3"]:
		var d := _bld(id)
		var ale: int   = int(d.produces.get("ale", 0))
		var grain: int = int(d.consumes.get("grain", 0))
		assert_gt(ale, grain, "%s should produce more ale than grain consumed" % id)

func test_bakery_bread_output_exceeds_grain_input() -> void:
	## Basic ratio check: baking should produce more bread units than grain consumed
	for id in ["bakery_t1", "bakery_t2", "bakery_t3"]:
		var d := _bld(id)
		var bread: int = int(d.produces.get("bread", 0))
		var grain: int = int(d.consumes.get("grain", 0))
		assert_gt(bread, grain, "%s should produce more bread than grain consumed" % id)
