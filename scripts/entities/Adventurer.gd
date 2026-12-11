extends RefCounted
class_name Adventurer
## A single generated adventurer (issue #26). Plain data object: no scene node yet.
## Built by AdventurerGenerator; owned by AdventurerSpawner. Round-trips through
## to_dict()/from_dict() for save files.

var id: String = ""
var first_name: String = ""
var last_name: String = ""
var class_id: String = ""
var subclass: String = ""
var level: int = 1
var gold: int = 0                          ## Copper
var max_hp: int = 100
var attack: int = 10
var defense: int = 5

var gear: Array[Dictionary] = []           ## [{slot, name, quality, tier}]
var weapon_proficiencies: Dictionary = {}  ## weapon type → proficiency tier (1 = Initiate)
var spells: Array[String] = []

var traits: Array[String] = []             ## Personality trait ids (visible)
var habits: Array[String] = []             ## Habit ids (visible)
var traumas: Array[Dictionary] = []        ## [{id, revealed}] — hidden until triggered in the dungeon

var portrait: Dictionary = {}              ## Placeholder: {shape, color (html), label}
var arrival_day: int = 0
var in_dungeon: bool = false
var chronicle: Array[Dictionary] = []      ## [{day, category, text}]
var inventory: Dictionary = {}             ## Dungeon loot carried: item_id → count (#45)

# ── Queries ───────────────────────────────────────────────────────────────────

func get_full_name() -> String:
	return "%s %s" % [first_name, last_name]

func get_class_data() -> AdventurerData:
	return DataRegistry.get_adventurer(class_id) as AdventurerData

func get_visible_traumas() -> Array[String]:
	var out: Array[String] = []
	for t in traumas:
		if t.get("revealed", false):
			out.append(str(t["id"]))
	return out

func reveal_trauma(trauma_id: String) -> bool:
	## Marks a trauma as known. Returns true if it was hidden before.
	for t in traumas:
		if t["id"] == trauma_id and not t.get("revealed", false):
			t["revealed"] = true
			return true
	return false

func add_loot(items: Dictionary) -> void:
	for item_id in items.keys():
		inventory[item_id] = int(inventory.get(item_id, 0)) + int(items[item_id])

func add_chronicle_entry(day: int, category: String, text: String) -> Dictionary:
	var entry := {"day": day, "category": category, "text": text}
	chronicle.append(entry)
	return entry

# ── Serialization ─────────────────────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {
		"id": id, "first_name": first_name, "last_name": last_name,
		"class_id": class_id, "subclass": subclass, "level": level, "gold": gold,
		"max_hp": max_hp, "attack": attack, "defense": defense,
		"gear": gear.duplicate(true),
		"weapon_proficiencies": weapon_proficiencies.duplicate(),
		"spells": spells.duplicate(),
		"traits": traits.duplicate(), "habits": habits.duplicate(),
		"traumas": traumas.duplicate(true),
		"portrait": portrait.duplicate(),
		"arrival_day": arrival_day, "in_dungeon": in_dungeon,
		"chronicle": chronicle.duplicate(true),
		"inventory": inventory.duplicate(),
	}

static func from_dict(d: Dictionary) -> Adventurer:
	var a := Adventurer.new()
	a.id          = str(d.get("id", ""))
	a.first_name  = str(d.get("first_name", ""))
	a.last_name   = str(d.get("last_name", ""))
	a.class_id    = str(d.get("class_id", ""))
	a.subclass    = str(d.get("subclass", ""))
	a.level       = int(d.get("level", 1))
	a.gold        = int(d.get("gold", 0))
	a.max_hp      = int(d.get("max_hp", 100))
	a.attack      = int(d.get("attack", 10))
	a.defense     = int(d.get("defense", 5))
	for g in d.get("gear", []):
		var item: Dictionary = g.duplicate()
		item["tier"] = int(item.get("tier", 1))  # JSON turns ints into floats
		a.gear.append(item)
	for k in d.get("weapon_proficiencies", {}).keys():
		a.weapon_proficiencies[str(k)] = int(d["weapon_proficiencies"][k])
	for s in d.get("spells", []):
		a.spells.append(str(s))
	for t in d.get("traits", []):
		a.traits.append(str(t))
	for h in d.get("habits", []):
		a.habits.append(str(h))
	for t in d.get("traumas", []):
		a.traumas.append({"id": str(t.get("id", "")), "revealed": bool(t.get("revealed", false))})
	a.portrait    = d.get("portrait", {})
	a.arrival_day = int(d.get("arrival_day", 0))
	a.in_dungeon  = bool(d.get("in_dungeon", false))
	for k in d.get("inventory", {}).keys():
		a.inventory[str(k)] = int(d["inventory"][k])
	for e in d.get("chronicle", []):
		var entry: Dictionary = e.duplicate()
		entry["day"] = int(entry.get("day", 0))
		a.chronicle.append(entry)
	return a
