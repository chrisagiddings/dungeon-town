extends RefCounted
class_name CallingSystem
## Callings, the B-rank subclass unlock and Higher Callings (issue #183).
##
## - Every adventurer arrives with a hidden calling: the subclass they lean
##   toward. It shows as "Aspiring <subclass>" from C rank.
## - At B rank the calling usually becomes their subclass. If the town has no
##   building that supports it, they may settle for the class's fallback
##   (an aspiring Samurai in a town with no Dojo becomes a Weapon Master).
##   Rare subclasses (Otherworlder) only ever come from a calling.
## - Higher Callings are rare second callings earned through hardship.
##
## Rank promotion itself (quests, bosses, the guild trial) belongs to #32; it
## calls set_rank(). The dungeon and party systems call the record_* hooks.
## Pass a seed for deterministic results.

const HIGHER_CALLINGS_PATH: String = "res://data/higher_callings.json"

## Weight of a rare subclass when rolling a calling (others weigh 1.0).
const RARE_CALLING_WEIGHT: float = 0.1
## Chance an adventurer with an unsupported calling settles for the fallback.
const SETTLE_CHANCE: float = 0.7
## Fallbacks can chain (Samurai → Weapon Master → Champion); cap the walk.
const MAX_FALLBACK_STEPS: int = 4

const FEAR_QUEST_KIND: String = "fears_reckoning"

var rng := RandomNumberGenerator.new()

static var _data_cache: Dictionary = {}

func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()

static func data() -> Dictionary:
	if _data_cache.is_empty():
		var f := FileAccess.open(HIGHER_CALLINGS_PATH, FileAccess.READ)
		if f == null:
			push_error("CallingSystem: cannot open %s" % HIGHER_CALLINGS_PATH)
			return {}
		var parsed = JSON.parse_string(f.get_as_text())
		_data_cache = parsed if parsed is Dictionary else {}
	return _data_cache

static func higher_calling_def(calling_id: String) -> Dictionary:
	for h in data().get("higher_callings", []):
		if h.get("id", "") == calling_id:
			return h
	return {}

static func fear_settings() -> Dictionary:
	return data().get("fear", {})

# ── Callings and subclasses ───────────────────────────────────────────────────

func roll_calling(cls: AdventurerData) -> String:
	if cls == null or cls.subclasses.is_empty():
		return ""
	var total: float = 0.0
	for s in cls.subclasses:
		total += _calling_weight(cls, s)
	var roll: float = rng.randf() * total
	for s in cls.subclasses:
		roll -= _calling_weight(cls, s)
		if roll < 0.0:
			return s
	return cls.subclasses[cls.subclasses.size() - 1]

func resolve_subclass(adv: Adventurer, present_lines: Dictionary) -> String:
	## The subclass this adventurer takes at B rank, given the town's buildings
	## (present_lines from AdventurerData.line_tiers()).
	var cls := adv.get_class_data()
	if cls == null:
		return adv.calling
	var choice: String = adv.calling if not adv.calling.is_empty() else roll_calling(cls)
	if cls.is_rare_subclass(choice) or cls.is_subclass_supported(choice, present_lines):
		return choice
	if rng.randf() >= SETTLE_CHANCE:
		return choice  # Stubborn: holds to the calling without town support.
	var current: String = choice
	for i in MAX_FALLBACK_STEPS:
		var next: String = str(cls.subclass_fallback.get(current, ""))
		if next.is_empty() or cls.is_rare_subclass(next):
			break
		current = next
		if cls.is_subclass_supported(current, present_lines):
			break
	return current

func set_rank(adv: Adventurer, new_rank: String, present_lines: Dictionary, day: int) -> Array[Dictionary]:
	## Applies a rank change. Reveals the calling on reaching C and chooses the
	## subclass on reaching B. Returns the Chronicle entries it added.
	var entries: Array[Dictionary] = []
	if not AdventurerRanks.is_valid(new_rank):
		push_error("CallingSystem: unknown rank '%s'" % new_rank)
		return entries
	var was_revealed := adv.is_calling_revealed()
	adv.rank = new_rank
	if adv.calling.is_empty():
		adv.calling = roll_calling(adv.get_class_data())
	if not was_revealed and adv.is_calling_revealed():
		entries.append(_log(adv, day, "calling",
			"Revealed a calling: Aspiring %s." % adv.calling))
		EventBus.adventurer_calling_revealed.emit(adv.id, adv.calling)
	if adv.subclass.is_empty() and AdventurerRanks.is_at_least(new_rank, AdventurerRanks.SUBCLASS_RANK):
		adv.subclass = resolve_subclass(adv, present_lines)
		var text: String
		if adv.subclass == adv.calling:
			text = "Answered their calling and became a %s." % adv.subclass
		else:
			text = "Set aside the calling of %s and became a %s." % [adv.calling, adv.subclass]
		entries.append(_log(adv, day, "subclass", text))
		EventBus.adventurer_subclass_chosen.emit(adv.id, adv.subclass)
	return entries

# ── Higher Calling hooks ──────────────────────────────────────────────────────

func record_party_member_lost(adv: Adventurer, day: int) -> bool:
	## Returns true if this loss granted Last One Standing.
	adv.party_losses += 1
	var def := higher_calling_def("last_one_standing")
	if adv.party_losses < int(def.get("threshold", 3)):
		return false
	return _try_grant(adv, "last_one_standing", {}, day)

func record_near_death(adv: Adventurer, enemy_type: String, day: int) -> Dictionary:
	## Near death against one enemy type: a permanent fear trauma plus a calling
	## quest to face that enemy again. Returns the quest (existing or new).
	var existing := get_fear_quest(adv, enemy_type)
	if not existing.is_empty():
		return existing
	if _has_overcome(adv, enemy_type):
		return {}
	var fear := fear_settings()
	adv.traumas.append({
		"id": "fear_of_%s" % enemy_type, "revealed": true,
		"enemy_type": enemy_type, "modifier": float(fear.get("trauma_modifier", -0.25)),
	})
	var quest := {
		"kind": FEAR_QUEST_KIND, "enemy_type": enemy_type,
		"wins": 0, "needed": int(fear.get("wins_needed", 5)), "status": "active",
	}
	adv.calling_quests.append(quest)
	_log(adv, day, "trauma",
		"Nearly died to %s and now fears them. Facing them again could break the fear." % enemy_type)
	return quest

func record_fight_vs(adv: Adventurer, enemy_type: String, won: bool, day: int) -> void:
	## Progresses a Fear's Reckoning quest. A win counts toward overcoming the
	## fear; a loss deepens the trauma and resets the count.
	var quest := get_fear_quest(adv, enemy_type)
	if quest.is_empty():
		return
	if won:
		quest["wins"] = int(quest["wins"]) + 1
		if int(quest["wins"]) >= int(quest["needed"]):
			quest["status"] = "completed"
			var trauma := _fear_trauma(adv, enemy_type)
			if not trauma.is_empty():
				adv.traumas.erase(trauma)
			_try_grant(adv, "fears_reckoning", {"enemy_type": enemy_type}, day)
		return
	var fear := fear_settings()
	var trauma := _fear_trauma(adv, enemy_type)
	if not trauma.is_empty():
		trauma["modifier"] = maxf(
			float(trauma["modifier"]) + float(fear.get("deepen_step", -0.10)),
			float(fear.get("max_penalty", -0.50)))
	quest["wins"] = 0
	_log(adv, day, "trauma", "Faltered against %s again; the fear runs deeper." % enemy_type)

func record_curse_survived(adv: Adventurer, curse_type: String, days_cursed: int, day: int) -> bool:
	var def := higher_calling_def("curse_eater")
	if days_cursed < int(def.get("threshold", 30)):
		return false
	return _try_grant(adv, "curse_eater", {"curse_type": curse_type}, day)

func record_ultimatum_carried(adv: Adventurer, day: int) -> bool:
	return _try_grant(adv, "unbreakable_will", {}, day)

func record_outranked_old_party(adv: Adventurer, party_id: String, day: int) -> bool:
	return _try_grant(adv, "spite_forged", {"party_id": party_id}, day)

# ── Queries ───────────────────────────────────────────────────────────────────

static func get_fear_quest(adv: Adventurer, enemy_type: String) -> Dictionary:
	for q in adv.calling_quests:
		if q.get("kind", "") == FEAR_QUEST_KIND and q.get("enemy_type", "") == enemy_type \
				and q.get("status", "") == "active":
			return q
	return {}

static func enemy_modifier(adv: Adventurer, enemy_type: String) -> float:
	## Combined fear penalty or Fear's Reckoning bonus against an enemy type,
	## e.g. -0.25 or +0.20. For the combat systems to apply.
	var total: float = 0.0
	var t := _fear_trauma(adv, enemy_type)
	if not t.is_empty():
		total += float(t.get("modifier", 0.0))
	for h in adv.higher_callings:
		if h.get("id", "") == "fears_reckoning" and h.get("context", {}).get("enemy_type", "") == enemy_type:
			total += float(higher_calling_def("fears_reckoning").get("effect", {}).get("bonus_vs_enemy_type", 0.0))
	return total

static func is_trauma_blocked(adv: Adventurer, trauma_id: String) -> bool:
	## A Higher Calling can stop a trauma from taking hold (Last One Standing
	## blocks Survivor's Guilt).
	for h in adv.higher_callings:
		var effect: Dictionary = higher_calling_def(str(h.get("id", ""))).get("effect", {})
		if effect.get("blocks_trauma", "") == trauma_id:
			return true
	return false

# ── Internal ──────────────────────────────────────────────────────────────────

func _calling_weight(cls: AdventurerData, subclass_name: String) -> float:
	return RARE_CALLING_WEIGHT if cls.is_rare_subclass(subclass_name) else 1.0

func _try_grant(adv: Adventurer, calling_id: String, context: Dictionary, day: int) -> bool:
	## Rolls the Higher Calling's chance; never grants the same one twice for the
	## same context.
	var def := higher_calling_def(calling_id)
	if def.is_empty():
		return false
	for h in adv.higher_callings:
		if h.get("id", "") == calling_id and h.get("context", {}) == context:
			return false
	if rng.randf() >= float(def.get("chance", 0.0)):
		return false
	adv.higher_callings.append({"id": calling_id, "day": day, "context": context.duplicate()})
	var calling_name: String = str(def.get("name", calling_id))
	_log(adv, day, "higher_calling", "Found a Higher Calling: %s." % calling_name)
	EventBus.higher_calling_gained.emit(adv.id, calling_id)
	EventBus.toast_requested.emit("%s found a Higher Calling: %s." % [adv.get_full_name(), calling_name], "adventurer")
	return true

func _log(adv: Adventurer, day: int, category: String, text: String) -> Dictionary:
	var entry := adv.add_chronicle_entry(day, category, text)
	EventBus.chronicle_entry_added.emit(adv.id, entry)
	return entry

static func _fear_trauma(adv: Adventurer, enemy_type: String) -> Dictionary:
	for t in adv.traumas:
		if t.get("enemy_type", "") == enemy_type:
			return t
	return {}

static func _has_overcome(adv: Adventurer, enemy_type: String) -> bool:
	for q in adv.calling_quests:
		if q.get("kind", "") == FEAR_QUEST_KIND and q.get("enemy_type", "") == enemy_type \
				and q.get("status", "") == "completed":
			return true
	return false
