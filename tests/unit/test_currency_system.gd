extends GutTest
## Unit tests for CurrencySystem denomination conversions and display formatting.

# ── Conversion helpers ────────────────────────────────────────────────────────

func test_cp_conversion() -> void:
	assert_eq(CurrencySystem.cp(7),   7)

func test_sp_conversion() -> void:
	assert_eq(CurrencySystem.sp(3),   30)

func test_gp_conversion() -> void:
	assert_eq(CurrencySystem.gp(5),   500)

func test_pp_conversion() -> void:
	assert_eq(CurrencySystem.pp(2),   20_000)

func test_1_gp_equals_10_sp() -> void:
	assert_eq(CurrencySystem.gp(1), CurrencySystem.sp(10))

func test_1_gp_equals_100_cp() -> void:
	assert_eq(CurrencySystem.gp(1), CurrencySystem.cp(100))

func test_1_pp_equals_100_gp() -> void:
	assert_eq(CurrencySystem.pp(1), CurrencySystem.gp(100))

func test_1_pp_equals_10000_cp() -> void:
	assert_eq(CurrencySystem.pp(1), CurrencySystem.cp(10_000))

# ── format() ─────────────────────────────────────────────────────────────────

func test_format_zero() -> void:
	assert_eq(CurrencySystem.format(0), "0 cp")

func test_format_small_cp() -> void:
	assert_eq(CurrencySystem.format(7), "7 cp")

func test_format_exactly_1sp() -> void:
	assert_eq(CurrencySystem.format(10), "1 sp")

func test_format_mixed_sp_cp() -> void:
	assert_eq(CurrencySystem.format(37), "3 sp 7 cp")

func test_format_exactly_1gp() -> void:
	assert_eq(CurrencySystem.format(100), "1 gp")

func test_format_mixed_gp_sp() -> void:
	assert_eq(CurrencySystem.format(150), "1 gp 5 sp")

func test_format_full_breakdown() -> void:
	assert_eq(CurrencySystem.format(137), "1 gp 3 sp 7 cp")

func test_format_exactly_1pp() -> void:
	assert_eq(CurrencySystem.format(10_000), "1 pp")

func test_format_mixed_pp_gp() -> void:
	assert_eq(CurrencySystem.format(25_000), "2 pp 50 gp")

func test_format_negative() -> void:
	assert_eq(CurrencySystem.format(-100), "−1 gp")

# ── format() compact ─────────────────────────────────────────────────────────

func test_compact_small_cp() -> void:
	assert_eq(CurrencySystem.format(7, true), "7 cp")

func test_compact_exactly_1gp() -> void:
	assert_eq(CurrencySystem.format(100, true), "1 gp")

func test_compact_1gp_5sp() -> void:
	assert_eq(CurrencySystem.format(150, true), "1 gp 5 sp")

func test_compact_large_pp() -> void:
	assert_eq(CurrencySystem.format(50_000, true), "5 pp")

# ── format_signed() ──────────────────────────────────────────────────────────

func test_format_signed_positive() -> void:
	assert_eq(CurrencySystem.format_signed(500), "+5 gp")

func test_format_signed_negative() -> void:
	assert_eq(CurrencySystem.format_signed(-200), "−2 gp")

# ── to_gp_float() ────────────────────────────────────────────────────────────

func test_to_gp_float_exact() -> void:
	assert_almost_eq(CurrencySystem.to_gp_float(500), 5.0, 0.001)

func test_to_gp_float_fractional() -> void:
	assert_almost_eq(CurrencySystem.to_gp_float(150), 1.5, 0.001)

# ── STARTING_GOLD check ───────────────────────────────────────────────────────

func test_starting_gold_is_50000_cp() -> void:
	assert_eq(EconomyState.STARTING_GOLD, 50_000)

func test_starting_gold_equals_500gp() -> void:
	assert_eq(EconomyState.STARTING_GOLD, CurrencySystem.gp(500))
