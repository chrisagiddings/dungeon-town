extends RefCounted
class_name CurrencySystem
## D&D-standard multi-denomination currency.
##
## All values stored internally in copper (cp).
## Conversion is transparent — holding gold can always pay for copper-priced goods.
##
##   1 gp = 10 sp = 100 cp
##   1 pp = 100 gp = 1,000 sp = 10,000 cp

# ── Conversion constants ──────────────────────────────────────────────────────
const CP_PER_SP: int  = 10
const CP_PER_GP: int  = 100
const CP_PER_PP: int  = 10_000

# ── Denomination helpers (value → cp) ────────────────────────────────────────

static func cp(amount: int) -> int:
	return amount

static func sp(amount: int) -> int:
	return amount * CP_PER_SP

static func gp(amount: int) -> int:
	return amount * CP_PER_GP

static func pp(amount: int) -> int:
	return amount * CP_PER_PP

# ── Formatting ────────────────────────────────────────────────────────────────

static func format(cp_amount: int, compact: bool = false) -> String:
	## Format a copper amount for display.
	## compact=false: "3 gp 2 sp 7 cp" (full breakdown when meaningful)
	## compact=true:  "3 gp" (largest denomination only, for tight UI)
	if cp_amount == 0:
		return "0 cp"
	var negative: bool = cp_amount < 0
	var abs_val:  int  = abs(cp_amount)
	var result:   String

	if compact:
		result = _format_compact(abs_val)
	else:
		result = _format_full(abs_val)

	return "−" + result if negative else result

static func format_signed(cp_amount: int) -> String:
	## Format with explicit +/− sign. Used for transaction logs and trend displays.
	if cp_amount >= 0:
		return "+" + format(cp_amount, true)
	return "−" + format(abs(cp_amount), true)

static func to_gp_float(cp_amount: int) -> float:
	## Returns gold equivalent as a float (useful for display as "1.5 gp").
	return float(cp_amount) / float(CP_PER_GP)

# ── Internal ──────────────────────────────────────────────────────────────────

static func _format_full(abs_cp: int) -> String:
	var parts: Array[String] = []
	var remaining: int = abs_cp

	var pp_val: int = remaining / CP_PER_PP
	remaining       = remaining % CP_PER_PP
	var gp_val: int = remaining / CP_PER_GP
	remaining       = remaining % CP_PER_GP
	var sp_val: int = remaining / CP_PER_SP
	var cp_val: int = remaining % CP_PER_SP

	if pp_val > 0: parts.append("%d pp" % pp_val)
	if gp_val > 0: parts.append("%d gp" % gp_val)
	if sp_val > 0: parts.append("%d sp" % sp_val)
	if cp_val > 0: parts.append("%d cp" % cp_val)

	return " ".join(parts) if parts.size() > 0 else "0 cp"

static func _format_compact(abs_cp: int) -> String:
	if abs_cp >= CP_PER_PP:
		var pp_val:   int   = abs_cp / CP_PER_PP
		var remainder: int  = abs_cp % CP_PER_PP
		if remainder == 0:
			return "%d pp" % pp_val
		return "%d pp %d gp" % [pp_val, remainder / CP_PER_GP]
	if abs_cp >= CP_PER_GP:
		var gp_val:   int   = abs_cp / CP_PER_GP
		var remainder: int  = abs_cp % CP_PER_GP
		if remainder == 0:
			return "%d gp" % gp_val
		return "%d gp %d sp" % [gp_val, remainder / CP_PER_SP]
	if abs_cp >= CP_PER_SP:
		var sp_val:   int   = abs_cp / CP_PER_SP
		var remainder: int  = abs_cp % CP_PER_SP
		if remainder == 0:
			return "%d sp" % sp_val
		return "%d sp %d cp" % [sp_val, remainder]
	return "%d cp" % abs_cp
