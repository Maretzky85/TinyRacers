extends "res://tools/bench.gd"
## The four games on one screen, from the 3-2-1 to the winner, played by bots as fast as they can. Prints FRAMETEST OK
## or what is wrong.
const GAMES = ["sumo", "bombtag", "football", "balloons"]

## Plays to the end: {rank, time, banner (seconds), who (is on it), states}
func play(id: String, o := {}) -> Dictionary:
	var g := start_game(id, o)
	var r := {"rank": [], "time": 0.0, "banner": 0.0, "who": -1, "states": [g.state], "title": g.title, "how": g.how, "goals": g.get("goals")}
	g.finished.connect(func(q): r.rank = q)
	while not g.over and r.time < 400.0:
		g._physics_process(DT)
		r.time += DT
		if g.state != r.states[-1]: r.states.append(g.state)
		r.banner = r.banner + DT if g.state == "end" else 0.0
		if g.state == "end": r.who = g._won.who
	g.free()
	return r

func _ready() -> void:
	await get_tree().process_frame
	for id: String in GAMES:
		for teams in ([0] if id == "bombtag" else [0, 1]):
			bots(4)
			seed(5)
			var r := play(id, {"teams": teams})
			var nm := "%s, teams = %d: " % [id, teams]
			ok(nm + "has a name and a rule", r.title != "" and r.how != "")
			same(nm + "starts with 3-2-1, then GO", r.states.slice(0, 2), ["count", "play"])
			ok(nm + "shows for %.1f s who has won" % r.banner, r.banner > 1.4)
			same(nm + "and that is the winner", r.who, r.rank[0])
			if teams: same(nm + "winners first", Players.team(r.rank[0]), Players.team(r.rank[1]))
		for k in [2, 3]:
			bots(k)
			seed(6)
			var r := play(id, {"teams": 0})
			var all: Array = r.rank.duplicate()
			all.sort()
			same("%s with %d: everybody once" % [id, k], all, range(k))
		if id in ["bombtag", "balloons", "football"]:   # sumo counts rounds
			bots(4)
			ok(id + " is shorter in a mix", _length(id, {"short": 1}) < _length(id, {}) - 9.0)
	bots(4)
	var s := start_game("sumo", {"best": 7, "short": 1})
	same("sumo is shorter in a mix", s.get("rounds"), 3)
	s.free()
	_charm()
	done()

func _length(id: String, o: Dictionary) -> float:
	var g := start_game(id, o)
	var l: float = g.get("left")
	g.free()
	return l

func _charm() -> void:
	# football: the same slightly bad shot from the same place
	var off := {}
	for how in ["none", "charm", "princess"]:
		bots(4, {} if how == "none" else {how: true})
		seed(1)
		var g := start_game("football", {"teams": 1, "presents": 0})
		g.state = "play"
		var c: Car = g.cars[0]
		c.position = Vector2(700, 585)
		g.ball = c.position + Vector2(60, 25)
		c.vel = Vector2(450, 0)
		for i in [1, 2, 3]: g.cars[i].position = Vector2(300, 200 + 300 * (i - 1))
		g._move_ball(DT)
		off[how] = absf(g.bv.angle_to(g._own_goal(1) - g.ball))
		g.free()
	ok("the Lucky Charm helps to aim: %s" % off, off.none > off.charm + 0.03 and off.charm > off.princess)
	# bomb tag: whoever has passed the bomb is left alone for a while
	var left := {}
	for charm in [false, true]:
		bots(4, {"charm": charm})
		var g := start_game("bombtag")
		g.state = "play"
		g._start_fuse()
		g.holder = 0
		g._try_pass(0, 1, Vector2.RIGHT)
		ok("the bomb is passed on", g.holder == 1)
		g.from_t = 0.0
		g._try_pass(1, 0, Vector2.RIGHT)
		left[charm] = g.holder
		g.free()
	same("the Lucky Charm: the bomb does not come straight back", left, {false: 0, true: 1})
