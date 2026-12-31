extends Node
## Prints every track with its shortcuts and what they save.
const Tracks = preload("res://games/tracks.gd")
func _ready() -> void:
	for i in Tracks.count():
		var t: Dictionary = Tracks.get_track(i)
		print(i, " ", t.name, ": ", t.cuts.map(func(c): return "%d+%d saves %d of %d px" % [c.i, c.n, int(c.n * 20 - c.len), c.n * 20]))
	get_tree().quit()
