extends Node2D
class_name DungeonActorsView
## Draws the party and the current room's mobs inside the cross-section
## (placeholder markers per GDD §15: adventurers bright cyan, Zone 1 mobs olive,
## floor bosses with a yellow outline). Each marker has an HP bar; downed or
## slain combatants are drawn faded.

const ADV_COLOR: Color = Color(0.20, 0.95, 1.00)
const MOB_COLOR: Color = Color(0.50, 0.55, 0.18)
const BOSS_OUTLINE: Color = Color(1.0, 0.92, 0.2)
const ADV_RADIUS: float = 7.0
const MOB_SIZE: float = 12.0
const BOSS_SIZE: float = 22.0

var grid_view: DungeonGridView = null
var floor_index: int = 0  ## Which floor (0-based) the run is on

var _party: Array = []
var _mobs: Array = []
var _room_index: int = -1

func _ready() -> void:
	EventBus.dungeon_party_updated.connect(_on_party_updated)

func get_room_index() -> int:
	return _room_index

func _on_party_updated(party: Array, mobs: Array, room_index: int) -> void:
	_party = party
	_mobs = mobs
	_room_index = room_index
	queue_redraw()

func _draw() -> void:
	if grid_view == null or _room_index < 0:
		return
	var rect: Rect2 = grid_view.get_room_rect(floor_index, _room_index)
	var ground: float = rect.end.y - 10.0
	# Party on the left of the room, mobs on the right
	for i in range(_party.size()):
		var a: Dictionary = _party[i]
		var pos := Vector2(rect.position.x + 14.0 + i * 16.0, ground - ADV_RADIUS)
		var col := ADV_COLOR if CombatSimulator.is_alive(a) else ADV_COLOR.darkened(0.6)
		draw_circle(pos, ADV_RADIUS, col)
		_draw_hp_bar(pos + Vector2(-8, -ADV_RADIUS - 6), 16.0, a)
	var x: float = rect.end.x - 14.0
	for m in _mobs:
		var boss: bool = str(m.get("rank", "")) == "floor_boss"
		var size: float = BOSS_SIZE if boss else MOB_SIZE
		var r := Rect2(Vector2(x - size, ground - size), Vector2(size, size))
		var col := MOB_COLOR if CombatSimulator.is_alive(m) else Color(MOB_COLOR, 0.25)
		draw_rect(r, col)
		if boss:
			draw_rect(r, BOSS_OUTLINE, false, 2.0)
		if CombatSimulator.is_alive(m):
			_draw_hp_bar(r.position + Vector2(0, -6), size, m)
		x -= size + 6.0

func _draw_hp_bar(pos: Vector2, width: float, c: Dictionary) -> void:
	var ratio: float = clampf(CombatSimulator.hp_ratio(c), 0.0, 1.0)
	draw_rect(Rect2(pos, Vector2(width, 3)), Color(0, 0, 0, 0.7))
	var col := Color(0.3, 1.0, 0.3) if ratio > 0.5 else (Color(1.0, 0.8, 0.2) if ratio > 0.25 else Color(1.0, 0.25, 0.2))
	draw_rect(Rect2(pos, Vector2(width * ratio, 3)), col)
