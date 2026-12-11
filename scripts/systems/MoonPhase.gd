extends RefCounted
class_name MoonPhase
## 28-day moon cycle from GDD §10. Pure helper: derives the phase from a day number.
## Lunar mob modifiers are not applied yet; this only drives the HUD indicator.

const CYCLE_DAYS: int = 28

enum Phase {
	NEW_MOON, WAXING_CRESCENT, FIRST_QUARTER, WAXING_GIBBOUS,
	FULL_MOON, WANING_GIBBOUS, LAST_QUARTER, WANING_CRESCENT,
}

const PHASE_NAMES: Dictionary = {
	Phase.NEW_MOON:        "New Moon",
	Phase.WAXING_CRESCENT: "Waxing Crescent",
	Phase.FIRST_QUARTER:   "First Quarter",
	Phase.WAXING_GIBBOUS:  "Waxing Gibbous",
	Phase.FULL_MOON:       "Full Moon",
	Phase.WANING_GIBBOUS:  "Waning Gibbous",
	Phase.LAST_QUARTER:    "Last Quarter",
	Phase.WANING_CRESCENT: "Waning Crescent",
}

const PHASE_ICONS: Dictionary = {
	Phase.NEW_MOON:        "🌑",
	Phase.WAXING_CRESCENT: "🌒",
	Phase.FIRST_QUARTER:   "🌓",
	Phase.WAXING_GIBBOUS:  "🌔",
	Phase.FULL_MOON:       "🌕",
	Phase.WANING_GIBBOUS:  "🌖",
	Phase.LAST_QUARTER:    "🌗",
	Phase.WANING_CRESCENT: "🌘",
}

const FULL_MOON_DAY: int = 14

static func cycle_day(day: int) -> int:
	## 1..28 position in the cycle. Day 1 of the game is a new moon.
	return posmod(day - 1, CYCLE_DAYS) + 1

static func phase_for_day(day: int) -> int:
	var d: int = cycle_day(day)
	if d == 1 or d == 28:
		return Phase.NEW_MOON
	if d <= 6:
		return Phase.WAXING_CRESCENT
	if d == 7:
		return Phase.FIRST_QUARTER
	if d <= 13:
		return Phase.WAXING_GIBBOUS
	if d == 14:
		return Phase.FULL_MOON
	if d <= 20:
		return Phase.WANING_GIBBOUS
	if d == 21:
		return Phase.LAST_QUARTER
	return Phase.WANING_CRESCENT

static func phase_name(phase: int) -> String:
	return str(PHASE_NAMES.get(phase, "?"))

static func phase_icon(phase: int) -> String:
	return str(PHASE_ICONS.get(phase, "?"))

static func days_until_full(day: int) -> int:
	## 0 on the full-moon day itself.
	return posmod(FULL_MOON_DAY - cycle_day(day), CYCLE_DAYS)

static func describe(day: int) -> String:
	var p: int = phase_for_day(day)
	var until: int = days_until_full(day)
	var tail: String = "full moon tonight" if until == 0 else "%d day%s to full moon" % [until, "" if until == 1 else "s"]
	return "%s %s · %s" % [phase_icon(p), phase_name(p), tail]
