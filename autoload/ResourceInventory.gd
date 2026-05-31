extends Node
## ResourceInventory — town-wide resource stockpile.
## Authoritative store for all material resources. Buildings read from and write
## to this autoload. Gold lives in EconomyState; all other resources live here.
##
## All T1/T2 resource ids are pre-seeded at 0 so UI and production systems can
## always reference them without nil-checks.

# ── Seeded resource IDs ───────────────────────────────────────────────────────
const RESOURCE_IDS: Array[String] = [
	# Tier 1
	"grain", "wood", "stone", "herbs", "leather",
	# Tier 2
	"iron_ore", "iron_ingot", "ale", "bread", "cloth", "rope_lumber",
	# Road maintenance materials
	"carved_stone",
	# Tier 3 (pre-seeded so production chains can reference them)
	"steel", "coal", "arcane_dust", "crystal", "fine_cloth", "basic_potions",
]

## Base market price in copper per unit. Import costs 2× this.
## Price 0 = non-importable (dungeon/rare materials only).
const BASE_PRICES: Dictionary = {
	"grain":         20,   "wood":          15,   "stone":         15,
	"herbs":         30,   "leather":       25,   "iron_ore":      40,
	"iron_ingot":    80,   "ale":           35,   "bread":         25,
	"cloth":         45,   "rope_lumber":   30,   "steel":        200,
	"coal":          50,   "arcane_dust":    0,   "crystal":        0,
	"fine_cloth":   120,   "basic_potions": 60,   "carved_stone":  50,
	"water":         10,   "firewood":      12,
}

static func is_importable(resource_id: String) -> bool:
	return BASE_PRICES.get(resource_id, 0) > 0

static func get_import_price(resource_id: String) -> int:
	## Import costs 2× base market price
	return BASE_PRICES.get(resource_id, 0) * 2

## Human-readable display names per resource id
const DISPLAY_NAMES: Dictionary = {
	"grain":        "Grain",
	"wood":         "Wood",
	"stone":        "Stone",
	"herbs":        "Herbs",
	"leather":      "Leather",
	"iron_ore":     "Iron Ore",
	"iron_ingot":   "Iron Ingot",
	"ale":          "Ale",
	"bread":        "Bread",
	"cloth":        "Cloth",
	"rope_lumber":  "Rope & Lumber",
	"carved_stone":  "Carved Stone",
	"steel":        "Steel",
	"coal":         "Coal",
	"arcane_dust":  "Arcane Dust",
	"crystal":      "Crystal",
	"fine_cloth":   "Fine Cloth",
	"basic_potions":"Basic Potions",
}

# ── State ─────────────────────────────────────────────────────────────────────
var _stock: Dictionary = {}  ## resource_id → int

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_seed_resources()
	EventBus.debug_log_message.emit("ResourceInventory: ready (%d resource types)" % _stock.size())

# ── Public API ────────────────────────────────────────────────────────────────

func add_resource(id: String, amount: int) -> void:
	## Add amount to the stockpile. Silently seeds the id if not present.
	if amount <= 0:
		push_warning("ResourceInventory.add_resource: non-positive amount %d for '%s'" % [amount, id])
		return
	_stock[id] = _stock.get(id, 0) + amount
	EventBus.resource_changed.emit(id, _stock[id], amount)

func consume_resource(id: String, amount: int) -> bool:
	## Deduct amount. Returns false (no-op) if insufficient.
	if amount <= 0:
		push_warning("ResourceInventory.consume_resource: non-positive amount %d for '%s'" % [amount, id])
		return false
	var current: int = _stock.get(id, 0)
	if current < amount:
		return false
	_stock[id] = current - amount
	EventBus.resource_changed.emit(id, _stock[id], -amount)
	if _stock[id] == 0:
		EventBus.resource_depleted.emit(id)
	return true

func has_resource(id: String, amount: int = 1) -> bool:
	return _stock.get(id, 0) >= amount

func get_amount(id: String) -> int:
	return _stock.get(id, 0)

func get_all() -> Dictionary:
	## Returns a copy of the full stockpile dict.
	return _stock.duplicate()

func get_display_name(id: String) -> String:
	return DISPLAY_NAMES.get(id, id.capitalize().replace("_", " "))

func calculate_daily_delta(grid: BuildingGrid) -> Dictionary:
	## Returns expected daily net change per resource based on placed buildings.
	## Positive = net gain (produces > consumes). Does not account for efficiency.
	var delta: Dictionary = {}
	if grid == null:
		return delta
	for placement in grid.get_placements():
		var data: BuildingData = DataRegistry.get_building(placement.get("data_id", "")) as BuildingData
		if data == null:
			continue
		for res_id in data.produces.keys():
			delta[res_id] = delta.get(res_id, 0) + int(data.produces[res_id])
		for res_id in data.consumes.keys():
			delta[res_id] = delta.get(res_id, 0) - int(data.consumes[res_id])
	return delta

func clear() -> void:
	_seed_resources()

# ── Save / Load ───────────────────────────────────────────────────────────────

func get_save_data() -> Dictionary:
	return _stock.duplicate()

func restore_from_save(data: Dictionary) -> void:
	_seed_resources()
	for id in data.keys():
		_stock[str(id)] = int(data[id])

# ── Internal ──────────────────────────────────────────────────────────────────

func _seed_resources() -> void:
	_stock.clear()
	for id in RESOURCE_IDS:
		_stock[id] = 0
