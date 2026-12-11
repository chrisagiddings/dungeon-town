extends Resource
class_name AdventurerData
## Resource definition for an adventurer class profile (issue #27).
## One instance per class (Fighter, Paladin, ... Monk) in resources/adventurers/.
## Source of truth: data/adventurer_classes.json → tools/generate_adventurer_classes.py.
##
## Building references (key_needs, attraction_buildings) use building LINE ids:
## the BuildingData id with its "_tN" suffix removed (e.g. "temple" for temple_t2),
## mapped to the minimum tier required.

const MAGIC_TIERS: Array[String] = ["none", "half", "full"]
const WEAPON_ACCESS_TIERS: Array[String] = [
	"martial", "finesse", "monk", "divine_simple", "druidic", "arcane", "simple",
]

@export var id: String = ""
@export var display_name: String = ""
@export var class_label: String = "Fighter"
@export_multiline var description: String = ""

@export_group("Combat Stats")
@export var base_hp: int = 100
@export var base_attack: int = 10
@export var base_defense: int = 5
@export_range(0.0, 1.0) var luck: float = 0.5

@export_group("Progression")
@export var starting_level: int = 1
@export var preferred_dungeon_depth: int = 1

@export_group("Role & Town Needs")
@export var dungeon_roles: Array[String] = []          ## tank, dps, healer, support, scout, control, utility
@export var key_needs: Dictionary = {}                 ## building line → min tier the class needs in town
@export var attraction_buildings: Dictionary = {}      ## building line → min tier that draws this class to town

@export_group("Weapons")
@export_enum("martial", "finesse", "monk", "divine_simple", "druidic", "arcane", "simple") var weapon_access_tier: String = "martial"
@export var weapon_access: Array[String] = []          ## Weapon types usable without the T0 Unfamiliar penalty
@export var subclass_weapon_access: Dictionary = {}    ## subclass → extra weapon types (e.g. War Domain cleric)
@export var starting_weapon_proficiencies: Array[String] = []  ## Weapon types starting at T1 Initiate

@export_group("Magic")
@export_enum("none", "half", "full") var magic_tier: String = "none"
@export var starting_spells: Array[String] = []        ## Pool; first entry is the signature spell every member knows

@export_group("Generation")
@export var subclasses: Array[String] = []
@export var subclass_evolutions: Dictionary = {}       ## subclass → [evolution A, evolution B]; player picks one at S rank
@export var subclass_support: Dictionary = {}          ## subclass → building lines; any one present supports it at B rank (#183)
@export var subclass_fallback: Dictionary = {}         ## subclass → subclass an unsupported calling may settle for
@export var rare_subclasses: Array[String] = []        ## Only reachable through a calling, never as a fallback
@export var starting_gold_min: int = 1000              ## Copper, at level 1
@export var starting_gold_max: int = 2000
@export var starting_gear: Dictionary = {}             ## slot → base item name
@export var first_names: Array[String] = []            ## Class-flavored additions to the shared name pool
@export var last_names: Array[String] = []

@export_group("Economy")
@export var hire_cost: int = 50
@export var daily_wage: int = 20

@export_group("Visuals")
@export var placeholder_color: Color = Color.WHITE
@export var sprite_path: String = ""
@export var portrait_path: String = ""

# ── Helpers ───────────────────────────────────────────────────────────────────

func is_caster() -> bool:
	return magic_tier != "none"

func can_use_weapon(weapon_type: String, subclass: String = "") -> bool:
	if weapon_access.has(weapon_type):
		return true
	var extra: Array = subclass_weapon_access.get(subclass, [])
	return extra.has(weapon_type)

static func building_line(data_id: String) -> String:
	## "temple_t2" → "temple". Ids without a tier suffix are returned unchanged.
	var idx: int = data_id.rfind("_t")
	if idx > 0 and data_id.substr(idx + 2).is_valid_int():
		return data_id.substr(0, idx)
	return data_id

static func building_tier(data_id: String) -> int:
	## "temple_t2" → 2. Ids without a tier suffix count as tier 1.
	var idx: int = data_id.rfind("_t")
	if idx > 0 and data_id.substr(idx + 2).is_valid_int():
		return int(data_id.substr(idx + 2))
	return 1

static func line_tiers(building_ids: Array) -> Dictionary:
	## Collapse a list of building data ids into { line → highest tier present }.
	var out: Dictionary = {}
	for bid in building_ids:
		var line: String = building_line(str(bid))
		out[line] = maxi(int(out.get(line, 0)), building_tier(str(bid)))
	return out

func count_attractions(present_lines: Dictionary) -> int:
	## Number of this class's attraction buildings present at (or above) the required tier.
	var n: int = 0
	for line in attraction_buildings.keys():
		if int(present_lines.get(line, 0)) >= int(attraction_buildings[line]):
			n += 1
	return n

func missing_needs(present_lines: Dictionary) -> Array[String]:
	## Key needs not met by the town, as "line_tN" strings.
	var out: Array[String] = []
	for line in key_needs.keys():
		if int(present_lines.get(line, 0)) < int(key_needs[line]):
			out.append("%s_t%d" % [line, int(key_needs[line])])
	return out

func is_subclass_supported(subclass_name: String, present_lines: Dictionary) -> bool:
	## True when the town has any building that supports this subclass, or the
	## subclass needs none (#183). present_lines comes from line_tiers().
	var lines: Array = subclass_support.get(subclass_name, [])
	if lines.is_empty():
		return true
	for line in lines:
		if int(present_lines.get(line, 0)) > 0:
			return true
	return false

func is_rare_subclass(subclass_name: String) -> bool:
	return rare_subclasses.has(subclass_name)
