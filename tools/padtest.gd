extends "res://tools/bench.gd"
## Controllers that vanish and come back, in the lobby and in a race. Prints PADTEST OK or what is wrong.
func tap(pad: int, b: int) -> void:
	Players.fake_down = {pad: [b]}
	await frames(4)
	Players.fake_down = {}
	await frames(4)
func _ready() -> void:
	Players.fake = [0, 1, 2]
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(5)
	m.chooser = "pad0"
	m.enter_lobby("sumo")
	if m.state == "setup": m.go("lobby")
	m.lobby.join("pad1")
	m.lobby.join("pad2")
	m.lobby.joined[1].model = 5
	await frames(20)
	ok("three players", m.lobby.joined.size() == 3)
	Players.fake = [0, 2]
	await frames(3)
	ok("place is free again", m.lobby.joined.size() == 2)
	Players.fake = [0, 1, 2]
	await frames(3)
	m.lobby.join("pad1")
	ok("car remembered", m.lobby.joined[2].model == 5)
	for j in m.lobby.joined: j.ready = true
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
	m.to_menu()
	m.enter_lobby("sumo")
	if m.state == "setup": m.go("lobby")
	await frames(20)
	ok("nobody left: out of the lobby", m.state != "lobby" and m.lobby.joined.is_empty())
	# buttons: every pad its own
	Players.fake = [0, 1]
	await frames(3)
	m.to_menu()
	m.screens.menu.sel = m.screens.menu.entries.find("pads")
	await frames(20)
	await tap(0, 0)
	ok("screen opens", m.state == "pads")
	await frames(25)
	await tap(0, 14)   # first line: swap
	ok("swapped", Players.keys.pad0.ok == 1 and Players.keys.pad0.back == 0)
	ok("the other pad is untouched", Players.keys.pad1.ok == 0)
	await tap(1, 12)
	await tap(1, 14)   # second line: new OK button
	await tap(1, 3)
	ok("own button", Players.keys.pad1.ok == 3 and m.state == "pads")
	await tap(1, 14)
	await tap(1, 1)    # a button that was in use: they change places
	ok("no button twice", Players.keys.pad1.ok == 1 and Players.keys.pad1.back == 3)
	ok("saved apart", Opt.pads.size() == 2)
	await tap(1, 3)
	ok("only the first player closes it", m.state == "pads")
	Players.fake = [1]
	await frames(3)
	Players.fake = [0, 1]
	await frames(3)
	ok("remembered after switching off", Players.keys.pad0.ok == 1 and Players.keys.pad1.ok == 1)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	m.chooser = "pad0"
	await tap(0, 0)
	ok("swapped back button closes", m.state == "menu")
	m.screens.menu.sel = 0
	await frames(20)
	await tap(0, 1)
	ok("swapped OK button works", m.state == "race")
	# a new track is raced as the cars were chosen: without teams, whatever single races are set to
	m.to_menu()
	m.lobby.joined = []
	Opt.setup["racers.teams"] = 1
	m.chooser = "pad0"
	m.enter_lobby("build")
	m.lobby.join("pad1")
	m.lobby._fill()
	m.start("build")
	var b = m.builder
	ok("the first player builds", b.humans[b.pen] == 0)
	Players.fake = [1]
	await frames(3)
	ok("controller gone: the next one gets the wheel", b.humans[b.pen] == 1)
	Players.fake = [0, 1]
	await frames(3)
	m._track_built("somewhere")
	ok("a new track: no teams", m.state == "play" and not m.game.plan.teams and not m.series.teams)
	done()
