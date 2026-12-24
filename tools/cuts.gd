extends Node2D
## Every track with its shortcuts, whole table. -- outdir [track numbers]
const Tracks = preload("res://games/tracks.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for i in Tracks.count():
		var t: Dictionary = Tracks.get_track(i)
		print(i, " ", t.name, ": ", t.cuts.map(func(c): return "%d+%d saves %d of %d px" % [c.i, c.n, int(c.n * 20 - c.len), c.n * 20]))
	get_tree().quit()
