extends RefCounted
class_name CombatSimulator
## Stat-based, auto-resolved, round-by-round combat (GDD §9, issue #43).
##
## Formula: damage = attack × class_bonus × variance − target_defense (min 1)
## The player only watches: each call to resolve_round() plays one round and
## returns readable log lines so the dungeon sidebar can show the fight unfold.
##
## Combatants are plain Dictionaries so the run, the UI and tests can share them:
##   adventurer: { id, name, class_id, class_label, hp, max_hp, attack, defense, used_second_wind }
##   mob:        { uid, mob_id, name, rank, hp, max_hp, attack, defense, abilities, enraged,
##                 loot_table_id, gold_min, gold_max }

const MAX_ROUNDS: int = 60
const VARIANCE_MIN: float = 0.85
const VARIANCE_MAX: float = 1.15

## Class damage multipliers (class_bonus in the GDD formula).
const CLASS_BONUS: Dictionary = {
	"fighter":   1.2,  "paladin": 1.1,  "barbarian": 1.25, "monk":    1.15,
	"rogue":     1.1,  "ranger":  1.15,
	"wizard":    1.3,  "sorcerer": 1.3, "warlock":   1.25,
	"cleric":    0.9,  "druid":   1.0,  "bard":      0.95,
}

## Which signature ability each class uses in this first slice. Classes share
## four archetypes until per-class skills and spells land (M5).
const ABILITY_ARCHETYPE: Dictionary = {
	"fighter": "fighter", "paladin": "fighter", "barbarian": "fighter", "monk": "fighter",
	"rogue": "rogue", "ranger": "rogue",
	"wizard": "wizard", "sorcerer": "wizard", "warlock": "wizard",
	"cleric": "cleric", "druid": "cleric", "bard": "cleric",
}

# ── Class ability thresholds ──────────────────────────────────────────────────
const SECOND_WIND_THRESHOLD: float = 0.35  ## Fighter heals 30% once at ≤35% HP
const SECOND_WIND_HEAL: float = 0.30
const CLERIC_HEAL_THRESHOLD: float = 0.50  ## Cleric heals the most hurt ally at ≤50% HP
const CLERIC_HEAL_BASE: int = 12
const FIREBALL_EVERY: int = 3              ## Wizard casts Fireball every 3rd round
const FIREBALL_MULT: float = 0.6           ## Fireball hits every mob at 60% power, half armour
const SNEAK_ATTACK_MULT: float = 2.0       ## Rogue doubles damage in round 1

# ── Mob ability tuning ───────────────────────────────────────────────────────
const BLOCK_REDUCTION: float = 0.20
const ENRAGE_THRESHOLD: float = 0.50
const ENRAGE_MULT: float = 1.30

var party: Array = []   ## Array[Dictionary] — shared with the run (HP persists between rooms)
var mobs: Array = []    ## Array[Dictionary] — alive and dead mobs of this encounter
var round_number: int = 0
var finished: bool = false
var victory: bool = false
var _rng: RandomNumberGenerator

func _init(party_ref: Array, encounter: Array, rng: RandomNumberGenerator = null) -> void:
	party = party_ref
	mobs = encounter
	_rng = rng if rng else RandomNumberGenerator.new()

# ── Factories ────────────────────────────────────────────────────────────────

static func make_adventurer(adv_id: String, adv_name: String, data: AdventurerData) -> Dictionary:
	return {
		"id": adv_id,
		"name": adv_name,
		"class_id": data.id,
		"class_label": data.class_label,
		"hp": data.base_hp,
		"max_hp": data.base_hp,
		"attack": data.base_attack,
		"defense": data.base_defense,
		"used_second_wind": false,
	}

static func make_from_adventurer(a: Adventurer) -> Dictionary:
	## Combatant for a real town adventurer (uses their rolled stats, not the class template).
	var cls := a.get_class_data()
	return {
		"id": a.id,
		"name": a.first_name if not a.first_name.is_empty() else a.id,
		"class_id": a.class_id,
		"class_label": cls.display_name if cls else a.class_id.capitalize(),
		"hp": a.max_hp,
		"max_hp": a.max_hp,
		"attack": a.attack,
		"defense": a.defense,
		"used_second_wind": false,
	}

static func make_mob(data: MobData, uid: int) -> Dictionary:
	return {
		"uid": uid,
		"mob_id": data.id,
		"name": data.display_name,
		"rank": data.rank,
		"hp": data.hp,
		"max_hp": data.hp,
		"attack": data.attack,
		"defense": data.defense,
		"abilities": Array(data.abilities),
		"enraged": false,
		"loot_table_id": data.loot_table_id,
		"gold_min": data.gold_drop_min,
		"gold_max": data.gold_drop_max,
	}

# ── Queries ──────────────────────────────────────────────────────────────────

static func is_alive(c: Dictionary) -> bool:
	return int(c.get("hp", 0)) > 0

static func alive(list: Array) -> Array:
	return list.filter(func(c): return is_alive(c))

static func hp_ratio(c: Dictionary) -> float:
	return float(c["hp"]) / float(max(1, int(c["max_hp"])))

static func class_bonus(class_id: String) -> float:
	return float(CLASS_BONUS.get(class_id, 1.0))

static func archetype(class_id: String) -> String:
	return str(ABILITY_ARCHETYPE.get(class_id, ""))

static func compute_damage(attack: float, multiplier: float, variance: float, defense: float) -> int:
	return max(1, roundi(attack * multiplier * variance - defense))

# ── Round resolution ─────────────────────────────────────────────────────────

func resolve_round() -> Dictionary:
	## Plays one round. Returns { round, lines, killed, downed, finished, victory }.
	var out: Dictionary = {
		"round": 0, "lines": [], "killed": [], "downed": [], "finished": finished, "victory": victory,
	}
	if finished:
		return out
	round_number += 1
	out["round"] = round_number
	var lines: Array = out["lines"]

	# ── Party acts ──
	for adv in party:
		if not is_alive(adv) or alive(mobs).is_empty():
			continue
		_adventurer_turn(adv, lines, out["killed"])

	# ── Mobs act ──
	for mob in mobs:
		if not is_alive(mob) or alive(party).is_empty():
			continue
		_mob_turn(mob, lines, out["downed"])

	# ── End conditions ──
	if alive(mobs).is_empty():
		finished = true
		victory = true
		lines.append("[color=lime]Victory![/color]")
	elif alive(party).is_empty():
		finished = true
		victory = false
		lines.append("[color=red]The party has fallen.[/color]")
	elif round_number >= MAX_ROUNDS:
		finished = true
		victory = false
		lines.append("[color=orange]Exhausted, the party breaks off the fight.[/color]")
	out["finished"] = finished
	out["victory"] = victory
	return out

func _adventurer_turn(adv: Dictionary, lines: Array, killed: Array) -> void:
	var cid: String = str(adv["class_id"])
	var role: String = archetype(cid)
	match role:
		"fighter":
			if not adv["used_second_wind"] and hp_ratio(adv) <= SECOND_WIND_THRESHOLD:
				adv["used_second_wind"] = true
				var healed: int = _heal(adv, roundi(adv["max_hp"] * SECOND_WIND_HEAL))
				lines.append("%s uses [color=cyan]Second Wind[/color] (+%d HP)" % [adv["name"], healed])
				return
		"cleric":
			var hurt := _most_hurt_ally()
			if not hurt.is_empty() and hp_ratio(hurt) <= CLERIC_HEAL_THRESHOLD:
				var healed: int = _heal(hurt, CLERIC_HEAL_BASE + int(adv["attack"]))
				lines.append("%s [color=cyan]heals[/color] %s (+%d HP)" % [adv["name"], hurt["name"], healed])
				return
		"wizard":
			if round_number % FIREBALL_EVERY == 0 and alive(mobs).size() > 1:
				var parts: Array[String] = []
				for m in alive(mobs):
					var dmg := _damage_to_mob(m, float(adv["attack"]) * class_bonus(cid) * FIREBALL_MULT, true)
					parts.append("%s %d" % [m["name"], dmg])
					_check_kill(m, lines, killed)
				lines.append("%s casts [color=orange]Fireball[/color]: %s" % [adv["name"], ", ".join(parts)])
				return

	var target: Dictionary = alive(mobs)[0]
	var mult: float = class_bonus(cid)
	var verb: String = "hits"
	if role == "rogue" and round_number == 1:
		mult *= SNEAK_ATTACK_MULT
		verb = "[color=yellow]sneak-attacks[/color]"
	var dmg := _damage_to_mob(target, float(adv["attack"]) * mult, false)
	lines.append("%s %s %s for %d" % [adv["name"], verb, target["name"], dmg])
	_check_kill(target, lines, killed)

func _mob_turn(mob: Dictionary, lines: Array, downed: Array) -> void:
	var abilities: Array = mob["abilities"]
	if "enrage" in abilities and not mob["enraged"] and hp_ratio(mob) <= ENRAGE_THRESHOLD:
		mob["enraged"] = true
		lines.append("[color=red]%s becomes enraged![/color]" % mob["name"])
	var targets := alive(party)
	var target: Dictionary = targets[_rng.randi_range(0, targets.size() - 1)]
	var mult: float = ENRAGE_MULT if mob["enraged"] else 1.0
	var ignores_armor: bool = "swarm" in abilities or "poison" in abilities
	var def: float = 0.0 if ignores_armor else float(target["defense"])
	var dmg := compute_damage(float(mob["attack"]), mult, _variance(), def)
	target["hp"] = max(0, int(target["hp"]) - dmg)
	lines.append("[color=#c88]%s hits %s for %d[/color]" % [mob["name"], target["name"], dmg])
	if not is_alive(target):
		downed.append(target)
		lines.append("[color=red]%s is down![/color]" % target["name"])

func _damage_to_mob(mob: Dictionary, raw_attack: float, half_armor: bool) -> int:
	var def: float = float(mob["defense"]) * (0.5 if half_armor else 1.0)
	var dmg := compute_damage(raw_attack, 1.0, _variance(), def)
	if "block" in mob["abilities"]:
		dmg = max(1, roundi(dmg * (1.0 - BLOCK_REDUCTION)))
	mob["hp"] = max(0, int(mob["hp"]) - dmg)
	return dmg

func _check_kill(mob: Dictionary, lines: Array, killed: Array) -> void:
	if not is_alive(mob) and not killed.has(mob):
		killed.append(mob)
		lines.append("[color=lime]%s is slain.[/color]" % mob["name"])

func _heal(c: Dictionary, amount: int) -> int:
	var before: int = int(c["hp"])
	c["hp"] = min(int(c["max_hp"]), before + amount)
	return int(c["hp"]) - before

func _most_hurt_ally() -> Dictionary:
	var best: Dictionary = {}
	for a in alive(party):
		if best.is_empty() or hp_ratio(a) < hp_ratio(best):
			best = a
	return best

func _variance() -> float:
	return _rng.randf_range(VARIANCE_MIN, VARIANCE_MAX)
