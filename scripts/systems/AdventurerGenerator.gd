extends RefCounted
class_name AdventurerGenerator
## Procedural adventurer generator (issue #26, GDD §7).
##
## Rolls name, class (weighted by the town's buildings), rank, a hidden calling
## (the subclass is only taken at B rank, #183), starting gear
## and gold for the level, spells and weapon proficiencies, characteristics
## (2–3 traits, 1–2 habits, 0–2 hidden traumas) and a placeholder portrait.
## Pass a seed for deterministic results (tests, replays).

const NAMES_PATH: String = "res://data/adventurer_names.json"
const CHARACTERISTICS_PATH: String = "res://data/adventurer_characteristics.json"

## Class weighting: every class has a base chance; each of its attraction
## buildings present in town (at the required tier) adds ATTRACTION_WEIGHT.
const BASE_CLASS_WEIGHT: float = 1.0
const ATTRACTION_WEIGHT: float = 2.0

## Trauma count odds at generation: 0 → 60%, 1 → 30%, 2 → 10%.
const TRAUMA_ODDS: Array[float] = [0.6, 0.3, 0.1]

## Gear quality by level (GDD gear tiers T1–T5).
const GEAR_QUALITY_BY_LEVEL: Array = [
	[1, "common"], [6, "uncommon"], [10, "rare"], [14, "epic"], [17, "legendary"],
]

const PORTRAIT_SHAPE: String = "cylinder"

var rng := RandomNumberGenerator.new()

static var _names_cache: Dictionary = {}
static var _chars_cache: Dictionary = {}

func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()

# ── Public API ────────────────────────────────────────────────────────────────

func generate(present_building_ids: Array = [], level: int = 1, class_id: String = "") -> Adventurer:
	## present_building_ids: BuildingData ids active in town (e.g. ["temple_t2", "smith_t1"]).
	## class_id: force a class; empty = weighted roll.
	if class_id.is_empty():
		class_id = pick_class(present_building_ids)
	var cls := DataRegistry.get_adventurer(class_id) as AdventurerData
	if cls == null:
		push_error("AdventurerGenerator: unknown class '%s'" % class_id)
		return null

	var a := Adventurer.new()
	a.class_id = class_id
	a.level = maxi(1, level)
	_roll_name(a, cls)
	a.rank = AdventurerRanks.rank_for_level(a.level)
	var callings := CallingSystem.new(rng.randi())
	a.calling = callings.roll_calling(cls)
	if AdventurerRanks.is_at_least(a.rank, AdventurerRanks.SUBCLASS_RANK):
		# Arrives already promoted: their subclass was settled elsewhere, still
		# shaped by what this town can support.
		a.subclass = callings.resolve_subclass(a, AdventurerData.line_tiers(present_building_ids))
	_roll_stats(a, cls)
	a.gold = rng.randi_range(cls.starting_gold_min, cls.starting_gold_max) * a.level
	a.gear = _roll_gear(cls, a.level)
	for w in cls.starting_weapon_proficiencies:
		a.weapon_proficiencies[w] = 1  # T1 Initiate
	a.spells = _roll_spells(cls)
	a.traits = _roll_traits()
	a.habits = _roll_habits()
	a.traumas = _roll_traumas()
	a.portrait = {
		"shape": PORTRAIT_SHAPE,
		"color": cls.placeholder_color.to_html(false),
		"label": "%s\n%s" % [a.first_name, cls.display_name],
	}
	return a

func class_weights(present_building_ids: Array) -> Dictionary:
	## class id → weight. Each class keeps a base chance so every class can arrive.
	var lines := AdventurerData.line_tiers(present_building_ids)
	var out: Dictionary = {}
	for cid in DataRegistry.get_all_adventurer_class_ids():
		var cls := DataRegistry.get_adventurer(cid) as AdventurerData
		out[cid] = BASE_CLASS_WEIGHT + ATTRACTION_WEIGHT * cls.count_attractions(lines)
	return out

func pick_class(present_building_ids: Array) -> String:
	var weights := class_weights(present_building_ids)
	var total: float = 0.0
	for w in weights.values():
		total += float(w)
	var roll: float = rng.randf() * total
	var ids: Array = weights.keys()
	ids.sort()  # deterministic order for seeded runs
	for cid in ids:
		roll -= float(weights[cid])
		if roll < 0.0:
			return cid
	return ids[ids.size() - 1]

static func gear_quality_for_level(level: int) -> String:
	var q: String = "common"
	for row in GEAR_QUALITY_BY_LEVEL:
		if level >= int(row[0]):
			q = row[1]
	return q

static func gear_tier_for_level(level: int) -> int:
	var tier: int = 0
	for row in GEAR_QUALITY_BY_LEVEL:
		if level >= int(row[0]):
			tier += 1
	return maxi(1, tier)

static func characteristics() -> Dictionary:
	if _chars_cache.is_empty():
		_chars_cache = _load_json(CHARACTERISTICS_PATH)
	return _chars_cache

static func names() -> Dictionary:
	if _names_cache.is_empty():
		_names_cache = _load_json(NAMES_PATH)
	return _names_cache

# ── Rolls ─────────────────────────────────────────────────────────────────────

func _roll_name(a: Adventurer, cls: AdventurerData) -> void:
	var firsts: Array = names().get("first_names", []).duplicate()
	var lasts: Array = names().get("last_names", []).duplicate()
	firsts.append_array(cls.first_names)
	lasts.append_array(cls.last_names)
	# Class-flavored names get extra weight so each class reads distinctly.
	for i in 2:
		firsts.append_array(cls.first_names)
		lasts.append_array(cls.last_names)
	a.first_name = _pick(firsts)
	a.last_name = _pick(lasts)

func _roll_stats(a: Adventurer, cls: AdventurerData) -> void:
	var scale: float = 1.0 + 0.1 * float(a.level - 1)
	var variance: float = rng.randf_range(0.9, 1.1)
	a.max_hp  = int(round(cls.base_hp * scale * variance))
	a.attack  = int(round(cls.base_attack * scale * rng.randf_range(0.9, 1.1)))
	a.defense = int(round(cls.base_defense * scale * rng.randf_range(0.9, 1.1)))

func _roll_gear(cls: AdventurerData, level: int) -> Array[Dictionary]:
	var quality := gear_quality_for_level(level)
	var tier := gear_tier_for_level(level)
	var out: Array[Dictionary] = []
	var slots: Array = cls.starting_gear.keys()
	slots.sort()
	for slot in slots:
		var base: String = cls.starting_gear[slot]
		out.append({
			"slot": slot,
			"name": "%s %s" % [quality.capitalize(), base],
			"base": base,
			"quality": quality,
			"tier": tier,
		})
	return out

func _roll_spells(cls: AdventurerData) -> Array[String]:
	## GDD: casters start with 2–3 spells; the first pool entry is the signature spell.
	var out: Array[String] = []
	if not cls.is_caster() or cls.starting_spells.is_empty():
		return out
	out.append(cls.starting_spells[0])
	var rest: Array = cls.starting_spells.slice(1)
	_shuffle(rest)
	var count: int = mini(rng.randi_range(2, 3), cls.starting_spells.size())
	for s in rest:
		if out.size() >= count:
			break
		out.append(s)
	return out

func _roll_traits() -> Array[String]:
	## 2–3 traits, always at least one positive and one negative, no conflicting pairs.
	var data := characteristics()
	var pos: Array = data.get("traits_positive", [])
	var neg: Array = data.get("traits_negative", [])
	var count: int = rng.randi_range(2, 3)
	var chosen: Array = []
	_add_compatible(chosen, pos)
	_add_compatible(chosen, neg)
	var pool: Array = pos + neg
	while chosen.size() < count:
		if not _add_compatible(chosen, pool):
			break
	return _ids(chosen)

func _roll_habits() -> Array[String]:
	var data := characteristics()
	var pool: Array = data.get("habits", [])
	var count: int = rng.randi_range(1, 2)
	var chosen: Array = []
	while chosen.size() < count:
		if not _add_compatible(chosen, pool):
			break
	return _ids(chosen)

func _roll_traumas() -> Array[Dictionary]:
	var data := characteristics()
	var pool: Array = []
	for t in data.get("traumas", []):
		if t.get("backstory", false):
			pool.append(t)
	var roll: float = rng.randf()
	var count: int = 0
	var acc: float = 0.0
	for i in TRAUMA_ODDS.size():
		acc += TRAUMA_ODDS[i]
		if roll < acc:
			count = i
			break
	var chosen: Array = []
	while chosen.size() < count:
		if not _add_compatible(chosen, pool):
			break
	var out: Array[Dictionary] = []
	for t in chosen:
		out.append({"id": t["id"], "revealed": false})
	return out

# ── Helpers ───────────────────────────────────────────────────────────────────

func _add_compatible(chosen: Array, pool: Array) -> bool:
	## Adds one random entry from pool that is not chosen yet and does not
	## conflict with anything chosen. Returns false if none fits.
	var candidates: Array = []
	for entry in pool:
		if _compatible(entry, chosen):
			candidates.append(entry)
	if candidates.is_empty():
		return false
	chosen.append(_pick(candidates))
	return true

static func _compatible(entry: Dictionary, chosen: Array) -> bool:
	for c in chosen:
		if c["id"] == entry["id"]:
			return false
		if entry.get("conflicts", []).has(c["id"]) or c.get("conflicts", []).has(entry["id"]):
			return false
	return true

static func _ids(entries: Array) -> Array[String]:
	var out: Array[String] = []
	for e in entries:
		out.append(str(e["id"]))
	return out

func _pick(arr: Array):
	return arr[rng.randi_range(0, arr.size() - 1)]

func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

static func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("AdventurerGenerator: cannot open %s" % path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}
