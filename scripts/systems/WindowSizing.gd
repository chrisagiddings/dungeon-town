extends RefCounted
class_name WindowSizing
## Works out how big the game window should be when it opens, and how small the
## player may make it. Pure functions are static so they can be unit-tested.

const MIN_SIZE: Vector2i = Vector2i(960, 540)
const BASE_SIZE: Vector2i = Vector2i(1280, 720)   ## Matches display/window/size in project.godot
const SCREEN_FRACTION: float = 0.7                ## Share of the usable screen to open at

static func initial_size(usable: Vector2i) -> Vector2i:
	## Largest BASE_SIZE-shaped window within SCREEN_FRACTION of the usable
	## screen, but no smaller than BASE_SIZE unless the screen itself is smaller.
	if usable.x <= 0 or usable.y <= 0:
		return BASE_SIZE
	var base := Vector2(BASE_SIZE)
	var fit: float = minf(usable.x / base.x, usable.y / base.y)
	var scale: float = minf(maxf(fit * SCREEN_FRACTION, 1.0), fit)
	return Vector2i(base * scale)

static func min_size(usable: Vector2i) -> Vector2i:
	if usable.x <= 0 or usable.y <= 0:
		return MIN_SIZE
	return MIN_SIZE.min(usable)

static func apply(window: Window) -> void:
	## Size and centre the window. Does nothing where the game does not own it:
	## headless, inside the editor's Game tab, or already fullscreen/maximized.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	window.min_size = min_size(usable.size)
	if window.mode != Window.MODE_WINDOWED:
		return
	var size := initial_size(usable.size)
	window.size = size
	window.position = usable.position + (usable.size - size) / 2
