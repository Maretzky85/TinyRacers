extends Node
## Controllers that vanish and come back, in the lobby and in a race. Prints PADTEST OK or what is wrong.
var bad := 0
func ok(what: String, yes: bool) -> void:
	if yes: return
	bad += 1
	print("WRONG: ", what)
func frames(k: int) -> void:
	for i in k: await get_tree().physics_frame
func _ready() -> void:
	Players.fake = [0, 1, 2]
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(5)
	m.chooser = "pad0"
	m._enter_lobby("sumo")
	if m.state == "setup": m._go("lobby")
	m._join("pad1")
	m._join("pad2")
	m.joined[1].model = 5
	await frames(20)
	ok("three players", m.joined.size() == 3)
	Players.fake = [0, 2]
	await frames(3)
	ok("place is free again", m.joined.size() == 2)
	Players.fake = [0, 1, 2]
	await frames(3)
	m._join("pad1")
	ok("car remembered", m.joined[2].model == 5)
	for j in m.joined: j.ready = true
	await frames(3)
	ok("game runs", m.state == "play")
	var r: Array = Players.roster
	Players.fake = [0, 1]
	await frames(3)
	ok("bot takes over", r[1].dev == "bot" and r[1].has("lost"))
	Players.fake = [0, 1, 2]
	await frames(3)
	ok("same controller is back", r[1].dev == "pad2" and not r[1].has("lost"))
	Players.fake = [0, 1]
	await frames(3)
	Players.fake = [0, 1, 7]
	await frames(3)
	ok("new number takes over", r[1].dev == "pad7")
	Players.fake = []
	await frames(3)
	ok("all gone, all bots", r.all(func(q): return q.dev == "bot"))
	m._to_menu()
	m._enter_lobby("sumo")
	if m.state == "setup": m._go("lobby")
	await frames(20)
	ok("nobody left: out of the lobby", m.state != "lobby" and m.joined.is_empty())
	print("PADTEST OK" if bad == 0 else "PADTEST FAILED")
	get_tree().quit()
