extends Node2D
## A whole track, painted: table, road, scenery, shortcuts, jumps, sliding planks, bridge. Set `track` (a finished one
## from tracks.gd) before add_child. Cars belong at z_index 3, between the holes and the bridge.
const TrackArt = preload("res://games/track_art.gd")
const Nature = preload("res://games/nature.gd")
const Features = preload("res://games/features.gd")
const Shortcuts = preload("res://games/shortcuts.gd")
var track: Dictionary
var clock := Callable()        # gives the time that moves the sliding planks; without it they lie still
var still: Node2D              # everything that never changes and lies below the cars, see tiles.gd

func _ready() -> void:
	still = Node2D.new()
	add_child(still)
	var art := TrackArt.new()
	art.track = track
	still.add_child(art)
	if Nature.wanted(track):
		var nat := Nature.new()
		nat.track = track
		still.add_child(nat)
		# It paints the trees too. All of them look alike now, so none stops a car.
		track.obstacles = track.obstacles.filter(func(o): return o.kind != "tree")
	_once(Shortcuts.draw, 0, still)
	_once(Features.draw_jumps, 0, still)
	if clock.is_valid(): Painter.make(self, func(ci): Features.draw_sliding(ci, track, clock.call()), 1)
	else: _once(Features.draw_sliding.bind(0.0), 1, self)
	_once(Features.draw_deck_shadow, 2, self)
	_once(Features.draw_deck, 4, self)

## A layer that is drawn a single time.
func _once(f: Callable, z: int, to: Node) -> void:
	var l := Node2D.new()
	l.z_index = z
	l.draw.connect(func(): f.call(l, track))
	to.add_child(l)
