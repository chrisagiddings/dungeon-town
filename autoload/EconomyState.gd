extends Node
## EconomyState — copper-based ledger for all financial flow.
## All values stored in copper (cp). Use CurrencySystem for conversion and display.
##
## 1 gp = 100 cp  |  1 sp = 10 cp  |  1 pp = 10,000 cp

# ── Constants ─────────────────────────────────────────────────────────────────
## Starting balance in copper (500 gp × 100 = 50,000 cp)
const STARTING_GOLD: int = 50_000
const MAX_TRANSACTION_LOG: int = 100

# ── State ─────────────────────────────────────────────────────────────────────
var gold: int = STARTING_GOLD
var total_income: int = 0
var total_expenses: int = 0
var transaction_log: Array[Dictionary] = []

## Mayor's share of loot brought back from the dungeon (GDD §14: configurable 5–25%).
const DUNGEON_TAX_MIN: float = 0.05
const DUNGEON_TAX_MAX: float = 0.25
var dungeon_tax_rate: float = 0.10

## Resets each day — used by Treasury UI for daily net display
var today_income:   int = 0
var today_expenses: int = 0

# ── Public API ────────────────────────────────────────────────────────────────

func add_gold(amount: int, source: String = "unknown") -> void:
	## Add gold to the balance (income). Emits gold_changed and income_recorded.
	if amount <= 0:
		push_warning("EconomyState.add_gold: non-positive amount %d" % amount)
		return
	gold += amount
	total_income  += amount
	today_income  += amount
	_log_transaction(amount, source, true)
	EventBus.gold_changed.emit(gold, amount)
	EventBus.income_recorded.emit(amount, source)

func spend_gold(amount: int, reason: String = "unknown") -> bool:
	## Deduct gold. Returns false (and does nothing) if insufficient funds.
	if amount <= 0:
		push_warning("EconomyState.spend_gold: non-positive amount %d" % amount)
		return false
	if gold < amount:
		return false
	gold -= amount
	total_expenses  += amount
	today_expenses  += amount
	_log_transaction(-amount, reason, false)
	EventBus.gold_changed.emit(gold, -amount)
	EventBus.expense_recorded.emit(amount, reason)
	return true

func set_dungeon_tax_rate(rate: float) -> void:
	dungeon_tax_rate = clampf(rate, DUNGEON_TAX_MIN, DUNGEON_TAX_MAX)

func dungeon_tax_on(loot_gold: int) -> int:
	return roundi(max(0, loot_gold) * dungeon_tax_rate)

func can_afford(amount: int) -> bool:
	return gold >= amount

func get_net_income() -> int:
	return total_income - total_expenses

func get_today_net() -> int:
	return today_income - today_expenses

func reset_daily() -> void:
	today_income   = 0
	today_expenses = 0

func get_summary() -> String:
	return "Gold: %d | In: %d | Out: %d | Net: %d" % [
		gold, total_income, total_expenses, get_net_income()
	]

# ── Internal ──────────────────────────────────────────────────────────────────

func _log_transaction(delta: int, label: String, is_income: bool) -> void:
	transaction_log.append({
		"day":       GameState.current_day,
		"hour":      GameState.current_hour,
		"delta":     delta,
		"label":     label,
		"is_income": is_income,
		"balance":   gold,
	})
	if transaction_log.size() > MAX_TRANSACTION_LOG:
		transaction_log.pop_front()
