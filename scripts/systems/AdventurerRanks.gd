extends RefCounted
class_name AdventurerRanks
## The F to Legendary guild rank ladder (design doc, Dec 11) with the minimum
## level for each rank. Issue #32 adds the quest, boss and zone requirements and
## the guild trial; until then a rank is derived from level alone.

const RANKS: Array[String] = ["F", "E", "D", "C", "B", "A", "A+", "S", "SS", "SSS", "Legendary"]
const MIN_LEVEL: Dictionary = {
	"F": 1, "E": 3, "D": 6, "C": 10, "B": 20, "A": 35, "A+": 45,
	"S": 55, "SS": 70, "SSS": 85, "Legendary": 100,
}

## Rank where an adventurer's calling becomes visible ("Aspiring Samurai").
const CALLING_REVEAL_RANK: String = "C"
## Rank where an adventurer takes their subclass.
const SUBCLASS_RANK: String = "B"

static func index_of(rank: String) -> int:
	return RANKS.find(rank)

static func is_valid(rank: String) -> bool:
	return RANKS.has(rank)

static func is_at_least(rank: String, threshold: String) -> bool:
	return index_of(rank) >= index_of(threshold)

static func rank_for_level(level: int) -> String:
	## Highest rank whose minimum level is met. Placeholder until #32.
	var out: String = RANKS[0]
	for r in RANKS:
		if level >= int(MIN_LEVEL[r]):
			out = r
	return out
