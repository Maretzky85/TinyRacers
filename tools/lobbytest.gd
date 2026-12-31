extends Node
## lobby.gd without any screen: joining, seats, colours, teams, practice. Prints LOBBYTEST OK or what is wrong.
const OK = 0
const BACK = 1
const UP = 11
const DOWN = 12
const RIGHT = 14
var bad := 0
var said := ""          # what step() answered last
var l := Lobby.new()
func ok(what: String, yes: bool) -> void:
	if yes: return
	bad += 1
	print("WRONG: ", what)
func tap(pad: int, b: int) -> void:
	said = ""
	Players.fake_down = {pad: [b]}
	await turn()
	Players.fake_down = {}
	await turn()
func turn() -> void:
	for k in 3:
		await get_tree().physics_frame
		var a := l.step(1.0 / 60.0)
		if a != "": said = a
func who() -> Array: return l.joined.map(func(j): return j.dev)

func _ready() -> void:
	Players.fake = [0, 1, 2]
	for k in 3: await get_tree().physics_frame   # a new controller's first tick never counts
	l.open("pad0", false, false)
	ok("whoever picked the game is in", who() == ["pad0"] and l.total == 4)
	await tap(1, OK)
	await tap(2, OK)
	ok("the others join", who() == ["pad0", "pad1", "pad2"])
	ok("three colours", l.joined.map(func(j): return j.color) == [0, 1, 2])
	await tap(0, RIGHT)
	ok("a colour that is taken is skipped", l.joined[0].color == 3)
	await tap(0, DOWN)
	await tap(0, RIGHT)
	ok("another car", l.joined[0].model == 1)
	for k in 2: await tap(0, DOWN)
	for k in 2: await tap(0, RIGHT)
	ok("princess", Lobby.STYLES[l.joined[0].style] == "PRINCESS")
	await tap(0, DOWN)
	await tap(0, RIGHT)
	ok("never more than four cars", l.total == 4)
	await tap(1, BACK)
	ok("back leaves", who() == ["pad0", "pad2"] and said == "")
	await tap(1, OK)
	ok("and comes back last", who() == ["pad0", "pad2", "pad1"])
	await tap(0, OK)
	await tap(1, OK)
	ok("one is still choosing", said == "")
	await tap(2, OK)
	ok("everybody is ready", said == "go")
	var r: Array = Players.roster
	ok("seats and one bot", r.map(func(p): return p.dev) == ["pad0", "pad2", "pad1", "bot"])
	ok("the princess has the lucky charm", r[0].princess and r[0].charm and not r[0].classic and not r[1].charm)
	# practice: alone, and afterwards everybody is back, whatever comes next
	l.open("pad1", true, false)
	ok("practice is for one", who() == ["pad1"])
	await tap(0, OK)
	ok("nobody joins practice", who() == ["pad1"])
	await tap(1, OK)
	ok("no bots in practice", said == "go" and Players.roster.size() == 1)
	l.open("pad1", false, false)
	ok("another game right after practice: nobody lost the seat", who() == ["pad0", "pad2", "pad1"] and l.joined[0].model == 1)
	l.open("pad1", true, false)
	l.close()
	ok("back to the menu after practice", who() == ["pad0", "pad2", "pad1"])
	# 2 v 2
	l.open("pad0", false, true)
	for j in l.joined: j.team = 0
	await tap(0, OK)
	await tap(1, OK)
	await tap(2, OK)
	ok("no third one in a team", l.full_t > 0.0 and said == "" and not l.joined[1].ready)
	await tap(2, RIGHT)
	await tap(2, OK)
	ok("two in each team", said == "go" and Players.roster.map(func(p): return p.team) == [0, 1, 0, 1])
	# controllers that go away
	l.open("pad0", false, false)
	Players.fake = [1]
	await turn()
	ok("switched off: the seat is free", who() == ["pad1"])
	Players.fake = [0, 1]
	await turn()
	await tap(0, OK)
	ok("the car is remembered", l.joined[1].dev == "pad0" and l.joined[1].model == 1)
	Players.fake = []
	said = ""
	for k in 2: await turn()
	ok("nobody left", said == "back" and l.joined.is_empty())
	Players.fake = [0]
	await turn()
	l.open("pad0", false, false)
	await tap(0, BACK)
	ok("the last one goes back to the menu", said == "back" and who() == ["pad0"])
	print("LOBBYTEST OK" if bad == 0 else "LOBBYTEST FAILED")
	get_tree().quit()
