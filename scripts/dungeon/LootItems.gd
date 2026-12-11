extends RefCounted
class_name LootItems
## Catalog of dungeon loot items for the first slice (GDD §4 "Dungeon Loot").
## Quality matches the Guild Materials Exchange tax tiers (GDD §6) so the
## Exchange can price and tax these once Guild Hall T2 is in.

const ITEMS: Dictionary = {
	"goblin_trinket": { "name": "Goblin Trinket",   "quality": "common",   "value": 30 },
	"common_weapon":  { "name": "Common Weapon",    "quality": "common",   "value": 400 },
	"herbs":          { "name": "Herbs",            "quality": "common",   "value": 50 },
	"minor_potion":   { "name": "Minor Potion",     "quality": "common",   "value": 250 },
	"spider_silk":    { "name": "Spider Silk",      "quality": "common",   "value": 120 },
	"uncommon_gear":  { "name": "Uncommon Gear",    "quality": "uncommon", "value": 1500 },
	"gemstone":       { "name": "Gemstone",         "quality": "uncommon", "value": 2500 },
	"rare_gear":      { "name": "Rare Gear",        "quality": "rare",     "value": 6000 },
}

static func display_name(item_id: String) -> String:
	return str(ITEMS.get(item_id, {}).get("name", item_id.capitalize()))

static func quality(item_id: String) -> String:
	return str(ITEMS.get(item_id, {}).get("quality", "common"))

static func describe(items: Dictionary) -> String:
	## { item_id: count } → "Herbs ×2, Gemstone"
	var parts: Array[String] = []
	var keys: Array = items.keys()
	keys.sort()
	for id in keys:
		var n: int = int(items[id])
		parts.append(display_name(id) if n == 1 else "%s ×%d" % [display_name(id), n])
	return ", ".join(parts)
