extends Node
## ImportManager — auto-imports resources when the town stockpile runs dry.
##
## When a building's required input resource is unavailable and is marked
## importable, this system purchases one day's worth at 2× market price.
## Non-importable resources (dungeon materials, crystals) cause production
## to halt as normal — there is no trade route for them.
##
## Import can be disabled globally (GameState.imports_enabled = false) for
## challenge modes or player preference.

const IMPORT_LABEL: String = "import"

# ── State ─────────────────────────────────────────────────────────────────────
## Tracks which resources are currently being imported — cleared each day.
## Used by the TopBar alert to show "Importing: Grain, Herbs"
var _active_imports: Array[String] = []

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	EventBus.debug_log_message.emit("ImportManager: ready")

# ── Public API ────────────────────────────────────────────────────────────────

func try_import(resource_id: String, amount: int) -> bool:
	## Attempt to import `amount` units of `resource_id` at 2× market price.
	## Returns true if the import succeeded (gold was available and resource importable).
	## Returns false if imports disabled, non-importable, or player cannot afford it.
	if not GameState.imports_enabled:
		return false
	if not TradePolicy.can_import(resource_id):  # per-resource player toggle
		return false

	var unit_price: int  = ResourceInventory.get_import_price(resource_id)
	var total_cost:  int  = unit_price * amount

	if total_cost <= 0:
		return false

	if not EconomyState.spend_gold(total_cost, "%s:%s×%d" % [IMPORT_LABEL, resource_id, amount]):
		EventBus.debug_log_message.emit(
			"Import failed: cannot afford %s (%s for %d units)" % [
				ResourceInventory.get_display_name(resource_id),
				CurrencySystem.format(total_cost, true),
				amount
			]
		)
		return false

	ResourceInventory.add_resource(resource_id, amount)
	_active_imports.append(resource_id)
	EventBus.resource_imported.emit(resource_id, amount, total_cost)
	EventBus.debug_log_message.emit(
		"Imported %d %s for %s (2× market)" % [
			amount,
			ResourceInventory.get_display_name(resource_id),
			CurrencySystem.format(total_cost, true)
		]
	)
	return true

func get_active_imports() -> Array[String]:
	## Returns resources currently being imported this day (for UI alerts).
	return _active_imports.duplicate()

func clear_daily() -> void:
	## Call at start of each new day to reset the active imports list.
	_active_imports.clear()
