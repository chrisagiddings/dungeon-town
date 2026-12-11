extends RefCounted
class_name EfficiencyCalculator
## Calculates a building's operational efficiency as a 0.0–1.0 multiplier.
##
## Efficiency is the product of:
##   staffing ratio   × supply completeness   [× specialist bonus]
##
## Used by ProductionManager, IncomeManager (future), HealingManager (future).
## Designed as a static evaluator — no scene tree dependencies.
##
## Staffing tiers (BuildingData.staffing = workers required):
##   100%          → 1.0
##   50–99%        → proportional (0.5–0.99)
##   1–49%         → severe — capped at 0.4
##   0% (unstaffed)→ 0.0 for active; 0.2 for passive
##
## Supply penalties (multiplicative, applied per missing input type):
##   Primary input missing   → 0.0  (halt)
##   Secondary input missing → ×0.5 per missing type
##   Quality input missing   → ×0.75 per missing type

## Input classification — determines penalty when missing.
## Extend as new resource tiers are added.
const PRIMARY_INPUTS:   Array[String] = [
	"grain", "wood", "stone", "herbs", "iron_ore", "iron_ingot", "water",
]
const SECONDARY_INPUTS: Array[String] = [
	"ale", "bread", "basic_potions", "cloth", "leather", "coal",
]
const QUALITY_INPUTS:   Array[String] = [
	"fine_cloth", "arcane_dust", "crystal", "steel", "soul_crystal",
]

# ── Result helpers ────────────────────────────────────────────────────────────

static func _factor(label: String, value: float, reason: String) -> Dictionary:
	return {"label": label, "value": value, "reason": reason}

# ── Public API ────────────────────────────────────────────────────────────────

static func evaluate(
		data: BuildingData,
		assigned_workers: int,
		inventory: Object  # ResourceInventory or a building buffer view (#148)
	) -> Dictionary:
	## Returns {efficiency: float, factors: Array[Dictionary], summary: String}
	## efficiency: 0.0 → 1.0
	## factors: list of contributing modifiers for UI display

	if data == null:
		return {"efficiency": 0.0, "factors": [], "summary": "No data"}

	var factors: Array[Dictionary] = []

	# ── 1. Staffing factor ────────────────────────────────────────────────────
	var staffing_factor := _staffing_factor(data, assigned_workers)
	factors.append(staffing_factor)

	# If fully unstaffed and active building → halt immediately
	if staffing_factor["value"] == 0.0:
		return {
			"efficiency": 0.0,
			"factors": factors,
			"summary": "Halted: no staff"
		}

	# ── 2. Supply completeness factor ─────────────────────────────────────────
	var supply_factor := 1.0
	var supply_factors: Array[Dictionary] = []

	if inventory != null and not data.consumes.is_empty():
		for res_id in data.consumes.keys():
			var needed: int  = int(data.consumes[res_id])
			var have:   bool = inventory.has_resource(res_id, needed)
			if not have:
				var sf := _supply_penalty(res_id, needed)
				supply_factors.append(sf)
				supply_factor *= sf["value"]
				if supply_factor == 0.0:
					break  # primary input missing → halt, no need to check further

	factors.append_array(supply_factors)

	# ── 3. Combine ────────────────────────────────────────────────────────────
	var raw: float = staffing_factor["value"] * supply_factor
	# Specialist bonus (+25%, up to 1.0) — stubbed for #101
	# var specialist := StaffingManager.has_specialist(instance_id)
	# if specialist: raw = minf(raw * 1.25, 1.0)

	var efficiency: float = clampf(raw, 0.0, 1.0)
	var summary: String   = _summary(efficiency, factors)

	return {"efficiency": efficiency, "factors": factors, "summary": summary}

# ── Staffing ──────────────────────────────────────────────────────────────────

static func _staffing_factor(data: BuildingData, assigned: int) -> Dictionary:
	var required: int = data.staffing
	if required <= 0:
		return _factor("Staffing", 1.0, "No staff required")

	if assigned >= required:
		return _factor("Staffing", 1.0, "Fully staffed (%d/%d)" % [assigned, required])

	if assigned == 0:
		# Passive buildings (staffing == 0 treated above; here staffing > 0 but assigned = 0)
		var passive_value: float = 0.2 if _is_passive(data) else 0.0
		var label: String = "Unstaffed (passive 20%)" if passive_value > 0.0 else "Halted: no staff"
		return _factor("Staffing", passive_value, label)

	var ratio: float = float(assigned) / float(required)
	var value: float
	if ratio >= 0.5:
		value = ratio  # proportional between 50–99%
	else:
		value = minf(ratio, 0.4)  # severe cap below 50%

	return _factor("Staffing", value,
		"Understaffed (%d/%d — %.0f%%)" % [assigned, required, ratio * 100.0])

static func _is_passive(data: BuildingData) -> bool:
	## Passive buildings provide ambient bonuses that don't fully halt.
	## Currently: civic/residential buildings with no production.
	return data.produces.is_empty() and data.consumes.is_empty()

# ── Supply completeness ───────────────────────────────────────────────────────

static func _supply_penalty(res_id: String, needed: int) -> Dictionary:
	var name: String = ResourceInventory.DISPLAY_NAMES.get(res_id,
		res_id.capitalize().replace("_", " "))

	if res_id in PRIMARY_INPUTS:
		return _factor("Supply", 0.0,
			"Halted: missing %s (needs %d)" % [name, needed])

	if res_id in SECONDARY_INPUTS:
		return _factor("Supply", 0.5,
			"−50%%: low %s (needs %d/day)" % [name, needed])

	if res_id in QUALITY_INPUTS:
		return _factor("Supply", 0.75,
			"−25%%: missing %s (needs %d/day)" % [name, needed])

	# Unknown resource type — treat as secondary
	return _factor("Supply", 0.5,
		"−50%%: missing %s (needs %d/day)" % [name, needed])

# ── Summary string ────────────────────────────────────────────────────────────

static func _summary(efficiency: float, factors: Array[Dictionary]) -> String:
	if efficiency >= 1.0:
		return "Operating at full efficiency"
	if efficiency == 0.0:
		for f in factors:
			if f["value"] == 0.0:
				return f["reason"]
		return "Halted"
	var pct: int = int(efficiency * 100.0)
	# Find the biggest penalty reason
	var worst_reason: String = ""
	var worst_val: float = 1.0
	for f in factors:
		if f["value"] < worst_val:
			worst_val = f["value"]
			worst_reason = f["reason"]
	return "%d%% efficiency — %s" % [pct, worst_reason]
