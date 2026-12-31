extends Minigame
## Micro Machines rules: shared camera. Falling off the screen costs a heart and you drop back in with the pack;
## no hearts left = out until the next round. Last car standing takes the round.
## opts: track (index into Tracks.names(), -1 = random), target (points to win), rounds (>0: stop after that many rounds)
const Tracks = preload("res://games/tracks.gd")
const TrackArt = preload("res://games/track_art.gd")
const Nature = preload("res://games/nature.gd")
const Night = preload("res://games/night.gd")
const Weather = preload("res://games/weather.gd")
const Visitors = preload("res://games/visitors.gd")
var guests = null
const Shortcuts = preload("res://games/shortcuts.gd")
var gates: Array = []           # barrier of each shortcut {p, d, shut 0..1, closing}
var gate_told := false
const RULES = {"ice": "THE ROAD IS ICE!", "giant": "EVERYBODY IS HUGE!", "rockets": "ROCKETS FOR EVERYONE!", "turbo": "TURBO ROUND!", "tiny": "TINY TINY RACERS!"}
var rule := ""                  # this round's silly rule
const Trial = preload("res://games/trial.gd")
var trial = null                # practice mode, see trial.gd
var haz_on := false
const Tiles = preload("res://games/tiles.gd")
const Bees = preload("res://games/bees.gd")
var bees = null
const Presents = preload("res://games/presents.gd")
const Places = preload("res://games/places.gd")
const Luck = preload("res://games/luck.gd")
var presents: Presents
var places: Places
var luck: Luck
const Hazards = preload("res://games/hazards.gd")
var haz: Node2D                 # trams, sprinkler, enlarger flash...
const PTS = {4: [3, 2, 1, 0], 3: [3, 1, 0], 2: [2, 0], 1: [1]}
const Features = preload("res://games/features.gd")
const GRAVITY = 1500.0
const HALF = Vector2(960, 540)
const AWAY = 1.1          # seconds until a left-behind car is back
const SUDDEN = 22.0       # from here on: no more respawns
const ROUND_CAP = 45.0
const LUCKY_CAP = 32.0    # with luck on: whoever is ahead when the clock hits zero

var trk: Dictionary
var pts: PackedVector2Array
var np := 0
var racers: Array[Racer] = []
var addons: Array[RaceAddon] = []   # those in play, in the order they are called
var pops: Array = []            # {pos (screen), s, col, t}
var no_human_t := 0.0
var clock := 0.0
var backwards := false
const SLOW = 1.1                # seconds of slow motion when a round is won
var slow_t := 0.0
var photo: ImageTexture = null  # the winning moment
var photo_t := 0.0
var teams := false              # 2 v 2, see Players.team()
var sky = null                  # Weather node or null; opts.weather = rain / snow / none forces it
var night := false              # opts.night = 1 / 0 forces it
var lucky := true               # opts.luck = 0 turns off events, wild presents and bonus stars
var jackpot := 1                # this round's points are multiplied by this
var bonus: Array = []           # [{who, text}] at the end of the match
const BONUS = {"falls": "MOST FALLS", "hits": "UNLUCKIEST DRIVER", "air": "LONGEST FLIGHT", "gifts": "PRESENT HUNTER", "bumps": "BUMPER CAR"}
var out_order: Array[int] = []  # first eliminated first
var skids: Array = []           # {a, b}
var puffs: Array = []           # {pos, vel, r, t, life, col}
var cam: Camera2D
var shake := 0.0
var state := "count"
var st_t := 0.0
var start_i := 0
var round_no := 0
var target := 9
var rounds := 0
var last_beep := 9
var last_winner := 0

## Presents, places and luck are always there and take their turn at a fixed point of _race().
func _part(script: GDScript) -> RaceAddon:
	var p: RaceAddon = script.new()
	p.race = self
	add_child(p)
	return p

func _ready() -> void:
	var ti := int(str(opts.get("track", -1)))
	var solo := opts.has("trial")
	haz_on = Opt.on("hazards") and not solo
	backwards = not solo and Opt.on("reverse") and randf() < 0.25
	if opts.has("reverse"): backwards = int(opts.reverse) == 1   # tools/demo.gd
	trk = Features.decorate(Tracks.get_track(ti if ti >= 0 else randi() % Tracks.count(), backwards))
	target = int(str(opts.get("target", 9)))
	rounds = int(str(opts.get("rounds", 0)))
	lucky = str(opts.get("luck", 1)) != "0" and Opt.on("luck") and not solo
	teams = n == 4 and int(opts.get("teams", 0)) == 1
	if teams: target = target * 5 / 3   # points of two players together
	pts = trk.pts
	np = pts.size()
	var art = TrackArt.new()
	art.track = trk
	var still := Node2D.new()       # everything that never changes, see tiles.gd
	add_child(still)
	still.add_child(art)
	if Nature.wanted(trk):
		var nat := Nature.new()
		nat.track = trk
		still.add_child(nat)
		# All trees look alike now, so none of them stops a car.
		trk.obstacles = trk.obstacles.filter(func(o): return o.kind != "tree")
	var once := func(f: Callable, z: int, to: Node = self) -> void:   # static layer, drawn a single time
		var l := Node2D.new()
		l.z_index = z
		l.draw.connect(func(): f.call(l, trk))
		to.add_child(l)
	once.call(Shortcuts.draw, 0, still)
	for c in trk.cuts:
		gates.append(Shortcuts.gate(c, trk).merged({"shut": 0.0, "closing": false}))
	if not gates.is_empty(): Painter.make(self, func(ci):
		for g in gates: Shortcuts.draw_gate(ci, g, g.shut, g.closing, clock), 2)
	once.call(Features.draw_jumps, 0, still)
	if Opt.on("tiles") and DisplayServer.get_name() != "headless":
		var tiles := Tiles.new()
		tiles.race = self
		tiles.still = still
		add_child(tiles)
		tiles.setup.call_deferred()
	Painter.make(self, func(ci): Features.draw_sliding(ci, trk, clock), 1)
	Painter.make(self, _draw_ground, 1)
	if haz_on:
		haz = Hazards.new()
		haz.race = self
		add_child(haz)
	var outside: bool = trk.theme in ["garden", "map"]
	var w := "none"
	if Opt.on("weather"):   # indoors only the christmas table gets snow
		if outside and randf() < 0.35: w = "rain" if randf() < 0.55 else "snow"
		elif trk.theme == "christmas" and randf() < 0.5: w = "snow"
	w = str(opts.get("weather", w))
	if w != "none":
		sky = Weather.new()
		sky.race = self
		sky.kind = w
		add_child(sky)
	if Opt.on("visitors") and not solo:
		guests = Visitors.new()
		guests.race = self
		add_child(guests)
	if Opt.on("bees") and not solo:
		bees = Bees.new()
		bees.race = self
		add_child(bees)
	for a in [sky, bees, guests, haz]:
		if a: addons.append(a)
	once.call(Features.draw_deck_shadow, 2)
	once.call(Features.draw_deck, 4)
	for i in n:
		var c := Car.new()
		c.idx = i
		c.feel()
		c.z_index = 3
		add_child(c)
		var r := Racer.new(i, c)
		r.popped.connect(func():
			puff(c.position, 16, Color(0.7, 0.92, 1.0, 0.9), 260)
			Sfx.play("pop", -2, 1.4))
		racers.append(r)
	Painter.make(self, _draw_fx, 7)
	presents = _part(Presents)
	places = _part(Places)
	luck = _part(Luck)
	night = trk.theme != "darkroom" and not Opt.on("light") and str(opts.get("night", 1 if Opt.on("night") and randf() < 0.25 else 0)) == "1"
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var hud := CanvasLayer.new()
	add_child(hud)
	Painter.make(hud, _draw_hud)
	if night:
		var dark := Night.new()
		dark.race = self
		add_child(dark)
	Sfx.play_music("race")
	if solo:
		trial = Trial.new()
		trial.race = self
		trial.keep = Opt.save or opts.has("saveghost")
		add_child(trial)
		trial.setup()
	_start_round(0)
	cam.position = _cam_target()

func dir_at(k: int) -> Vector2:
	return (pts[posmod(k + 1, np)] - pts[posmod(k - 1, np)]).normalized()

func straightness(k: int) -> float:
	return minf(dir_at(k - 12).dot(dir_at(k)), dir_at(k).dot(dir_at(k + 14)))

func level(i: int) -> int:
	return 1 if Features.on_deck(trk, racers[i].prog) else 0

func _start_ok(k: int) -> bool:
	for j in trk.jumps:
		if posmod(k + 14 - j.i, np) < 24 + int(j.after): return false
	return trk.over.is_empty() or posmod(k + 24 - trk.over.mid, np) > 48

func _start_round(from: int) -> void:
	for a in addons: a.reset()
	round_no += 1
	start_i = from
	for step in 60:   # don't start in the middle of a corner
		if straightness(from + step) > 0.94 and _start_ok(from + step):
			start_i = from + step
			break
	var order := range(n)
	order.sort_custom(func(a, b): return racers[a].score < racers[b].score if racers[a].score != racers[b].score else (a * 7 + round_no) % n < (b * 7 + round_no) % n)
	for slot in n:
		var i: int = order[slot]
		var k := start_i - 5 * (slot / 2) - 3
		var d := dir_at(k)
		racers[i].reset(k + np * 4, pts[posmod(k, np)] + d.orthogonal() * (48.0 if slot % 2 else -48.0), d.angle())
	var lead := order.back() as int   # alone in front? Then this car wears the crown.
	for i in n:
		racers[i].car.crown = n > 1 and i == lead and racers[lead].score > racers[order[-2]].score
		racers[i].car.queue_redraw()
	out_order.clear()
	pops.clear()
	presents.reset()
	places.reset()
	luck.reset()
	jackpot = 2 if lucky and round_no > 1 and randf() < 0.35 else 1
	rule = RULES.keys().pick_random() if Opt.on("crazy") and round_no > 1 and randf() < 0.34 else ""
	rule = str(opts.get("rule", rule))   # tools/demo.gd
	no_human_t = 0.0
	state = "count"
	st_t = 0.0
	last_beep = 9

func _physics_process(dt: float) -> void:
	if over: return
	var real := dt
	photo_t += dt
	if slow_t > 0.0:
		if slow_t > 0.2 and slow_t - dt <= 0.2: _take_photo()   # before the flash and the banner
		slow_t -= dt
		dt *= 0.22
		if slow_t <= 0.0:
			photo_t = 0.0
			Sfx.play("pick", -4, 0.7)
	st_t += dt
	clock += dt
	shake = move_toward(shake, 0.0, 40.0 * dt)
	for p in puffs:
		p.t += dt
		p.pos += p.vel * dt
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.7)
	puffs = puffs.filter(func(p): return p.t < p.life)
	match state:
		"count":
			var left := ceili((2.4 if round_no == 1 else 1.5) - st_t)
			if left != last_beep and left > 0:
				last_beep = left
				Sfx.play("beep")
			if left <= 0:
				state = "race"
				st_t = 0.0
				if trial: trial.go(start_i + np * 4)
				Sfx.play("go")
		"race":
			_race(dt)
		"over":
			for r in racers:
				var c := r.car
				if c.alive:
					c.boost_t = 0.0   # no turbo off the table after the flag
					c.push = 0.0
					c.vel *= exp(-2.5 * dt)
					c.drive(dt, 0.0, 0.0)
			if st_t > 2.2:
				_after_round()
		"bonus":
			if st_t > 1.2 + 1.7 * bonus.size(): finish(_final_order())
	_move_cam(real)

func mates(a: int, b: int) -> bool:
	return teams and Players.team(a) == Players.team(b)

func _team_score(k: int) -> int:
	var s := 0
	for i in n:
		if Players.team(i) == k: s += racers[i].score
	return s

## Best first. With teams both winners come before both losers.
func _ranked() -> Array:
	var order := range(n)
	var side := [0, 0]
	if teams: side = [_team_score(0), _team_score(1)]
	var best := 0 if side[0] > side[1] or side[0] == side[1] and Players.team(last_winner % 4) == 0 else 1
	order.sort_custom(func(a, b):
		if teams and Players.team(a) != Players.team(b): return Players.team(a) == best
		return racers[a].score > racers[b].score if racers[a].score != racers[b].score else (a == last_winner if (a == last_winner) != (b == last_winner) else a < b))
	return order

func _after_round() -> void:
	var order := _ranked()
	var top: int = racers[order[0]].score
	var tied := n > 1 and racers[order[1]].score == top
	if teams:
		top = maxi(_team_score(0), _team_score(1))
		tied = _team_score(0) == _team_score(1)
	if (rounds > 0 and round_no >= rounds) or (rounds == 0 and top >= target and not tied) or round_no >= 25:
		if lucky and rounds == 0 and n > 1: _bonus_stars()
		else: finish(order)
	else:
		_start_round(posmod(racers[last_winner].prog, np))

func _final_order() -> Array:
	return _ranked()

## Mario Party style: two surprise awards, worth 3 points each.
func _bonus_stars() -> void:
	var kinds: Array = BONUS.keys()
	kinds.shuffle()
	for k: String in kinds:
		var best := 0
		for i in n:
			if racers[i].stats[k] > racers[best].stats[k]: best = i
		if racers[best].stats[k] <= 0.0 or bonus.any(func(b): return b.who == best): continue
		bonus.append({"who": best, "text": BONUS[k]})
		racers[best].score += 3
		if bonus.size() == 2: break
	state = "bonus"
	st_t = 0.0
	Sfx.play("win", -4)

## Why is that car so fast (or slow)? Ring = time left, flames = turbo, wind = catching up, blue drops = slowed.
func _draw_speed(ci: Node2D) -> void:
	for i in n:
		var me := racers[i]
		var c := me.car
		if not me.in_play(): continue
		var f := Vector2.from_angle(c.heading)
		var s := f.orthogonal()
		var z := c.scale.x
		var ring := [0.0, Color.WHITE]
		if me.star_t > 0.0: ring = [me.star_t / 4.0, Color.from_hsv(fmod(clock, 1.0), 0.6, 1.0)]
		elif me.big_t > 0.0: ring = [me.big_t / 4.0, Color("2fd06a")]
		elif me.zap_t > 0.0: ring = [me.zap_t / 2.2, Color("5aa0ff")]
		elif c.boost_t > 0.0: ring = [c.boost_t / 1.2, Color("ffb01f")]
		if ring[0] > 0.0:
			ci.draw_arc(c.position, 42.0 * z, 0, TAU, 32, Color(0.08, 0.07, 0.12, 0.45), 8.0)
			ci.draw_arc(c.position, 42.0 * z, -PI * 0.5, -PI * 0.5 + TAU * minf(ring[0], 1.0), 32, ring[1], 6.0)
		if me.zap_t > 0.0 and me.star_t <= 0.0:
			for q in 3: ci.draw_circle(c.position + Vector2(-22 + q * 22, -34.0 + fmod(clock * 60.0 + q * 17.0, 34.0)) * z, 5.0, Color("8cc4ff"))
		if c.push > 0.05:   # two flames
			var ln := (34.0 + 12.0 * sin(clock * 50.0 + i)) * c.push * z
			for y in [-9.0, 9.0]:
				var a: Vector2 = c.position - f * 28.0 * z + s * y * z
				ci.draw_colored_polygon(PackedVector2Array([a + s * 8.0 * z, a - f * (ln + 14.0), a - s * 8.0 * z]), Color("ff6a1f"))
				ci.draw_colored_polygon(PackedVector2Array([a + s * 4.5 * z, a - f * (ln * 0.6 + 6.0), a - s * 4.5 * z]), Color("ffe66b"))
		elif me.band > 0.03 and c.vel.length() > 250.0:   # wind, longer and denser with more help
			var k := clampf(me.band / 0.24, 0.0, 1.0)
			for q in 2 + int(k * 4.0):
				var x := fmod(clock * 260.0 + q * 47.0, 90.0)
				var at := c.position + s * (-24.0 + 48.0 * fmod(q * 0.37, 1.0)) * z - f * (24.0 + x)
				ci.draw_line(at, at - f * (14.0 + 34.0 * k), Color(1, 1, 1, (0.35 + 0.5 * k) * (1.0 - x / 90.0)), 4.0)

func alive() -> Array:
	return range(n).filter(func(i): return racers[i].car.alive)

func leader() -> int:
	var best := -1
	for i in n:
		if racers[i].present() and (best < 0 or racers[i].prog > racers[best].prog):
			best = i
	return best

func _cam_target() -> Vector2:
	var l := leader()
	if l < 0: return cam.position
	if slow_t > 0.0: return racers[last_winner].car.position
	var sum := Vector2.ZERO
	var cnt := 0
	for i in n:
		if racers[i].present():
			sum += racers[i].car.position
			cnt += 1
	return racers[l].car.position.lerp(sum / cnt, 0.38) + dir_at(racers[l].prog + 14) * Vector2(270, 210)   # look into the next corner

func _move_cam(dt: float) -> void:
	cam.position = cam.position.lerp(_cam_target(), 1.0 - exp(-4.5 * dt))
	# Fit everybody in; never zoom in closer than 1.0 so the next corner stays visible.
	var z := 1.0
	for i in n:
		if racers[i].present():
			var o := (racers[i].car.position - cam.position).abs() + Vector2(150, 150)
			z = minf(z, minf(HALF.x / o.x, HALF.y / o.y))
	z = maxf(z, 0.72 if st_t < SUDDEN or state != "race" else 0.85)
	if state == "over":
		z = 1.75 if slow_t > 0.0 else 1.3
	var zz := lerpf(cam.zoom.x, z, 1.0 - exp(-3.0 * dt))
	cam.zoom = Vector2(zz, zz)
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake

func view() -> Rect2:
	var h := HALF / cam.zoom.x
	return Rect2(cam.position - h, h * 2.0)

func _race(dt: float) -> void:
	if lucky:
		luck.step(dt)
		if st_t > LUCKY_CAP - 5.0 and int(st_t) != int(st_t - dt): Sfx.play("beep", -4)
	var lead := leader()
	var lead_prog := racers[lead].prog if lead >= 0 else 0
	for i in n:
		var me := racers[i]
		var c := me.car
		if not c.alive: continue
		me.back_t = maxf(0.0, me.back_t - dt)
		me.big_t = maxf(0.0, me.big_t - dt)
		me.size = lerpf(me.size, (1.9 if me.big_t > 0.0 else 1.0) * {"giant": 1.6, "tiny": 0.75}.get(rule, 1.0), 1.0 - exp(-6.0 * dt))
		if not me.glide.is_empty():
			places.fly(i, dt)
			continue
		if me.away:
			me.fall_t -= dt
			if me.fall_t <= 0.0: _rejoin(i)
			continue
		if me.fall_t > 0.0:
			me.fall_t -= dt
			c.scale = Vector2.ONE * me.size * clampf(me.fall_t / 0.7, 0.05, 1.0)
			c.rotation += 9.0 * dt
			if me.fall_t <= 0.0:
				if view().grow(-60.0).has_point(pts[posmod(me.prog, np)]): _respawn(i)
				else: _rejoin(i)
			continue
		_drive_car(i, dt, lead_prog)
	places.step(dt)
	_barriers(dt)
	if Opt.on("engines"): _engines()
	for a in n:
		for b in range(a + 1, n):
			if racers[a].in_play() and racers[b].in_play() and level(a) == level(b) and absf(racers[a].alt - racers[b].alt) < 30.0:
				var hit := Car.collide(racers[a].car, racers[b].car, 1.1, {"giant": 1.5, "tiny": 0.8}.get(rule, 1.0))
				if (racers[a].big_t > 0.0) != (racers[b].big_t > 0.0) and racers[a].car.position.distance_to(racers[b].car.position) < 72.0:
					var small := b if racers[a].big_t > 0.0 else a
					if racers[small].hit(0.9):
						racers[small].car.vel += (racers[small].car.position - racers[a + b - small].car.position).normalized() * 260.0
						Sfx.play("splat", -4, 0.8)
				if hit > 0.0 and absf(racers[a].star_t) + absf(racers[b].star_t) > 0.0 and (racers[a].star_t > 0.0) != (racers[b].star_t > 0.0):
					racers[b if racers[a].star_t > 0.0 else a].hit(0.9)
				if hit > 90.0:
					racers[a].stats.bumps += 1.0
					racers[b].stats.bumps += 1.0
					Sfx.play("bump", clampf(hit / 40.0 - 14.0, -14, 0), randf_range(0.85, 1.15))
					puff((racers[a].car.position + racers[b].car.position) * 0.5, 4, Color(1, 1, 0.8, 0.9), 120)
					shake = maxf(shake, minf(hit / 60.0, 9.0))
	presents.step(dt)
	for a in addons: a.step(dt)
	if trial:
		st_t = minf(st_t, 9.0)   # no sudden death
		racers[0].hearts = Racer.HEARTS
		trial.step(dt)
		return
	# Elimination: off the screen
	var v := view().grow(26.0)
	var gone := alive().filter(func(i): return racers[i].in_play() and not v.has_point(racers[i].car.position) and i != lead)
	gone.sort_custom(func(a, b): return racers[a].prog < racers[b].prog)
	for i in gone:
		if alive().size() > 1: _left_behind(i)
	var humans := range(n).filter(func(i): return not Players.is_bot(i))
	if humans.size() > 0 and humans.all(func(i): return not racers[i].car.alive): no_human_t += dt
	if st_t > (LUCKY_CAP if lucky else ROUND_CAP) or no_human_t > 1.8:   # time's up, or only bots left: decide it now
		var rest := alive()
		rest.sort_custom(func(a, b): return racers[a].prog < racers[b].prog if lucky or racers[a].hearts == racers[b].hearts else racers[a].hearts < racers[b].hearts)
		while rest.size() > 1: _eliminate(rest.pop_front())
	if alive().size() <= 1: _end_round()

## Shortcuts are for catching up: the barrier drops in front of the leader and opens again behind them.
func _barriers(dt: float) -> void:
	var l := leader()
	for q in gates.size():
		var g: Dictionary = gates[q]
		var past := posmod(racers[l].prog - int(trk.cuts[q].i) + 45, np) if l >= 0 else 999
		var want := n > 1 and past < 50 and racers[l].on_cut != q
		if want and not g.closing:
			if view().has_point(g.p): Sfx.play("beep", -12, 0.8)
			if not gate_told and view().has_point(g.p):
				gate_told = true
				say(g.p, "SHORTCUT: NOT FOR THE LEADER", Color("ffe66b"))
		g.closing = want
		g.shut = move_toward(g.shut, 1.0 if want else 0.0, 2.6 * dt)
		if g.shut < 0.75: continue
		var s: Vector2 = (g.d as Vector2).orthogonal() * (Shortcuts.WIDE * 0.5 + 16.0)
		for i in n:
			if racers[i].present() and racers[i].alt <= 0.0 and racers[i].car.hit_static(g.p - s, g.p + s, 9.0) > 90.0:
				Sfx.play("bump", -5, 0.9)
				puff(racers[i].car.position, 5, Color("fff4dc"), 120)

func _engines() -> void:
	var slide := 0.0
	for i in n:
		var me := racers[i]
		var c := me.car
		if not me.present(): continue
		var low := 1.0 / sqrt(c.mass)   # the bus growls, the duck buzzes
		Sfx.engine(i, (0.55 + c.vel.length() / 640.0 * 1.05 + (0.35 if c.boost_t > 0.0 else 0.0) + (0.3 if me.alt > 0.0 else 0.0)) * low, -27.0 if Players.is_bot(i) else -22.0)
		if me.alt <= 0.0: slide = maxf(slide, 400.0 if c.spin_t > 0.0 and c.vel.length() > 120.0 else c.slip())
	if slide > 190.0 and not (sky and sky.kind == "snow"): Sfx.engine(4, 0.8 + slide / 900.0, lerpf(-40.0, -25.0, clampf((slide - 190.0) / 200.0, 0.0, 1.0)))

func _drive_car(i: int, dt: float, lead_prog: int) -> void:
	var me := racers[i]
	var c := me.car
	# Progress: nearest centreline sample close to where we were
	var best := 0
	var bd := INF
	for o in range(-30, 41):
		var d2 := c.position.distance_squared_to(pts[posmod(me.prog + o, np)])
		if d2 < bd:
			bd = d2
			best = o
	me.prog += best
	var deck := Features.on_deck(trk, me.prog)
	c.z_index = 6 if me.alt > 0.0 else (5 if deck else 3)
	if me.alt > 0.0 or me.valt > 0.0:
		_fly(i, dt)
		return
	var road_d := sqrt(bd)
	var half := float(trk.width) * 0.5
	if road_d > half + 10.0:   # maybe on another piece of road
		for k in range(0, np, 2):
			road_d = minf(road_d, c.position.distance_to(pts[k]))
	me.lost_t = me.lost_t + dt if sqrt(bd) > 520.0 else 0.0
	var sp := 1.0
	var gr := 1.0
	me.on_cut = -1
	if road_d > half - 6.0:
		for q in trk.cuts.size():
			var cut: Dictionary = trk.cuts[q]
			if posmod(me.prog - int(cut.i) + 12, np) > int(cut.n) + 24: continue
			var w := Shortcuts.at(cut, c.position)
			if w[1] > Shortcuts.WIDE * 0.5 + 6.0: continue
			me.on_cut = q
			# the trail has its own progress, from the road sample it leaves to the one it joins
			var lap := me.prog - posmod(me.prog - int(cut.i) + 12, np) + 12
			me.prog = lap + int(float(w[0]) * int(cut.n))
			me.lost_t = 0.0
	if me.on_cut >= 0: pass   # as good as the road
	elif road_d > half + 10.0:
		sp = c.offroad
		gr = 0.8
		if c.vel.length() > 200.0 and randf() < 0.25:
			puff(c.position, 1, Color(0.9, 0.85, 0.75, 0.6), 40)
	for p in trk.puddles:
		if c.position.distance_to(p.pos) < float(p.r):
			if p.kind == "slip": gr *= 0.22
			else: sp *= 0.55
	if sky and not deck: gr *= sky.grip
	match rule:
		"ice": gr *= 0.3
		"turbo": sp *= 1.25
		"rockets":
			if me.item == "" and fmod(st_t + i * 0.7, 3.2) < dt: me.item = "rocket"
	me.star_t = maxf(0.0, me.star_t - dt)
	me.zap_t = maxf(0.0, me.zap_t - dt)
	var royal := Players.princess(i)
	if royal:   # grass, puddles and ice are less trouble
		sp = maxf(sp, 0.8)
		gr = maxf(gr, 0.6)
		if c.vel.length() > 250.0 and randf() < 0.12: puff(c.position - c.vel.normalized() * 30.0, 1, Color("ffb3dd"), 50)
	if me.star_t > 0.0:
		sp = 1.3
		gr = 1.2
		puff(c.position, 1, Color.from_hsv(fmod(clock * 1.7, 1.0), 0.7, 1.0), 70)
	elif me.zap_t > 0.0: sp *= 0.62
	c.scale = Vector2.ONE * me.size
	if me.big_t > 0.0: sp *= 1.08
	if me.hook_t > 0.0:
		var o := racers[me.hook_to].car
		me.hook_t -= dt
		if not racers[me.hook_to].present() or c.position.distance_to(o.position) < 75.0: me.hook_t = 0.0
		else:
			sp *= 1.45
			c.vel += (o.position - c.position).normalized() * 900.0 * dt
			o.vel *= exp(-0.7 * dt)
	if me.charm:
		sp *= 1.06
		# the clover finds a present every few seconds
		if lucky and me.item == "" and int(st_t / 6.0) != int((st_t - dt) / 6.0): presents.give(i)
	# Quiet rubber band: the further behind, the faster (max +12 %)
	# In proportion to the gap, and so slowly that nobody feels a push.
	var help := clampf((lead_prog - me.prog - 4) / 55.0, 0.0, 1.0) * ((0.32 if me.charm else 0.22) if lucky else 0.12)
	me.band = move_toward(me.band, help, (0.07 if help > me.band else 0.12) * dt)
	sp *= 1.0 + me.band
	var inp: Dictionary
	if Players.is_bot(i):
		inp = _bot(i, dt)
		var clumsy: float = Players.roster[i].get("clumsy", 0.0)   # only used by tools/demo.gd to imitate a beginner
		if clumsy > 0.0:
			inp.turn = clampf(inp.turn + clumsy * (sin(clock * 2.3 + i) + 0.7 * sin(clock * 5.1)), -1.0, 1.0)
			if fmod(clock + i, 4.0) < clumsy: inp.throttle = 0.0
			if me.charm: _assist(i, inp)
		sp *= me.bot_skill
	else:
		inp = Players.drive_input(i, c.heading)
		if me.charm: _assist(i, inp)
	me.honk_t = maxf(0.0, me.honk_t - dt)
	if inp.item and me.item == "" and me.honk_t <= 0.0 and Opt.on("horn"):
		me.honk_t = 0.5
		Sfx.play("horn", -9, 1.25 / sqrt(c.mass))
	if inp.item and me.item != "" and c.spin_t <= 0.0: presents.use(i)
	var before := c.position
	c.drive(dt, inp.turn, inp.throttle, sp, gr)
	if _jumps(i, before): return
	if deck:   # railings
		var nn := dir_at(me.prog).orthogonal()
		var lat := (c.position - pts[posmod(me.prog, np)]).dot(nn)
		var lim := half - 20.0
		if absf(lat) > lim:
			c.position -= nn * (lat - signf(lat) * lim)
			if c.vel.dot(nn) * lat > 0.0: c.vel -= nn * c.vel.dot(nn) * 1.3
	if Opt.on("drift"):
		if c.spin_t > 0.0: me.drift_t = 0.0
		elif c.slip() > 150.0 and inp.throttle > 0.0:
			me.drift_t += dt
			if me.drift_t > 0.4: puff(c.position - Vector2.from_angle(c.heading) * 24.0, 1, Color("5fd4ff") if me.drift_t < 0.9 else Color("ff9a3a"), 60)
		elif c.slip() < 90.0:
			if me.drift_t > 0.4:
				c.boost_t = maxf(c.boost_t, minf(0.55, 0.2 + me.drift_t * 0.3))
				Sfx.play("boost", -10, 1.3)
			me.drift_t = 0.0
	if c.slip() > 170.0 or c.spin_t > 0.0 and c.vel.length() > 80.0:
		var back := c.position - Vector2.from_angle(c.heading) * 17.0
		var sd := Vector2.from_angle(c.heading).orthogonal() * 13.0
		var prev := c.vel * dt
		skids.append({"a": back + sd, "b": back + sd - prev})
		skids.append({"a": back - sd, "b": back - sd - prev})
		if skids.size() > 700: skids = skids.slice(skids.size() - 700)
	if c.boost_t > 0.0:
		puff(c.position - Vector2.from_angle(c.heading) * 32.0, 1, Color(1, randf_range(0.4, 0.8), 0.1), 60)
	for o in (trk.obstacles if not deck else []):
		var hit := c.hit_static(o.a, o.b, o.r)
		if hit > 120.0:
			Sfx.play("bump", -6, 0.8)
			puff(c.position, 3, Color(1, 1, 1, 0.8), 90)
	if royal:   # an invisible fence round the table
		var edge := (trk.table as Rect2).grow(-26.0)
		var q := c.position.clamp(edge.position, edge.end)
		if q != c.position:
			var nn := (q - c.position).normalized()
			c.position = q
			c.vel -= nn * minf(0.0, c.vel.dot(nn))
	if not (trk.table as Rect2).has_point(c.position):
		me.fall_t = 0.7
		Sfx.play("pop", -6, 0.7)
		return
	me.stuck_t = me.stuck_t + dt if c.vel.length() < 45.0 and inp.throttle > 0.3 and c.spin_t <= 0.0 else 0.0
	if me.stuck_t > 1.3 or me.lost_t > 1.5: _respawn(i)

## Ramps launch you, holes swallow you. True if the car left the ground or fell.
func _jumps(i: int, before: Vector2) -> bool:
	var me := racers[i]
	var c := me.car
	for j in trk.jumps:
		var rel: Vector2 = c.position - j.pos
		if absf(rel.x) + absf(rel.y) > 520.0: continue
		var d: Vector2 = j.dir
		var x := rel.dot(d)
		var y := rel.dot(d.orthogonal())
		var sp := c.vel.dot(d)
		if j.kind == "bumps":
			for bx: float in Features.BUMPS:
				if x >= bx and (before - j.pos).dot(d) < bx and sp > 60.0 and absf(y) < float(trk.width) * 0.5 + 10.0:
					me.launch(clampf(sp * 0.16, 40.0, 95.0))
					c.vel *= 0.94
					Sfx.play("bump", -9, 1.3)
					return true
			continue
		if j.kind == "plank" and _on_plank(j, x, -y): continue
		if j.kind != "plank" and x >= 0.0 and (before - j.pos).dot(d) < 0.0 and sp > 120.0 and absf(y - j.off * -1.0) < j.w * 0.5 + 8.0:
			me.launch(clampf(sp * 0.5, 100.0, 400.0))
			Sfx.play("boost", -10, 1.4)
			return true
		if j.kind == "plank" and me.charm and x > -10.0 and x < j.gap and absf(y) < float(trk.width) * 0.5 + 16.0:
			var lanes := Features.plank_lanes(j, x, clock)
			lanes.sort_custom(func(p, q): return absf(p + y) < absf(q + y))
			if absf(y + float(lanes[0])) < 85.0:   # a near miss is saved, a clear miss still falls
				c.position -= d.orthogonal() * (y + float(lanes[0])) * 0.12
				continue
		if j.gap > 0.0 and x > 8.0 and x < j.gap - 10.0 and absf(y) < float(trk.width) * 0.5 + 16.0:
			if Players.princess(i):   # wings: over the gap instead of into it
				c.vel = d * maxf(sp, 430.0) - d.orthogonal() * y * 0.8
				me.launch(230.0)
				puff(c.position, 12, Color("ffd6ee"), 220)
				Sfx.play("boost", -12, 1.7)
				return true
			_into_hole(i, j)
			return true
	return false

func _on_plank(j: Dictionary, x: float, y: float) -> bool:
	return Features.plank_lanes(j, x, clock).any(func(l): return absf(y - l) < j.w * 0.5 + 9.0)

func _into_hole(i: int, j: Dictionary) -> void:
	var me := racers[i]
	me.fall_t = 0.7
	me.stats.falls += 1.0
	me.land()
	me.prog = me.prog + posmod(j.i + int(j.after) - me.prog, np)   # come back on the far side
	Sfx.play("pop", -6, 0.7)

func _fly(i: int, dt: float) -> void:
	var me := racers[i]
	var c := me.car
	c.position += c.vel * dt
	me.stats.air += dt
	c.immune_t = maxf(c.immune_t, 0.05)
	c.rotation = c.heading
	me.valt -= GRAVITY * dt
	me.alt += me.valt * dt
	if me.alt <= 0.0:
		me.land()
		c.scale = Vector2.ONE * me.size
		c.vel *= 0.96
		puff(c.position, 8, Color(0.95, 0.9, 0.8, 0.8), 130)
		Sfx.play("bump", -7, 0.7)
		shake = maxf(shake, 3.0)
		_jumps(i, c.position)   # landed in the hole after all?
		return
	c.scale = Vector2.ONE * me.size * (1.0 + me.alt / 130.0)

## A message near p (world), kept on the screen.
func say(p: Vector2, what: String, col: Color, age := 0.0) -> void:
	var at := ((p - cam.position) * cam.zoom.x + HALF).clamp(Vector2(330, 190), Vector2(1590, 960))
	pops.append({"pos": at, "s": what, "col": col, "t": age})

func _left_behind(i: int) -> void:
	var me := racers[i]
	me.hearts -= 1
	me.stats.falls += 1.0
	if st_t > SUDDEN: me.hearts = 0
	if me.charm: me.hearts = maxi(me.hearts, 1)   # the clover always leaves you one
	if me.hearts <= 0:
		say(me.car.position, Players.NAMES[i] + " IS OUT! Back next round", Players.COLORS[i])
		_eliminate(i)
		return
	say(me.car.position, Players.NAMES[i] + " LEFT BEHIND!  -1 heart", Players.COLORS[i])
	me.send_away(AWAY)
	Sfx.play("pop", -4)
	var v := view()
	puff(me.car.position.clamp(v.position, v.end), 12, Players.COLORS[i], 260)

## Drop back in just behind the last car on screen, already rolling.
func _rejoin(i: int) -> void:
	var me := racers[i]
	var lead := leader()
	if lead >= 0:
		var k := racers[lead].prog
		for j in n:
			if j != i and racers[j].present(): k = mini(k, racers[j].prog)
		k -= 6
		if not view().grow(-130.0).has_point(pts[posmod(k, np)]): k = racers[lead].prog - 7
		if me.charm: k = maxi(k, racers[lead].prog - 5)      # close behind the leader
		elif lucky: k = maxi(k, racers[lead].prog - 14)
		me.prog = k
	me.away = false
	_respawn(i)
	me.car.vel = Vector2.from_angle(me.car.heading) * 420.0
	me.car.immune_t = 2.0
	me.back_t = 1.8
	Sfx.play("go", -10, 1.3)

## Lucky Charm: the player drives. The car only helps near the edge of the road and in front of a ruler.
func _assist(i: int, inp: Dictionary) -> void:
	var me := racers[i]
	if inp.throttle <= 0.0 or me.on_cut >= 0: return
	var c := me.car
	var k := me.prog + 6 + int(c.vel.length() / 85.0)
	var lane := _lane(i, k, INF)
	var goal := pts[posmod(k, np)] - dir_at(k).orthogonal() * (0.0 if is_inf(lane) else lane)
	var help := Players.point_at(goal - c.position, c.heading)
	var off := absf((c.position - pts[posmod(me.prog, np)]).dot(dir_at(me.prog).orthogonal())) / (float(trk.width) * 0.5)
	inp.turn = lerpf(inp.turn, help.turn, clampf(0.05 + off * 0.42, 0.05 if is_inf(lane) else 0.4, 0.5) if Players.princess(i) else clampf((off - 0.4) * 0.8, 0.0 if is_inf(lane) else 0.3, 0.45))

## Where across the road the next ruler is (0 = no ruler near).
func _lane(i: int, k: int, fallback: float) -> float:
	var me := racers[i]
	for j in trk.jumps:
		if j.kind == "plank" and posmod(k + 3 - j.i, np) < int(j.after) + 6:
			var x: float = clampf((me.car.position - j.pos).dot(j.dir) + 95.0, 0.0, j.gap)
			var here: float = (me.car.position - pts[posmod(me.prog, np)]).dot(dir_at(me.prog).orthogonal()) * -1.0
			var lanes := Features.plank_lanes(j, x, clock + 0.12)
			lanes.sort_custom(func(p, q): return absf(p - here) < absf(q - here))
			return lanes[0]
	return fallback

func _respawn(i: int) -> void:
	var me := racers[i]
	var k := me.prog
	var d := dir_at(k)
	for j in trk.jumps:   # never drop someone onto a ramp or into a hole
		var past := posmod(k + 7 - j.i, np)
		if past < 7 + int(j.after):
			k += int(j.after) - (past - 7)
			me.prog = k
			d = dir_at(k)
	me.car.scale = Vector2.ONE * me.size
	me.land()
	me.car.setup(i, pts[posmod(k, np)], d.angle())
	me.car.immune_t = 1.5
	me.fall_t = 0.0; me.stuck_t = 0.0; me.lost_t = 0.0
	puff(me.car.position, 6, Color(1, 1, 1, 0.8), 100)

func _bot(i: int, dt: float) -> Dictionary:
	var me := racers[i]
	var c := me.car
	if randf() < dt * 0.6: me.bot_off = randf_range(-60, 60)
	var ahead := 7 + int(c.vel.length() / 75.0)
	var k := me.prog + ahead
	var off := me.bot_off
	var fwd := Vector2.from_angle(c.heading)
	for o in trk.obstacles:   # steer around things lying on the road
		var m: Vector2 = o.a
		var to := m - c.position
		if to.length() < 260.0 and to.dot(fwd) > 0.0:
			var lat := (m - pts[posmod(k, np)]).dot(dir_at(k).orthogonal())
			if absf(lat) < float(trk.width) * 0.5 + float(o.r): off = -signf(lat) * 45.0
	var oil := presents.oil_ahead(c.position, fwd) if i % 2 == 0 else Vector2.INF
	if oil != Vector2.INF: off = -signf((oil - pts[posmod(k, np)]).dot(dir_at(k).orthogonal())) * 60.0
	for j in trk.jumps:   # line up for the ruler
		if j.kind == "plank" and posmod(k + 3 - j.i, np) < int(j.after) + 6:
			var x: float = clampf((c.position - j.pos).dot(j.dir) + 95.0, 0.0, j.gap)
			var here: float = (c.position - pts[posmod(me.prog, np)]).dot(dir_at(me.prog).orthogonal()) * -1.0
			var lanes := Features.plank_lanes(j, x, clock + 0.12)
			lanes.sort_custom(func(p, q): return absf(p - here) < absf(q - here))
			off = -float(lanes[0]) + me.bot_off * 0.22
	var goal := pts[posmod(k, np)] + dir_at(k).orthogonal() * off
	for q in trk.cuts.size():
		var cut: Dictionary = trk.cuts[q]
		var to := posmod(int(cut.i) - me.prog, np)
		if to == 8 and not gates[q].closing and randf() < 0.25: me.bot_cut = q
		if me.bot_cut == q and gates[q].closing and me.on_cut < 0: me.bot_cut = -1
		if me.bot_cut == q:
			var past := posmod(me.prog - int(cut.i) + 10, np)
			if past > int(cut.n) + 6: me.bot_cut = -1
			elif to <= 3 or past >= 10: goal = Shortcuts.point(cut, float(Shortcuts.at(cut, c.position)[0]) + 130.0 / float(cut.len))
	var use := false
	if me.item != "":
		me.bot_item_t -= dt
		if me.bot_item_t <= 0.0 and (me.item != "boost" or straightness(me.prog + 10) > 0.9):
			use = true
			me.bot_item_t = randf_range(0.6, 3.0)
	var r := Players.point_at(goal - c.position, c.heading, use)
	var bend := dir_at(me.prog).dot(dir_at(me.prog + 16))
	if bend < 0.55 and c.vel.length() > 470.0: r.throttle = 0.35
	return r

func _eliminate(i: int) -> void:
	var me := racers[i]
	me.car.alive = false
	me.car.visible = false
	out_order.append(i)
	var v := view()
	if bees: bees.join(i, me.car.position.clamp(v.position, v.end))
	puff(me.car.position.clamp(v.position, v.end), 22, Players.COLORS[i], 420)
	Sfx.play("pop")
	shake = maxf(shake, 8.0)

func _take_photo() -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty(): return
	var f := img.get_width() / 1920.0   # the window may be smaller than the game
	var at: Vector2 = (racers[last_winner].car.position - cam.position) * cam.zoom.x + HALF
	var c := Vector2(clampf(at.x, 360, 1560), clampf(at.y, 370, 810))
	img = img.get_region(Rect2i(Rect2((c - Vector2(360, 270)) * f, Vector2(720, 540) * f)))
	photo = ImageTexture.create_from_image(img)

func _draw_photo(ci: Node2D) -> void:
	if slow_t > 0.0:   # cinema bars
		var h := 90.0 * minf((SLOW - slow_t) / 0.2, 1.0)
		ci.draw_rect(Rect2(0, 0, 1920, h + 14.0), Color(0.04, 0.03, 0.07))
		ci.draw_rect(Rect2(0, 1080 - h, 1920, h), Color(0.04, 0.03, 0.07))
		return
	if photo_t < 0.25: ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, 0.8 * (1.0 - photo_t / 0.25)))
	if photo == null: return
	var k := ease(clampf(photo_t / 0.35, 0.0, 1.0), 0.3)
	ci.draw_set_transform(Vector2(1560, lerpf(1500, 760, k)), lerpf(0.5, 0.07, k))
	ci.draw_rect(Rect2(-242, -202, 500, 440), Color(0, 0, 0, 0.3))
	ci.draw_rect(Rect2(-250, -214, 500, 440), Color("fbf7ec"))
	ci.draw_texture_rect(photo, Rect2(-228, -192, 456, 342), false)
	ci.draw_string(ThemeDB.fallback_font, Vector2(-228, 204), "%s, round %d" % [Players.NAMES[last_winner], round_no], HORIZONTAL_ALIGNMENT_CENTER, 456, 38, Color("3a3040"))
	ci.draw_set_transform(Vector2.ZERO)

func _end_round() -> void:
	var order: Array = out_order.duplicate()
	for i in alive(): order.append(i)
	order.reverse()
	last_winner = order[0]
	for r in n:
		racers[order[r]].gained = PTS[n][r] * jackpot
		racers[order[r]].score += PTS[n][r] * jackpot
	puff(racers[last_winner].car.position, 40, Players.COLORS[last_winner], 500)
	Sfx.play("win", -4)
	state = "over"
	st_t = 0.0
	photo = null
	if Opt.on("photo"): slow_t = SLOW

func puff(p: Vector2, cnt: int, col: Color, spd: float) -> void:
	if puffs.size() > 260: return
	for i in cnt:
		puffs.append({"pos": p, "vel": Vector2.from_angle(randf() * TAU) * spd * randf_range(0.3, 1.0), "r": randf_range(5, 13), "t": 0.0, "life": randf_range(0.25, 0.7), "col": col})

# ---------------------------------------------------------------- drawing
func _draw_ground(ci: Node2D) -> void:
	for s in skids: ci.draw_line(s.a, s.b, Color(0.05, 0.05, 0.08, 0.35), 7.0)
	for i in n:
		if racers[i].car.alive and racers[i].alt > 0.0:
			var a := racers[i].alt
			ci.draw_set_transform(racers[i].car.position + Vector2(a * 0.35, a * 0.7), racers[i].car.heading, Vector2.ONE * racers[i].size)
			ci.draw_rect(Rect2(-27, -15, 54, 30), Color(0, 0, 0, 0.35))
			ci.draw_set_transform(Vector2.ZERO)
	presents.draw_ground(ci)

func _clover(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_line(p, p + Vector2(4, 12) * s, Color("1f8f45"), 3.0 * s)
	for k in 4: ci.draw_circle(p + Vector2.from_angle(PI / 4 + k * PI / 2) * 5.0 * s, 4.6 * s, Color("35c767"))

func _draw_fx(ci: Node2D) -> void:
	for i in n:   # driving under the bridge: show who is where
		if racers[i].car.alive and not trk.over.is_empty() and level(i) == 0 and absi(posmod(racers[i].prog - trk.over.under + 6, np)) < 13:
			ci.draw_arc(racers[i].car.position, 26.0, 0, TAU, 24, Players.COLORS[i], 6.0)
	presents.draw_over(ci)
	for p in puffs:
		var f: float = 1.0 - p.t / p.life
		var col: Color = p.col
		col.a *= f
		ci.draw_circle(p.pos, p.r * (1.6 - f * 0.6), col)
	luck.draw_sleigh(ci)
	places.draw_warning(ci, luck.marked(), luck.event_t)
	if Opt.on("speed"): _draw_speed(ci)
	luck.draw_cat(ci)
	var v := view()
	if teams: Players.team_marks(ci, range(n).map(func(i): return racers[i].car.position if racers[i].present() else null), 1.0, state == "count" or state == "race" and st_t < 1.0)
	for i in n:
		var me := racers[i]
		var c := me.car
		if not me.present(): continue
		presents.draw_held(ci, me)
		if Players.princess(i): Players.tiara(ci, c.position + Vector2(-26, -38), 0.85)
		elif me.charm: _clover(ci, c.position + Vector2(-30, -30), 1.0)
		if me.honk_t > 0.0:
			var u := 1.0 - me.honk_t / 0.5
			for q in 3: ci.draw_arc(c.position + Vector2.from_angle(c.heading) * 20.0, 26.0 + 22.0 * q + 30.0 * u, c.heading - 0.5, c.heading + 0.5, 10, Color(1, 1, 1, 0.9 * (1.0 - u)), 6.0)
		presents.draw_effects(ci, me)
		if me.back_t > 0.0:
			ci.draw_arc(c.position, 40.0 + 8.0 * sin(st_t * 16.0), 0, TAU, 32, Players.COLORS[i], 6.0)
		if state == "count" or me.back_t > 0.0:
			text(ci, c.position + Vector2(0, 72 if teams else 44), Players.NAMES[i], 26, Players.COLORS[i])
		elif state == "race" and not v.grow(-120.0).has_point(c.position) and int(st_t * 8.0) % 2 == 0:
			text(ci, (c.position + Vector2(0, -60)).clamp(v.position + Vector2(40, 130), v.end - Vector2(40, 40)), "!", 64, Color("ff3b3b"), Color.WHITE)

func _heart(ci: CanvasItem, p: Vector2, c: Color) -> void:
	ci.draw_circle(p + Vector2(-5, -3), 6.2, c)
	ci.draw_circle(p + Vector2(5, -3), 6.2, c)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-10.5, 0), p + Vector2(10.5, 0), p + Vector2(0, 11)]), c)

func _draw_hud(ci: Node2D) -> void:
	for a in addons: a.overlay(ci)
	if trial: trial.hud(ci)
	var w := 300.0
	var x0 := 960.0 - (w + 16.0) * n * 0.5 + 8.0
	for i in (0 if trial else n):
		var r := Rect2(x0 + i * (w + 16.0), 16, w, 74)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.07, 0.12, 0.85)
		sb.set_corner_radius_all(16)
		sb.border_color = Players.COLORS[i] if racers[i].car.alive else Color(0.4, 0.4, 0.45)
		sb.set_border_width_all(5)
		ci.draw_style_box(sb, r)
		text(ci, r.position + Vector2(82, 26), Players.NAMES[i], 28, Players.COLORS[i])
		if teams: Players.team_sign(ci, r.position + Vector2(w - 24, 56), Players.team(i), 13.0)
		var goal := target if rounds == 0 else rounds * 3
		if racers[i].car.alive:
			for h in Racer.HEARTS + int(racers[i].charm):
				_heart(ci, r.position + Vector2(52 + h * 30, 57), Color("ff5a6e") if h < racers[i].hearts else Color(1, 1, 1, 0.18))
		else:
			text(ci, r.position + Vector2(82, 57), "OUT", 22, Color("ff8a8a"))
		text(ci, r.position + Vector2(w - 90, 33), "%d/%d" % [racers[i].score, goal] if rounds == 0 else str(racers[i].score), 38)
		if state == "over" and racers[i].gained > 0:
			text(ci, r.position + Vector2(w - 34, 33), "+%d" % racers[i].gained, 32, Color("7dffa0"))
	luck.overlay(ci)
	if state == "bonus":
		ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.08, 0.05, 0.16, 0.8))
		text(ci, Vector2(960, 240), "BONUS STARS!", 120, Color("ffe66b"))
		for k in bonus.size():
			if st_t < 0.8 + k * 1.5: continue
			ci.draw_colored_polygon(Presents.star_shape(Vector2(360, 460 + k * 190), 74, 34), Color("ffc21f"))
			text(ci, Vector2(1040, 430 + k * 190), bonus[k].text, 62)
			text(ci, Vector2(1040, 505 + k * 190), "%s  +3" % Players.NAMES[bonus[k].who], 62, Players.COLORS[bonus[k].who])
	var lines: Array = []   # messages never cover each other or the banner
	for p in pops:
		if slow_t > 0.0: break
		var y: float = maxf(p.pos.y - p.t * 25.0, 262.0 if luck.event != "" and state == "race" else 160.0)
		while lines.any(func(q): return absf(q - y) < 54.0): y += 18.0
		lines.append(y)
		var half := ThemeDB.fallback_font.get_string_size(p.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x * 0.5 + 24.0
		text(ci, Vector2(clampf(p.pos.x, half, 1920.0 - half), y), p.s, 50, p.col)
	if state == "count":
		var left := ceili((2.4 if round_no == 1 else 1.5) - st_t)
		text(ci, Vector2(960, 420), str(maxi(left, 1)), 220, Color("ffe66b"))
		if round_no == 1:
			text(ci, Vector2(960, 200), trk.name + (" REVERSED" if backwards else "") + (" BY NIGHT" if night else "") + ("" if not sky else (" IN THE RAIN" if sky.kind == "rain" else " IN THE SNOW")), 80)
			if not trial: text(ci, Vector2(960, 940), "Keep up! Falling off the screen costs a heart.", 48)
		else:
			if rule != "": text(ci, Vector2(960, 640), RULES[rule], 100, Color("ff9ad8"))
			text(ci, Vector2(960, 200), "ROUND %d" % round_no if jackpot == 1 else "JACKPOT ROUND: DOUBLE POINTS!", 64 if jackpot == 1 else 84, Color.WHITE if jackpot == 1 else Color("ffe66b"))
	elif state == "race" and st_t < 0.7:
		text(ci, Vector2(960, 420), "GO!", 240, Color("7dffa0"))
	elif state == "race" and luck.event == "" and st_t > SUDDEN and st_t < SUDDEN + 2.5:
		text(ci, Vector2(960, 200), "NO MORE RESPAWNS!", 64, Color("ff6b6b"))
	if teams:
		for k in 2:
			var tx := 165 if k == 0 else 1755
			Players.team_sign(ci, Vector2(30 if k == 0 else 1890, 122), k, 20.0)
			text(ci, Vector2(tx, 34), Players.TEAM_NAME[k], 34, Players.TEAM_COL[k])
			text(ci, Vector2(tx, 76), "%d%s" % [_team_score(k), " / %d" % target if rounds == 0 else ""], 40, Players.TEAM_COL[k])
	if lucky and state == "race" and st_t > LUCKY_CAP - 5.0:
		text(ci, Vector2(960, 330), str(ceili(LUCKY_CAP - st_t)), 170, Color("ffe66b"))
	if state == "over": _draw_photo(ci)
	if state == "over" and slow_t <= 0.0:
		text(ci, Vector2(960, 260), Players.NAMES[last_winner] + " WINS THE ROUND!", 96, Players.COLORS[last_winner])
