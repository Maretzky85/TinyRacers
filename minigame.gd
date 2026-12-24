class_name Minigame
extends Node2D
## Base class of every game. main.gd creates it, adds it to the tree, and waits for `finished`.
signal finished(ranking: Array)   # player indexes, best first, all players exactly once
var opts := {}                    # set before add_child
var n := 0                        # number of players
var over := false

func _enter_tree() -> void:
	n = Players.roster.size()

func finish(ranking: Array) -> void:
	if over: return
	over = true
	finished.emit(ranking)

## Outlined text centred on pos (pos = middle of the text).
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col := Color.WHITE, outline := Color(0.08, 0.07, 0.12)) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos + Vector2(-w * 0.5, size * 0.36)
	ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.28), outline)
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
