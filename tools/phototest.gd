extends Node
## Finished tracks, their pictures and the menu's photos. Nothing is seen here, but everything is drawn.
## Prints PHOTOTEST OK or what is wrong.
const Tracks = preload("res://games/tracks.gd")
const Features = preload("res://games/features.gd")
var bad := 0
func ok(what: String, yes: bool) -> void:
	if yes: return
	bad += 1
	print("WRONG: ", what)

func apart(a: int, b: int, m: int) -> int:
	var d := absi(posmod(a, m) - posmod(b, m))
	return mini(d, m - d)

func _ready() -> void:
	var with := 0
	for i in Tracks.count():
		Opt.values.cuts = true
		var t := Tracks.get_track(i)
		var m: int = t.pts.size()
		if not t.cuts.is_empty(): with += 1
		ok(t.name + " has jumps", not t.jumps.is_empty())
		for j in t.jumps:
			ok(t.name + ": no present on a jump", t.items.all(func(k): return apart(j.i, k, m) > 8))
			for c in t.cuts: ok(t.name + ": no jump where a shortcut begins or ends", apart(j.i + 6, c.i, m) > 20 and apart(j.i + 6, c.i + c.n, m) > 20)
		ok(t.name + ": worked out beside the game it is the same", var_to_str(Tracks.later(i).call()) == var_to_str(t))
		t.jumps.clear()
		ok(t.name + ": everybody gets a copy", not Tracks.get_track(i).jumps.is_empty())
		Opt.values.cuts = false
		ok(t.name + ": SHORTCUTS off", Tracks.get_track(i).cuts.is_empty())
		Opt.values.cuts = true
		ok(t.name + ": SHORTCUTS on again", Tracks.get_track(i).cuts.size() == t.cuts.size())
	ok("some tracks have shortcuts", with > 5)
	ok("same name, other file: other track", Tracks._key({"name": "MY A", "file": "1"}, true) != Tracks._key({"name": "MY A", "file": "2"}, true))
	await menu()
	print("PHOTOTEST OK" if bad == 0 else "PHOTOTEST FAILED")
	get_tree().quit()

## All photos and all track pictures, as in the menu.
func menu() -> void:
	var art = load("res://menu_art.gd").new()
	art.real = true
	add_child(art)
	var layer := Node2D.new()
	add_child(layer)
	var drawn := [0]
	var ids: Array = ["racers", "mix"] + art.ARENAS
	layer.draw.connect(func():
		for id in ids:
			art.photo(layer, id, Vector2.ZERO, 0, true, 1.3)
			drawn[0] += 1)
	for id in art.ARENAS:   # each of them really paints something, to the end
		var l := Node2D.new()
		l.draw.connect(func():
			art.games[id].draw_photo(l)
			art.games[id].draw_toys(l, Transform2D(), 0.7)
			drawn[0] += 1)
		add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	ok("all photos drawn to the end", drawn[0] == ids.size() + art.ARENAS.size())
	for i in Tracks.count():
		for k in 600:
			if art.track(i) != null: break
			await get_tree().process_frame
		ok(Tracks.names()[i] + " has a picture", art.track(i) != null)
	await get_tree().process_frame
	await get_tree().process_frame
