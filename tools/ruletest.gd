extends "res://tools/bench.gd"
## The rules that many files rely on, asked directly: what a hit does to a car (racer.gd), the road (road.gd), what kind
## of race it gets (race_plan.gd) and the dash of the small games (arena_car.gd). Prints RULETEST OK or what is wrong.
const Tracks = preload("res://games/tracks.gd")


func _ready() -> void:
	bots(4)
	for id in ["hazards", "visitors", "luck", "bees"]: Opt.values[id] = true
	for id in ["cuts", "crazy", "light"]: Opt.values[id] = false
	await get_tree().process_frame
	_hits()
	_in_a_race()
	_where()
	_foes()
	_road()
	_plan()
	_dash()
	done()

# ---------------------------------------------------------------- hits
## A racer standing on the road of the first track.
func _racer(road: Road) -> Racer:
	var r := Racer.new(0, Car.new(), road)
	add_child(r.car)
	r.reset(100, road.point(100), 0.0)
	return r

func _hits() -> void:
	var road := Road.new(Tracks.get_track(0))
	var plain := _racer(road)
	ok("a car without protection spins", plain.hit(1.0) and plain.car.spin_t > 0.0)
	ok("no second hit while it spins", not plain.hit(1.0))
	ok("lightning slows a car", plain.zap() and plain.zap_t > 0.0)
	for kind in ["star", "giant", "changing places"]:
		var r := _racer(road)
		r.bubble = true
		match kind:
			"star": r.star_t = 1.0
			"giant": r.big_t = 1.0
			_: r.take_off({"k": 200, "lat": 0.0, "v": 0.0})
		ok(kind + ": no spin", not r.hit(1.0) and r.car.spin_t <= 0.0)
		ok(kind + ": no lightning", not r.zap() and r.zap_t <= 0.0)
		ok(kind + ": keeps its bubble", r.bubble)
		ok(kind + ": not for trams and UFOs", not r.fair_game())
	for blow in [func(r: Racer): return r.hit(1.0), func(r: Racer): return r.zap()]:
		var r := _racer(road)
		r.bubble = true
		ok("a bubble stops one hit", not blow.call(r) and not r.bubble and r.car.spin_t <= 0.0 and r.zap_t <= 0.0)
		r.car.immune_t = 0.0
		ok("and only one", blow.call(r))
	var air := _racer(road)
	ok("something on the road touches a car", air.reached(air.car.position, 10.0, 0))
	air.launch(100.0)
	ok("not one in the air", not air.reached(air.car.position, 10.0, 0))
	air.star_t = 1.0
	for k in 70: air.tick(DT)
	ok("a star runs out in the air too", air.star_t == 0.0)

func _protect(r: Racer, how: String) -> void:
	match how:
		"star": r.star_t = 3.0
		"giant": r.big_t = 3.0
		"bubble": r.bubble = true

## The things that hit cars all keep to the rule.
func _in_a_race() -> void:
	for how in ["none", "star", "giant", "bubble"]:
		var safe: bool = how != "none"
		start_race()
		var r := race.racers[race.leader()]
		_protect(r, how)
		var v := r.car.vel.length()
		race.luck.happen("cat")
		ok("cat, protection: " + how, (r.car.vel.length() > v * 0.9) == safe and (r.car.spin_t <= 0.0) == safe)
		start_race()
		r = race.racers[race.leader()]
		_protect(r, how)
		var was := r.car.vel
		var tram: Dictionary = race.haz.crossers[0]
		tram.merge({"st": "run", "t": tram.reach / tram.v, "pos": r.car.position, "hit": [], "spared": []}, true)
		for k in 3: race.haz._cross(tram, 0.0)
		ok("tram, protection: " + how, (r.car.vel == was) == safe)
		start_race()
		r = race.racers[race.leader()]
		_protect(r, how)
		race.presents.effect(race.in_order()[-1], "zap")
		ok("lightning, protection: " + how, (r.zap_t <= 0.0) == safe)
	start_race()
	race.luck.happen("shuffle")
	var f := race.racers[0]
	ok("a shuffle sends cars flying", not f.glide.is_empty())
	race.presents.rockets = [{"pos": f.car.position, "dir": Vector2.RIGHT, "k": f.prog, "owner": 1, "target": 0, "t": 0.0}]
	race.presents.boxes = [{"pos": f.car.position, "t": 0.0, "life": INF}]
	f.item = ""
	race.presents.step(0.0)
	ok("a rocket goes past a car that changes places", race.presents.rockets.size() == 1)
	ok("which picks nothing up", f.item == "")
	for teams in [0, 1]:   # 0 and 2 may be a team
		start_race({"teams": teams})
		var pair := range(4).filter(func(i): return i == 0 or Players.team(i) == Players.team(0))
		var a := race.racers[pair[0]]
		var b := race.racers[pair[1]]
		for r in race.racers: r.car.immune_t = 0.0
		a.big_t = 3.0
		b.prog = a.prog
		b.car.position = a.car.position + Vector2(30, 0)
		race._race(0.0)
		ok("a giant flattens others but not its team mate, teams = %d" % teams, (b.car.spin_t > 0.0) == (teams == 0))
	race.free()
	race = null

# ---------------------------------------------------------------- where a car is, whom it may touch
func _where() -> void:
	var road := Road.new(Tracks.get_track(0))
	for back in ["put back", "changed places"]:
		var r := _racer(road)
		r.drift_t = 0.8
		r.hook_t = 1.0
		r.stuck_t = 1.0
		r.lost_t = 1.0
		r.on_cut = 0
		r.wants_cut = 0
		r.launch(300.0)
		ok("a car in a jump is in play, but not on the road", r.in_play() and not r.grounded())
		if back == "put back":
			r.fall()
			ok("a falling car is not there", not r.present() and r.alt == 0.0)
			r.put_back(200)
		else:
			r.take_off({"k": 200, "lat": 0.0, "v": 300.0})
			ok("changing places: there, but out of reach", r.present() and not r.in_play() and r.alt == 0.0)
			r.touch_down()
		ok(back + ": on the road", r.grounded() and r.prog >= 200 and r.glide.is_empty())
		same(back + ": nothing it was in the middle of goes on", [r.drift_t, r.hook_t, r.stuck_t, r.lost_t, r.on_cut, r.wants_cut, r.valt], [0.0, 0.0, 0.0, 0.0, -1, -1, 0.0])
	var g := _racer(road)
	g.size = 1.6
	g.put_back(200)
	ok("a giant comes back as a giant", g.car.scale.x > 1.5)
	start_race({"luck": 1})
	var first := race.racers[race.leader()]
	first.prog += 25
	first.car.position = race.road.point(first.prog)
	var was := first.prog
	first.send_away(0.05)
	step(5)
	ok("a leader the UFO had is still close to where it was", first.present() and first.prog > was - 20)
	Opt.values.drift = true
	start_race()
	for r in race.racers:
		r.drift_t = 0.8
		r.fall()
	for k in 200:
		step(1)
		for r in race.racers:
			if r.grounded() and r.back_t > 1.0 and r.car.boost_t > 0.0: ok("no turbo from a slide before the fall", false)

func _foes() -> void:
	for teams in [0, 1]:
		var how := ", teams = %d" % teams
		start_race({"teams": teams})
		for i in 4: race.racers[i].prog = 5000 + i * 10   # 3 leads; 0 and 2 are a team, 1 and 3 the other
		same("next one ahead" + how, range(4).map(race.next_foe), [1, 2, 3, -1])
		race.racers[1].fall()
		same("not one that is falling" + how, race.next_foe(0), 3 if teams else 2)
		race.presents.effect(0, "hook")
		same("the hook" + how, race.racers[0].hook_to, 3 if teams else 2)
		race.presents.effect(3, "hook")
		ok("nothing to pull the leader" + how, race.racers[3].hook_t <= 0.0)
		race.racers[0].prog = 5025   # past car 2
		race.presents.effect(0, "zap")
		ok("lightning strikes opponents ahead only" + how, race.racers[3].zap_t > 0.0 and race.racers[2].zap_t <= 0.0)
	Opt.values.luck = true
	start_race({"luck": 1})
	race.luck.next_event = INF
	race.luck.event = ""
	var order: Array = race.in_order()
	race.presents.effect(order[-1], "swap")
	ok("a swap is under way", race.places.busy())
	race.luck.next_event = 0.0
	step(2)
	ok("and an event is announced", race.luck.event != "")
	ok("the swap goes on", race.places.busy())

# ---------------------------------------------------------------- road
func _road() -> void:
	var bridges := 0
	for t in Tracks.count():
		var track := Tracks.get_track(t)
		var road := Road.new(track)
		var nm: String = track.name + ": "
		for k in range(0, road.np, 7):
			var p := road.point(k) + road.across(k) * 40.0
			if absf(road.side(p, k) - 40.0) > 0.1: ok(nm + "side() at %d" % k, false)
			if road.point(k) != road.point(k + road.np * 3): ok(nm + "laps count at %d" % k, false)
			if road.nearest(road.point(k), k - 5, 10, 10) != k: ok(nm + "nearest() at %d" % k, false)
			if road.jump(road.past_jumps(k), 6, 0): ok(nm + "past_jumps() leaves somebody on a jump at %d" % k, false)
		for j in track.jumps:
			ok(nm + "a jump is a jump", road.jump(j.i, 1, 0) and road.jump(j.i + road.np, 1, 0))
			ok(nm + "and over at its end", not road.jump(j.i + int(j.after) + 1, 0, 0) or track.jumps.size() > 1)
		if track.over.is_empty(): continue
		bridges += 1
		ok(nm + "the bridge is a bridge", road.deck(track.over.mid) and road.over(road.point(track.over.mid)) and not road.deck(track.over.under))
	ok("some track has a bridge", bridges > 0)

# ---------------------------------------------------------------- what kind of race
func _plan() -> void:
	var names := {}
	for id in ["reverse", "weather", "night", "hazards", "visitors", "bees", "luck", "crazy"]: Opt.values[id] = true
	var dark := range(Tracks.count()).filter(func(i): return Tracks.theme(i) == "darkroom")
	for k in 400:
		seed(k)
		var p := RacePlan.make({}, 4)
		for w in [p.weather, "night" if p.night else "day", "back" if p.backwards else "forward"]: names[w] = true
		if p.night and p.track in dark: ok("no night in the darkroom", false)
		if RacePlan.make({"night": 1}, 4).track in dark: ok("a surprise track by night is never the darkroom", false)
		var s := RacePlan.make({"trial": 1, "weather": "none", "night": 0}, 1)
		if s.backwards or s.luck or s.hazards or s.visitors or s.bees or s.night or s.weather != "none": ok("practice is just the road", false)
	for w in ["none", "rain", "snow", "night", "day", "back", "forward"]: ok("sometimes there is: " + w, names.has(w))
	ok("NIGHT makes it dark", RacePlan.make({"track": 0, "night": 1}, 4).night and RacePlan.never_dark(0) == "" and RacePlan.never_dark(-1) == "")
	ok("not in the darkroom, and it says why", not RacePlan.make({"track": dark[0], "night": 1}, 4).night and RacePlan.never_dark(dark[0]) != "")
	Opt.values.light = true
	ok("not with lighter graphics, and it says why", not RacePlan.make({"track": 0, "night": 1}, 4).night and RacePlan.never_dark(-1) != "")
	Opt.values.light = false
	ok("two winners need more points", RacePlan.make({"teams": 1, "target": 9}, 4).target == 15 and RacePlan.make({"teams": 1, "target": 9}, 3).target == 9)

# ---------------------------------------------------------------- the dash
func _dash() -> void:
	for g in ["sumo", "bombtag", "balloons", "football"]:
		var numbers: Dictionary = load("res://games/%s.gd" % g).CAR
		var c := ArenaCar.new()
		for k in numbers:
			ok("%s: a car has %s" % [g, k], k in c)
			c.set(k, numbers[k])
		add_child(c)
		c.setup(0, Vector2.ZERO, 0.0)
		c.button(DT, true)
		ok(g + ": the button is a dash", c.dashing() and c.boost_t > 0.0 and c.vel.x >= c.dash_from)
		var dashes := 1
		for k in 600:
			var was := c.wait
			c.button(DT, true)
			if c.wait > was: dashes += 1
		ok("%s: %d dashes in ten seconds" % [g, dashes], absf(dashes - 1 - 10.0 / c.dash_every) <= 1.0)
		c.wait = 0.0
		c.stop_dash()
		c.spin_t = 1.0
		c.button(DT, true)
		ok(g + ": no dash while it spins", not c.dashing())
