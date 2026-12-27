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
var band: Array[float] = []     # catch-up help of each car, 0.28 = 28 % faster
var gates: Array = []           # barrier of each shortcut {p, d, shut 0..1, closing}
var gate_told := false
var size: Array[float] = []     # eased size of each car: giant, tiny rounds
var on_cut: Array[int] = []     # which shortcut a car is on, -1 = none
var bot_cut: Array[int] = []    # the one a bot has decided to take
const RULES = {"ice": "THE ROAD IS ICE!", "giant": "EVERYBODY IS HUGE!", "moon": "MOON JUMPS!", "rockets": "ROCKETS FOR EVERYONE!", "turbo": "TURBO ROUND!", "tiny": "TINY TINY RACERS!"}
var rule := ""                  # this round's silly rule
const Trial = preload("res://games/trial.gd")
var trial = null                # practice mode, see trial.gd
var haz_on := false
const Tiles = preload("res://games/tiles.gd")
const Bees = preload("res://games/bees.gd")
var bees = null
const Hazards = preload("res://games/hazards.gd")
var haz: Node2D                 # trams, sprinkler, enlarger flash...
const PTS = {4: [3, 2, 1, 0], 3: [3, 1, 0], 2: [2, 0], 1: [1]}
const Features = preload("res://games/features.gd")
const GRAVITY = 1500.0
const HALF = Vector2(960, 540)
const HEARTS = 3
const AWAY = 1.1          # seconds until a left-behind car is back
const SUDDEN = 22.0       # from here on: no more respawns
const ROUND_CAP = 45.0
const LUCKY_CAP = 32.0    # with luck on: whoever is ahead when the clock hits zero

var trk: Dictionary
var pts: PackedVector2Array
var np := 0
var cars: Array[Car] = []
var prog: Array[int] = []       # progress in 20 px samples, laps included
var item: Array[String] = []
var fall_t: Array[float] = []
var stuck_t: Array[float] = []
var lost_t: Array[float] = []
var bot_off: Array[float] = []
var bot_skill: Array[float] = []
var bot_item_t: Array[float] = []
var score: Array[int] = []
var hearts: Array[int] = []
var away: Array[bool] = []      # left behind, waiting to drop back in (fall_t counts down)
var back_t: Array[float] = []   # just returned: show the name
var pops: Array = []            # {pos (screen), s, col, t}
var no_human_t := 0.0
var clock := 0.0
var backwards := false
const SLOW = 1.1                # seconds of slow motion when a round is won
var slow_t := 0.0
var photo: ImageTexture = null  # the winning moment
var photo_t := 0.0
var teams := false              # 2 v 2, see Players.team()
var drift_t: Array[float] = []  # how long the current slide has lasted
var honk_t: Array[float] = []   # counts down after a honk
var big_t: Array[float] = []    # giant
var bubble: Array[bool] = []    # blocks the next hit
var hook_t: Array[float] = []   # being pulled towards hook_to
var hook_to: Array[int] = []
var sky = null                  # Weather node or null; opts.weather = rain / snow / none forces it
var night := false              # opts.night = 1 / 0 forces it
var luck := true                # opts.luck = 0 turns off events, wild presents and bonus stars
var charm: Array[bool] = []     # Lucky Charm chosen in the lobby
var star_t: Array[float] = []   # invincible
var zap_t: Array[float] = []    # slowed down
var stats: Array = []           # per player, for the bonus stars
var event := ""
var event_t := 0.0              # counts down to the event, then its banner fades
var next_event := 8.0
var paw := Vector2.ZERO
var paw_t := 0.0
var sleigh := {}                # {t, k0}: flies along the road from sample k0
var falling: Array = []         # presents on their way down {pos, t}
var jackpot := 1                # this round's points are multiplied by this
var bonus: Array = []           # [{who, text}] at the end of the match
const EVENTS = {"cat": "WATCH OUT, LEADER: CAT!", "shuffle": "EVERYBODY SWAPS PLACES!", "gifts": "PRESENTS FOR EVERYONE!", "last": "LUCKY STAR FOR THE LAST!", "turbo": "TURBO TIME!", "santa": "HO HO HO! CATCH THE PRESENTS!", "ufo": "LEADER: DODGE THE BEAM!", "police": "POLICE! THEY WANT THE LEADER!"}
const ITEMS = {"boost": ["TURBO", "A burst of speed"], "rocket": ["ROCKET", "Hits the next car ahead"], "oil": ["OIL", "Drops a slippery patch behind you"],
	"star": ["STAR", "Fast, and nothing can stop you"], "zap": ["LIGHTNING", "Slows everybody ahead"], "swap": ["SWAP", "Change places with the leader"],
	"giant": ["GIANT", "Grow and flatten the others"], "bubble": ["BUBBLE", "Blocks the next hit"], "hook": ["HOOK", "Pulls you to the next car ahead"]}
var name_t: Array[float] = []   # shows the present's name
const BONUS = {"falls": "MOST FALLS", "hits": "UNLUCKIEST DRIVER", "air": "LONGEST FLIGHT", "gifts": "PRESENT HUNTER", "bumps": "BUMPER CAR"}
var alt: Array[float] = []      # height above the road (jumps)
var valt: Array[float] = []
var gained: Array[int] = []
var out_order: Array[int] = []  # first eliminated first
var boxes: Array = []           # {pos, t}
var oils: Array = []            # {pos, owner, t}
var rockets: Array = []         # {pos, dir, k, owner, target, t}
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

func _ready() -> void:
	var ti := int(str(opts.get("track", -1)))
	var solo := opts.has("trial")
	haz_on = Opt.on("hazards") and not solo
	backwards = not solo and Opt.on("reverse") and randf() < 0.25
	if opts.has("reverse"): backwards = int(opts.reverse) == 1   # tools/demo.gd
	trk = Features.decorate(Tracks.get_track(ti if ti >= 0 else randi() % Tracks.count(), backwards))
	target = int(str(opts.get("target", 9)))
	rounds = int(str(opts.get("rounds", 0)))
	luck = str(opts.get("luck", 1)) != "0" and Opt.on("luck") and not solo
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
	once.call(Features.draw_deck_shadow, 2)
	once.call(Features.draw_deck, 4)
	for i in n:
		var c := Car.new()
		c.idx = i
		c.feel()
		c.z_index = 3
		add_child(c)
		cars.append(c)
		prog.append(0); item.append(""); fall_t.append(0.0); stuck_t.append(0.0); lost_t.append(0.0)
		bot_off.append(0.0); bot_skill.append(0.9); bot_item_t.append(1.0); score.append(0); gained.append(0)
		hearts.append(HEARTS); away.append(false); back_t.append(0.0); alt.append(0.0); valt.append(0.0); star_t.append(0.0); zap_t.append(0.0)
		band.append(0.0); size.append(1.0); glide.append({}); on_cut.append(-1); bot_cut.append(-1)
		name_t.append(0.0); drift_t.append(0.0); honk_t.append(0.0); big_t.append(0.0); bubble.append(false); hook_t.append(0.0); hook_to.append(0)
		charm.append(bool(Players.roster[i].get("charm", false)))
		stats.append({"falls": 0.0, "hits": 0.0, "air": 0.0, "gifts": 0.0, "bumps": 0.0})
	Painter.make(self, _draw_fx, 7)
	for k in trk.items:
		var side := _dir(k).orthogonal()
		for o in [-0.27, 0.0, 0.27]:
			boxes.append({"pos": pts[k] + side * o * float(trk.width), "t": 0.0})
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
		boxes.clear()
	_start_round(0)
	cam.position = _cam_target()

func _dir(k: int) -> Vector2:
	return (pts[posmod(k + 1, np)] - pts[posmod(k - 1, np)]).normalized()

func _straightness(k: int) -> float:
	return minf(_dir(k - 12).dot(_dir(k)), _dir(k).dot(_dir(k + 14)))

func _level(i: int) -> int:
	return 1 if Features.on_deck(trk, prog[i]) else 0

func _start_ok(k: int) -> bool:
	for j in trk.jumps:
		if posmod(k + 14 - j.i, np) < 24 + int(j.after): return false
	return trk.over.is_empty() or posmod(k + 24 - trk.over.mid, np) > 48

func _start_round(from: int) -> void:
	if sky: sky.reset()
	if bees: bees.reset()
	if guests: guests.reset()
	if haz_on: haz.reset()
	round_no += 1
	start_i = from
	for step in 60:   # don't start in the middle of a corner
		if _straightness(from + step) > 0.94 and _start_ok(from + step):
			start_i = from + step
			break
	var order := range(n)
	order.sort_custom(func(a, b): return score[a] < score[b] if score[a] != score[b] else (a * 7 + round_no) % n < (b * 7 + round_no) % n)
	for slot in n:
		var i: int = order[slot]
		var k := start_i - 5 * (slot / 2) - 3
		var d := _dir(k)
		cars[i].setup(i, pts[posmod(k, np)] + d.orthogonal() * (48.0 if slot % 2 else -48.0), d.angle())
		prog[i] = k + np * 4
		item[i] = ""
		fall_t[i] = 0.0; stuck_t[i] = 0.0; lost_t[i] = 0.0
		bot_off[i] = randf_range(-55, 55)
		bot_skill[i] = float(Players.roster[i].get("skill", randf_range(0.86, 0.97)))
		gained[i] = 0
		hearts[i] = HEARTS + int(charm[i])
		star_t[i] = 0.0
		zap_t[i] = 0.0
		big_t[i] = 0.0; bubble[i] = false; hook_t[i] = 0.0
		away[i] = false
		size[i] = 1.0; glide[i] = {}; band[i] = 0.0; on_cut[i] = -1; bot_cut[i] = -1
		back_t[i] = 0.0
		alt[i] = 0.0
		valt[i] = 0.0
		cars[i].z_index = 3
	var lead := order.back() as int   # alone in front? Then this car wears the crown.
	for i in n:
		cars[i].crown = n > 1 and i == lead and score[lead] > score[order[-2]]
		cars[i].queue_redraw()
	out_order.clear()
	pops.clear()
	event = ""
	paw_t = 0.0
	sleigh = {}
	falling.clear()
	swap = {}
	boxes = boxes.filter(func(q): return not q.has("life"))
	next_event = randf_range(5.0, 8.0)
	jackpot = 2 if luck and round_no > 1 and randf() < 0.35 else 1
	rule = RULES.keys().pick_random() if Opt.on("crazy") and round_no > 1 and randf() < 0.34 else ""
	rule = str(opts.get("rule", rule))   # tools/demo.gd
	no_human_t = 0.0
	oils.clear()
	rockets.clear()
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
			for c in cars:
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

func _mates(a: int, b: int) -> bool:
	return teams and Players.team(a) == Players.team(b)

func _team_score(k: int) -> int:
	var s := 0
	for i in n:
		if Players.team(i) == k: s += score[i]
	return s

## Best first. With teams both winners come before both losers.
func _ranked() -> Array:
	var order := range(n)
	var side := [0, 0]
	if teams: side = [_team_score(0), _team_score(1)]
	var best := 0 if side[0] > side[1] or side[0] == side[1] and Players.team(last_winner % 4) == 0 else 1
	order.sort_custom(func(a, b):
		if teams and Players.team(a) != Players.team(b): return Players.team(a) == best
		return score[a] > score[b] if score[a] != score[b] else (a == last_winner if (a == last_winner) != (b == last_winner) else a < b))
	return order

func _after_round() -> void:
	var order := _ranked()
	var top: int = score[order[0]]
	var tied := n > 1 and score[order[1]] == top
	if teams:
		top = maxi(_team_score(0), _team_score(1))
		tied = _team_score(0) == _team_score(1)
	if (rounds > 0 and round_no >= rounds) or (rounds == 0 and top >= target and not tied) or round_no >= 25:
		if luck and rounds == 0 and n > 1: _bonus_stars()
		else: finish(order)
	else:
		_start_round(posmod(prog[last_winner], np))

func _final_order() -> Array:
	return _ranked()

## Mario Party style: two surprise awards, worth 3 points each.
func _bonus_stars() -> void:
	var kinds: Array = BONUS.keys()
	kinds.shuffle()
	for k: String in kinds:
		var best := 0
		for i in n:
			if stats[i][k] > stats[best][k]: best = i
		if stats[best][k] <= 0.0 or bonus.any(func(b): return b.who == best): continue
		bonus.append({"who": best, "text": BONUS[k]})
		score[best] += 3
		if bonus.size() == 2: break
	state = "bonus"
	st_t = 0.0
	Sfx.play("win", -4)

func _events(dt: float) -> void:
	paw_t = maxf(0.0, paw_t - dt)
	_sleigh(dt)
	if event != "":
		var before := event_t
		event_t -= dt
		if before > 0.0 and event_t <= 0.0: _do_event()
		if event_t < -1.2: event = ""
	elif st_t > next_event and _alive().size() > 1:
		event = EVENTS.keys().filter(func(e): return (e != "santa" or Opt.on("santa")) and (guests or not e in ["ufo", "police"])).pick_random()
		event = str(opts.get("event", event))   # tools/demo.gd
		event_t = 1.3
		turn_by = randi() % 3
		swap = {}
		next_event = st_t + randf_range(7.0, 10.0)
		Sfx.play("beep", 0, 1.5)

func _sleigh_pos(t: float) -> Vector2:
	var k := int(sleigh.k0) + int(t * 26.0)
	return pts[posmod(k, np)].lerp(pts[posmod(k + 1, np)], fmod(t * 26.0, 1.0))

func _sleigh(dt: float) -> void:
	for b in boxes.filter(func(q): return q.has("life")): b.life -= dt
	boxes = boxes.filter(func(q): return not q.has("life") or q.life > 0.0 and q.t <= 0.0)
	for f in falling:
		f.t += dt
		if f.t >= 0.7:
			boxes.append({"pos": f.pos, "t": 0.0, "life": 11.0})
			_puff(f.pos, 5, Color.WHITE, 120)
	falling = falling.filter(func(f): return f.t < 0.7)
	if sleigh.is_empty(): return
	var was: float = sleigh.t
	sleigh.t += dt
	if int(was / 0.28) != int(sleigh.t / 0.28) and sleigh.t < 3.2:
		var k := int(sleigh.k0) + int(sleigh.t * 26.0)
		var free: bool = trk.jumps.all(func(j): return j.gap <= 0.0 or posmod(k + 4 - j.i, np) > int(j.after) + 8)
		if free: falling.append({"pos": _sleigh_pos(sleigh.t) + _dir(k).orthogonal() * randf_range(-0.34, 0.34) * float(trk.width), "t": 0.0})
		Sfx.play("pick", -14, 1.8)
	if sleigh.t > 3.8: sleigh = {}

func _draw_sleigh(ci: Node2D) -> void:
	for f in falling:
		var h: float = 150.0 * (1.0 - pow(f.t / 0.7, 2.0))
		ci.draw_circle(f.pos, 16.0, Color(0, 0, 0, 0.2))
		ci.draw_rect(Rect2(f.pos + Vector2(-17, -17 - h), Vector2(34, 34)), Color("ff4fa0"))
		ci.draw_rect(Rect2(f.pos + Vector2(-4, -17 - h), Vector2(8, 34)), Color("ffe07a"))
	if sleigh.is_empty(): return
	for q in range(3, -1, -1):   # shadow of the whole team, then sleigh and reindeer
		var tt := maxf(0.0, sleigh.t + q * 0.16)
		ci.draw_circle(_sleigh_pos(tt) + Vector2(60, 90), 30.0, Color(0, 0, 0, 0.16))
	var up := Vector2(0, -60)
	var at := _sleigh_pos(sleigh.t) + up
	for q in range(1, 4):
		var p := _sleigh_pos(sleigh.t + q * 0.17) + up + Vector2(0, 8.0 * sin(clock * 9.0 + q * 1.6))
		var a := (_sleigh_pos(sleigh.t + q * 0.17 + 0.08) - _sleigh_pos(sleigh.t + q * 0.17)).angle()
		ci.draw_line(at, p, Color("7a2a2a"), 4.0)
		ci.draw_set_transform(p, a, Vector2.ONE * 1.2)
		for y in [-7.0, 7.0]:
			ci.draw_line(Vector2(-14, y), Vector2(-22 + 8 * sin(clock * 14.0 + q), y * 1.7), Color("5a3a20"), 5.0)
			ci.draw_line(Vector2(12, y), Vector2(20 + 8 * sin(clock * 14.0 + q + 2.0), y * 1.7), Color("5a3a20"), 5.0)
			ci.draw_line(Vector2(28, y * 0.5), Vector2(20, y * 2.4), Color("d9b98a"), 3.5)
			ci.draw_line(Vector2(24, y * 1.5), Vector2(30, y * 2.2), Color("d9b98a"), 3.0)
		ci.draw_circle(Vector2(-10, 0), 11.0, Color("8a5a34"))
		ci.draw_circle(Vector2(6, 0), 11.0, Color("8a5a34"))
		ci.draw_circle(Vector2(28, 0), 8.5, Color("9a6a40"))
		ci.draw_circle(Vector2(37, 0), 4.5, Color("ff3b30") if q == 3 else Color("2a2020"))
		if q == 3: ci.draw_circle(Vector2(37, 0), 11.0, Color(1, 0.3, 0.2, 0.35))
	ci.draw_set_transform(at, (_sleigh_pos(sleigh.t + 0.1) - _sleigh_pos(sleigh.t)).angle(), Vector2.ONE * 1.35)
	for y in [-19.0, 19.0]: ci.draw_line(Vector2(-34, y), Vector2(38, y), Color("ffcf3a"), 5.0)
	ci.draw_rect(Rect2(-32, -17, 60, 34), Color("a81e2a"))
	ci.draw_rect(Rect2(-28, -13, 52, 26), Color("d2333c"))
	ci.draw_circle(Vector2(-17, 0), 14.0, Color("8a5a2a"))   # the sack
	for q in [[-24, -6, "3fd673"], [-13, 6, "38a0ff"], [-19, 5, "ffc928"]]: ci.draw_rect(Rect2(q[0], q[1], 9, 9), Color(q[2]))
	ci.draw_circle(Vector2(10, 0), 11.0, Color("e23a42"))
	ci.draw_circle(Vector2(15, 0), 8.0, Color.WHITE)
	ci.draw_circle(Vector2(12, 0), 6.5, Color("e23a42"))
	ci.draw_circle(Vector2(3, 0), 3.5, Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO)

# ---- changing places: everybody involved flashes first, then flies over in an arc
var swap := {}                  # a swap present that is about to happen {a, b, t}
var glide: Array = []           # per car: {} or {from, k (road position it flies to), lat, v, t}
var turn_by := 1
const FLIGHT = 0.75

func _swap_plan(up: Array) -> Dictionary:
	var plan := {}
	for q in up.size(): plan[up[q]] = up[(q + 1 + turn_by % maxi(1, up.size() - 1)) % up.size()]
	return plan

func _slot(i: int) -> Dictionary:
	var c := cars[i]
	var v := maxf(200.0, c.vel.length())
	var k := prog[i] + v * FLIGHT / 20.0   # the place keeps moving while you fly
	for j in trk.jumps:   # never land on a ramp or in a hole
		var past := posmod(int(k) + 7 - j.i, np)
		if past < 7 + int(j.after): k += int(j.after) - (past - 7)
	return {"k": k, "v": v, "lat": clampf((c.position - pts[posmod(prog[i], np)]).dot(_dir(prog[i]).orthogonal()), -70.0, 70.0)}

func _start_glide(i: int, slot: Dictionary) -> void:
	glide[i] = slot.merged({"from": cars[i].position, "h": cars[i].heading, "t": 0.0})
	cars[i].spin_t = 0.0
	hook_t[i] = 0.0
	bot_cut[i] = -1
	on_cut[i] = -1

func _glide(i: int, dt: float) -> void:
	var g: Dictionary = glide[i]
	var c := cars[i]
	g.t += dt
	var k := int(g.k)
	var to: Vector2 = pts[posmod(k, np)] + _dir(k).orthogonal() * float(g.lat)
	var f := smoothstep(0.0, 1.0, g.t / FLIGHT)
	c.position = (g.from as Vector2).lerp(to, f)
	c.heading = lerp_angle(g.h, _dir(k).angle(), f)
	c.rotation = c.heading
	c.immune_t = maxf(c.immune_t, 0.6)
	c.scale = Vector2.ONE * size[i] * (1.0 + 0.7 * sin(PI * f))
	c.z_index = 7
	if randf() < 0.7: _puff(c.position, 1, Players.COLORS[i], 40)
	if g.t < FLIGHT: return
	prog[i] = k
	c.vel = _dir(k) * float(g.v)
	c.z_index = 3
	back_t[i] = 1.3
	lost_t[i] = 0.0
	glide[i] = {}
	_puff(c.position, 8, Players.COLORS[i], 200)

func _swaps(dt: float) -> void:
	if swap.is_empty(): return
	var a: int = swap.a
	var b: int = swap.b
	var ok := func(i): return cars[i].alive and not away[i] and fall_t[i] <= 0.0 and glide[i].is_empty()
	if not ok.call(a) or not ok.call(b):
		swap = {}
		return
	swap.t -= dt
	if swap.t > 0.0 or alt[a] > 0.0 or alt[b] > 0.0: return
	var sa := _slot(a)
	_start_glide(a, _slot(b))
	_start_glide(b, sa)
	swap = {}
	Sfx.play("go", -3, 1.5)

## Blinking rings, faster and faster, with a dotted line to where each car is going.
func _draw_warning(ci: Node2D) -> void:
	var who := {}
	var left := 1.0
	if not swap.is_empty():
		who = {swap.a: swap.b, swap.b: swap.a}
		left = maxf(swap.t, 0.0)
	elif event != "" and event_t > 0.0 and state == "race":
		left = event_t
		var up := _movable()
		if event == "shuffle": who = _swap_plan(up)
		elif event == "turbo":
			for i in up: who[i] = i
		elif event == "cat" and up.size() > 0: who = {up[0]: up[0]}
	var on := fmod(left * (4.0 + 6.0 * (1.0 - minf(left, 1.0))), 1.0) < 0.55
	for i in who:
		var p := cars[i].position
		var q := cars[who[i]].position
		var col: Color = Players.COLORS[i]
		if on:
			ci.draw_arc(p, 50.0, 0, TAU, 32, Color.WHITE, 11.0)
			ci.draw_arc(p, 50.0, 0, TAU, 32, col, 6.0)
		var ln := p.distance_to(q)
		if ln < 110.0: continue
		var d := (q - p) / ln
		var side := d.orthogonal() * 12.0
		var x := 60.0 + fmod(clock * 160.0, 34.0)
		while x < ln - 55.0:
			ci.draw_circle(p + d * x + side, 6.0, Color(col, 0.85))
			x += 34.0

## Why is that car so fast (or slow)? Ring = time left, flames = turbo, wind = catching up, blue drops = slowed.
func _draw_speed(ci: Node2D) -> void:
	for i in n:
		var c := cars[i]
		if not c.alive or away[i] or fall_t[i] > 0.0 or not glide[i].is_empty(): continue
		var f := Vector2.from_angle(c.heading)
		var s := f.orthogonal()
		var z := c.scale.x
		var ring := [0.0, Color.WHITE]
		if star_t[i] > 0.0: ring = [star_t[i] / 4.0, Color.from_hsv(fmod(clock, 1.0), 0.6, 1.0)]
		elif big_t[i] > 0.0: ring = [big_t[i] / 4.0, Color("2fd06a")]
		elif zap_t[i] > 0.0: ring = [zap_t[i] / 2.2, Color("5aa0ff")]
		elif c.boost_t > 0.0: ring = [c.boost_t / 1.2, Color("ffb01f")]
		if ring[0] > 0.0:
			ci.draw_arc(c.position, 42.0 * z, 0, TAU, 32, Color(0.08, 0.07, 0.12, 0.45), 8.0)
			ci.draw_arc(c.position, 42.0 * z, -PI * 0.5, -PI * 0.5 + TAU * minf(ring[0], 1.0), 32, ring[1], 6.0)
		if zap_t[i] > 0.0 and star_t[i] <= 0.0:
			for q in 3: ci.draw_circle(c.position + Vector2(-22 + q * 22, -34.0 + fmod(clock * 60.0 + q * 17.0, 34.0)) * z, 5.0, Color("8cc4ff"))
		if c.push > 0.05:   # two flames
			var ln := (34.0 + 12.0 * sin(clock * 50.0 + i)) * c.push * z
			for y in [-9.0, 9.0]:
				var a: Vector2 = c.position - f * 28.0 * z + s * y * z
				ci.draw_colored_polygon(PackedVector2Array([a + s * 8.0 * z, a - f * (ln + 14.0), a - s * 8.0 * z]), Color("ff6a1f"))
				ci.draw_colored_polygon(PackedVector2Array([a + s * 4.5 * z, a - f * (ln * 0.6 + 6.0), a - s * 4.5 * z]), Color("ffe66b"))
		elif band[i] > 0.03 and c.vel.length() > 250.0:   # wind, longer and denser with more help
			var k := clampf(band[i] / 0.24, 0.0, 1.0)
			for q in 2 + int(k * 4.0):
				var x := fmod(clock * 260.0 + q * 47.0, 90.0)
				var at := c.position + s * (-24.0 + 48.0 * fmod(q * 0.37, 1.0)) * z - f * (24.0 + x)
				ci.draw_line(at, at - f * (14.0 + 34.0 * k), Color(1, 1, 1, (0.35 + 0.5 * k) * (1.0 - x / 90.0)), 4.0)

func _movable() -> Array:
	var up := _alive().filter(func(i): return fall_t[i] <= 0.0 and alt[i] <= 0.0 and glide[i].is_empty())
	up.sort_custom(func(a, b): return prog[a] > prog[b])
	return up

func _do_event() -> void:
	var up := _movable()
	if up.size() < 2: return
	match event:
		"cat":
			var c := cars[up[0]]
			paw = c.position
			paw_t = 0.6
			_hit(up[0], 1.0)
			c.vel *= 0.25
			_puff(c.position, 14, Color("f2b27a"), 260)
			shake = 14.0
			Sfx.play("splat")
		"shuffle":
			var plan := _swap_plan(up)
			var slots := {}
			for i in up: slots[i] = _slot(i)
			for i in up: _start_glide(i, slots[plan[i]])
			Sfx.play("go", -3, 1.4)
		"gifts":
			for i in up:
				if item[i] == "": _give_item(i)
		"last":
			_star(up[-1])
		"ufo", "police":
			if guests: guests.start(event)
		"santa":
			sleigh = {"t": 0.0, "k0": prog[up[0]] + 6}
			Sfx.play("win", -8, 1.3)
		"turbo":
			for q in up.size(): cars[up[q]].boost_t = 1.2
			Sfx.play("boost")

func _star(i: int) -> void:
	star_t[i] = 4.0
	Sfx.play("win", -6, 1.5)

## Spin a car unless it is protected.
func _hit(i: int, t: float) -> bool:
	if star_t[i] > 0.0 or big_t[i] > 0.0: return false
	if Players.princess(i):   # nothing makes a princess spin
		_puff(cars[i].position, 4, Color("ff9cd2"), 200)
		return false
	if bubble[i] and cars[i].immune_t <= 0.0:
		bubble[i] = false
		cars[i].immune_t = 1.0
		_puff(cars[i].position, 16, Color(0.7, 0.92, 1.0, 0.9), 260)
		Sfx.play("pop", -2, 1.4)
		return false
	if cars[i].spin(t * (0.6 if charm[i] else 1.0)):
		stats[i].hits += 1.0
		return true
	return false

func _alive() -> Array:
	return range(n).filter(func(i): return cars[i].alive)

func _leader() -> int:
	var best := -1
	for i in n:
		if cars[i].alive and fall_t[i] <= 0.0 and (best < 0 or prog[i] > prog[best]):
			best = i
	return best

func _cam_target() -> Vector2:
	var l := _leader()
	if l < 0: return cam.position
	if slow_t > 0.0: return cars[last_winner].position
	var sum := Vector2.ZERO
	var cnt := 0
	for i in n:
		if cars[i].alive and fall_t[i] <= 0.0:
			sum += cars[i].position
			cnt += 1
	return cars[l].position.lerp(sum / cnt, 0.38) + _dir(prog[l] + 14) * Vector2(270, 210)   # look into the next corner

func _move_cam(dt: float) -> void:
	cam.position = cam.position.lerp(_cam_target(), 1.0 - exp(-4.5 * dt))
	# Fit everybody in; never zoom in closer than 1.0 so the next corner stays visible.
	var z := 1.0
	for i in n:
		if cars[i].alive and fall_t[i] <= 0.0:
			var o := (cars[i].position - cam.position).abs() + Vector2(150, 150)
			z = minf(z, minf(HALF.x / o.x, HALF.y / o.y))
	z = maxf(z, 0.72 if st_t < SUDDEN or state != "race" else 0.85)
	if state == "over":
		z = 1.75 if slow_t > 0.0 else 1.3
	var zz := lerpf(cam.zoom.x, z, 1.0 - exp(-3.0 * dt))
	cam.zoom = Vector2(zz, zz)
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake

func _view() -> Rect2:
	var h := HALF / cam.zoom.x
	return Rect2(cam.position - h, h * 2.0)

func _race(dt: float) -> void:
	if luck:
		_events(dt)
		if st_t > LUCKY_CAP - 5.0 and int(st_t) != int(st_t - dt): Sfx.play("beep", -4)
	var lead := _leader()
	var lead_prog := prog[lead] if lead >= 0 else 0
	for i in n:
		var c := cars[i]
		if not c.alive: continue
		back_t[i] = maxf(0.0, back_t[i] - dt)
		big_t[i] = maxf(0.0, big_t[i] - dt)
		size[i] = lerpf(size[i], (1.9 if big_t[i] > 0.0 else 1.0) * {"giant": 1.6, "tiny": 0.75}.get(rule, 1.0), 1.0 - exp(-6.0 * dt))
		if not glide[i].is_empty():
			_glide(i, dt)
			continue
		if away[i]:
			fall_t[i] -= dt
			if fall_t[i] <= 0.0: _rejoin(i)
			continue
		if fall_t[i] > 0.0:
			fall_t[i] -= dt
			c.scale = Vector2.ONE * size[i] * clampf(fall_t[i] / 0.7, 0.05, 1.0)
			c.rotation += 9.0 * dt
			if fall_t[i] <= 0.0:
				if _view().grow(-60.0).has_point(pts[posmod(prog[i], np)]): _respawn(i)
				else: _rejoin(i)
			continue
		_drive_car(i, dt, lead_prog)
	_swaps(dt)
	_barriers(dt)
	if Opt.on("engines"): _engines()
	for a in n:
		for b in range(a + 1, n):
			if cars[a].alive and cars[b].alive and fall_t[a] <= 0.0 and fall_t[b] <= 0.0 and glide[a].is_empty() and glide[b].is_empty() and _level(a) == _level(b) and absf(alt[a] - alt[b]) < 30.0:
				var hit := Car.collide(cars[a], cars[b], 1.1, {"giant": 1.5, "tiny": 0.8}.get(rule, 1.0))
				if (big_t[a] > 0.0) != (big_t[b] > 0.0) and cars[a].position.distance_to(cars[b].position) < 72.0:
					var small := b if big_t[a] > 0.0 else a
					if _hit(small, 0.9):
						cars[small].vel += (cars[small].position - cars[a + b - small].position).normalized() * 260.0
						Sfx.play("splat", -4, 0.8)
				if hit > 0.0 and absf(star_t[a]) + absf(star_t[b]) > 0.0 and (star_t[a] > 0.0) != (star_t[b] > 0.0):
					_hit(b if star_t[a] > 0.0 else a, 0.9)
				if hit > 90.0:
					stats[a].bumps += 1.0
					stats[b].bumps += 1.0
					Sfx.play("bump", clampf(hit / 40.0 - 14.0, -14, 0), randf_range(0.85, 1.15))
					_puff((cars[a].position + cars[b].position) * 0.5, 4, Color(1, 1, 0.8, 0.9), 120)
					shake = maxf(shake, minf(hit / 60.0, 9.0))
	_items(dt)
	if sky: sky.step(dt)
	if bees: bees.step(dt)
	if guests: guests.step(dt)
	if haz_on: haz.step(dt)
	if trial:
		st_t = minf(st_t, 9.0)   # no sudden death
		hearts[0] = HEARTS
		trial.step(dt)
		return
	# Elimination: off the screen
	var v := _view().grow(26.0)
	var gone := _alive().filter(func(i): return fall_t[i] <= 0.0 and glide[i].is_empty() and not v.has_point(cars[i].position) and i != lead)
	gone.sort_custom(func(a, b): return prog[a] < prog[b])
	for i in gone:
		if _alive().size() > 1: _left_behind(i)
	var humans := range(n).filter(func(i): return not Players.is_bot(i))
	if humans.size() > 0 and humans.all(func(i): return not cars[i].alive): no_human_t += dt
	if st_t > (LUCKY_CAP if luck else ROUND_CAP) or no_human_t > 1.8:   # time's up, or only bots left: decide it now
		var rest := _alive()
		rest.sort_custom(func(a, b): return prog[a] < prog[b] if luck or hearts[a] == hearts[b] else hearts[a] < hearts[b])
		while rest.size() > 1: _eliminate(rest.pop_front())
	if _alive().size() <= 1: _end_round()

## Shortcuts are for catching up: the barrier drops in front of the leader and opens again behind them.
func _barriers(dt: float) -> void:
	var l := _leader()
	for q in gates.size():
		var g: Dictionary = gates[q]
		var past := posmod(prog[l] - int(trk.cuts[q].i) + 45, np) if l >= 0 else 999
		var want := n > 1 and past < 50 and on_cut[l] != q
		if want and not g.closing:
			if _view().has_point(g.p): Sfx.play("beep", -12, 0.8)
			if not gate_told and _view().has_point(g.p):
				gate_told = true
				pops.append({"pos": _screen(g.p), "s": "SHORTCUT: NOT FOR THE LEADER", "col": Color("ffe66b"), "t": 0.0})
		g.closing = want
		g.shut = move_toward(g.shut, 1.0 if want else 0.0, 2.6 * dt)
		if g.shut < 0.75: continue
		var s: Vector2 = (g.d as Vector2).orthogonal() * (Shortcuts.WIDE * 0.5 + 16.0)
		for i in n:
			if cars[i].alive and not away[i] and fall_t[i] <= 0.0 and alt[i] <= 0.0 and cars[i].hit_static(g.p - s, g.p + s, 9.0) > 90.0:
				Sfx.play("bump", -5, 0.9)
				_puff(cars[i].position, 5, Color("fff4dc"), 120)

func _engines() -> void:
	var slide := 0.0
	for i in n:
		var c := cars[i]
		if not c.alive or away[i] or fall_t[i] > 0.0: continue
		var low := 1.0 / sqrt(c.mass)   # the bus growls, the duck buzzes
		Sfx.engine(i, (0.55 + c.vel.length() / 640.0 * 1.05 + (0.35 if c.boost_t > 0.0 else 0.0) + (0.3 if alt[i] > 0.0 else 0.0)) * low, -27.0 if Players.is_bot(i) else -22.0)
		if alt[i] <= 0.0: slide = maxf(slide, 400.0 if c.spin_t > 0.0 and c.vel.length() > 120.0 else c.slip())
	if slide > 190.0 and not (sky and sky.kind == "snow"): Sfx.engine(4, 0.8 + slide / 900.0, lerpf(-40.0, -25.0, clampf((slide - 190.0) / 200.0, 0.0, 1.0)))

func _drive_car(i: int, dt: float, lead_prog: int) -> void:
	var c := cars[i]
	# Progress: nearest centreline sample close to where we were
	var best := 0
	var bd := INF
	for o in range(-30, 41):
		var d2 := c.position.distance_squared_to(pts[posmod(prog[i] + o, np)])
		if d2 < bd:
			bd = d2
			best = o
	prog[i] += best
	var deck := Features.on_deck(trk, prog[i])
	c.z_index = 6 if alt[i] > 0.0 else (5 if deck else 3)
	if alt[i] > 0.0 or valt[i] > 0.0:
		_fly(i, dt)
		return
	var road_d := sqrt(bd)
	var half := float(trk.width) * 0.5
	if road_d > half + 10.0:   # maybe on another piece of road
		for k in range(0, np, 2):
			road_d = minf(road_d, c.position.distance_to(pts[k]))
	lost_t[i] = lost_t[i] + dt if sqrt(bd) > 520.0 else 0.0
	var sp := 1.0
	var gr := 1.0
	on_cut[i] = -1
	if road_d > half - 6.0:
		for q in trk.cuts.size():
			var cut: Dictionary = trk.cuts[q]
			if posmod(prog[i] - int(cut.i) + 12, np) > int(cut.n) + 24: continue
			var w := Shortcuts.at(cut, c.position)
			if w[1] > Shortcuts.WIDE * 0.5 + 6.0: continue
			on_cut[i] = q
			# the trail has its own progress, from the road sample it leaves to the one it joins
			var lap := prog[i] - posmod(prog[i] - int(cut.i) + 12, np) + 12
			prog[i] = lap + int(float(w[0]) * int(cut.n))
			lost_t[i] = 0.0
	if on_cut[i] >= 0: pass   # as good as the road
	elif road_d > half + 10.0:
		sp = c.offroad
		gr = 0.8
		if c.vel.length() > 200.0 and randf() < 0.25:
			_puff(c.position, 1, Color(0.9, 0.85, 0.75, 0.6), 40)
	for p in trk.puddles:
		if c.position.distance_to(p.pos) < float(p.r):
			if p.kind == "slip": gr *= 0.22
			else: sp *= 0.55
	if sky and not deck: gr *= sky.grip
	match rule:
		"ice": gr *= 0.3
		"turbo": sp *= 1.25
		"moon":   # hop, hop, hop
			if valt[i] <= 0.0 and c.vel.length() > 260.0 and fmod(clock + i * 0.4, 2.2) < dt and not deck and on_cut[i] < 0 and _start_ok(prog[i]):
				valt[i] = 330.0
				alt[i] = 1.0
				Sfx.play("pop", -12, 0.8)
		"rockets":
			if item[i] == "" and fmod(st_t + i * 0.7, 3.2) < dt: item[i] = "rocket"
	star_t[i] = maxf(0.0, star_t[i] - dt)
	zap_t[i] = maxf(0.0, zap_t[i] - dt)
	var royal := Players.princess(i)
	if royal:   # grass, puddles and ice are no trouble
		zap_t[i] = 0.0
		sp = maxf(sp, 0.95)
		gr = maxf(gr, 0.9)
		if c.vel.length() > 250.0 and randf() < 0.12: _puff(c.position - c.vel.normalized() * 30.0, 1, Color("ffb3dd"), 50)
	if star_t[i] > 0.0:
		sp = 1.3
		gr = 1.2
		_puff(c.position, 1, Color.from_hsv(fmod(clock * 1.7, 1.0), 0.7, 1.0), 70)
	elif zap_t[i] > 0.0: sp *= 0.62
	c.scale = Vector2.ONE * size[i]
	if big_t[i] > 0.0: sp *= 1.08
	if hook_t[i] > 0.0:
		var o := cars[hook_to[i]]
		hook_t[i] -= dt
		if not o.alive or away[hook_to[i]] or fall_t[hook_to[i]] > 0.0 or c.position.distance_to(o.position) < 75.0: hook_t[i] = 0.0
		else:
			sp *= 1.45
			c.vel += (o.position - c.position).normalized() * 900.0 * dt
			o.vel *= exp(-0.7 * dt)
	if charm[i]:
		sp *= 1.06
		# the clover finds a present every few seconds
		if luck and item[i] == "" and int(st_t / (4.0 if royal else 6.0)) != int((st_t - dt) / (4.0 if royal else 6.0)): _give_item(i)
	# Quiet rubber band: the further behind, the faster (max +12 %)
	# In proportion to the gap, and so slowly that nobody feels a push.
	var help := clampf((lead_prog - prog[i] - 4) / 55.0, 0.0, 1.0) * ((0.38 if royal else 0.32 if charm[i] else 0.22) if luck else 0.12)
	band[i] = move_toward(band[i], help, (0.07 if help > band[i] else 0.12) * dt)
	sp *= 1.0 + band[i]
	var inp: Dictionary
	if Players.is_bot(i):
		inp = _bot(i, dt)
		var clumsy: float = Players.roster[i].get("clumsy", 0.0)   # only used by tools/demo.gd to imitate a beginner
		if clumsy > 0.0:
			inp.turn = clampf(inp.turn + clumsy * (sin(clock * 2.3 + i) + 0.7 * sin(clock * 5.1)), -1.0, 1.0)
			if fmod(clock + i, 4.0) < clumsy: inp.throttle = 0.0
			if charm[i]: _assist(i, inp)
		sp *= bot_skill[i]
	else:
		inp = Players.drive_input(i, c.heading)
		if charm[i]: _assist(i, inp)
	honk_t[i] = maxf(0.0, honk_t[i] - dt)
	if inp.item and item[i] == "" and honk_t[i] <= 0.0 and Opt.on("horn"):
		honk_t[i] = 0.5
		Sfx.play("horn", -9, 1.25 / sqrt(c.mass))
	if inp.item and item[i] != "" and c.spin_t <= 0.0: _use_item(i)
	var before := c.position
	c.drive(dt, inp.turn, inp.throttle, sp, gr)
	if _jumps(i, before): return
	if deck:   # railings
		var nn := _dir(prog[i]).orthogonal()
		var lat := (c.position - pts[posmod(prog[i], np)]).dot(nn)
		var lim := half - 20.0
		if absf(lat) > lim:
			c.position -= nn * (lat - signf(lat) * lim)
			if c.vel.dot(nn) * lat > 0.0: c.vel -= nn * c.vel.dot(nn) * 1.3
	if Opt.on("drift"):
		if c.spin_t > 0.0: drift_t[i] = 0.0
		elif c.slip() > 150.0 and inp.throttle > 0.0:
			drift_t[i] += dt
			if drift_t[i] > 0.4: _puff(c.position - Vector2.from_angle(c.heading) * 24.0, 1, Color("5fd4ff") if drift_t[i] < 0.9 else Color("ff9a3a"), 60)
		elif c.slip() < 90.0:
			if drift_t[i] > 0.4:
				c.boost_t = maxf(c.boost_t, minf(0.55, 0.2 + drift_t[i] * 0.3))
				Sfx.play("boost", -10, 1.3)
			drift_t[i] = 0.0
	if c.slip() > 170.0 or c.spin_t > 0.0 and c.vel.length() > 80.0:
		var back := c.position - Vector2.from_angle(c.heading) * 17.0
		var sd := Vector2.from_angle(c.heading).orthogonal() * 13.0
		var prev := c.vel * dt
		skids.append({"a": back + sd, "b": back + sd - prev})
		skids.append({"a": back - sd, "b": back - sd - prev})
		if skids.size() > 700: skids = skids.slice(skids.size() - 700)
	if c.boost_t > 0.0:
		_puff(c.position - Vector2.from_angle(c.heading) * 32.0, 1, Color(1, randf_range(0.4, 0.8), 0.1), 60)
	for o in (trk.obstacles if not deck else []):
		var hit := c.hit_static(o.a, o.b, o.r)
		if hit > 120.0:
			Sfx.play("bump", -6, 0.8)
			_puff(c.position, 3, Color(1, 1, 1, 0.8), 90)
	if royal:   # an invisible fence round the table
		var edge := (trk.table as Rect2).grow(-26.0)
		var q := c.position.clamp(edge.position, edge.end)
		if q != c.position:
			var nn := (q - c.position).normalized()
			c.position = q
			c.vel -= nn * minf(0.0, c.vel.dot(nn))
	if not (trk.table as Rect2).has_point(c.position):
		fall_t[i] = 0.7
		Sfx.play("pop", -6, 0.7)
		return
	stuck_t[i] = stuck_t[i] + dt if c.vel.length() < 45.0 and inp.throttle > 0.3 and c.spin_t <= 0.0 else 0.0
	if stuck_t[i] > 1.3 or lost_t[i] > 1.5: _respawn(i)

## Ramps launch you, holes swallow you. True if the car left the ground or fell.
func _jumps(i: int, before: Vector2) -> bool:
	var c := cars[i]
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
					valt[i] = clampf(sp * 0.16, 40.0, 95.0)
					alt[i] = 1.0
					c.vel *= 0.94
					Sfx.play("bump", -9, 1.3)
					return true
			continue
		if j.kind == "plank" and _on_plank(j, x, -y): continue
		if j.kind != "plank" and x >= 0.0 and (before - j.pos).dot(d) < 0.0 and sp > 120.0 and absf(y - j.off * -1.0) < j.w * 0.5 + 8.0:
			valt[i] = clampf(sp * 0.5, 100.0, 400.0)
			alt[i] = 1.0
			Sfx.play("boost", -10, 1.4)
			return true
		if j.kind == "plank" and charm[i] and x > -10.0 and x < j.gap and absf(y) < float(trk.width) * 0.5 + 16.0:
			var lanes := Features.plank_lanes(j, x, clock)
			lanes.sort_custom(func(p, q): return absf(p + y) < absf(q + y))
			if absf(y + float(lanes[0])) < 85.0:   # a near miss is saved, a clear miss still falls
				c.position -= d.orthogonal() * (y + float(lanes[0])) * 0.12
				continue
		if j.gap > 0.0 and x > 8.0 and x < j.gap - 10.0 and absf(y) < float(trk.width) * 0.5 + 16.0:
			if Players.princess(i):   # wings: over the gap instead of into it
				c.vel = d * maxf(sp, 430.0) - d.orthogonal() * y * 0.8
				valt[i] = 230.0
				alt[i] = maxf(alt[i], 1.0)
				_puff(c.position, 12, Color("ffd6ee"), 220)
				Sfx.play("boost", -12, 1.7)
				return true
			_into_hole(i, j)
			return true
	return false

func _on_plank(j: Dictionary, x: float, y: float) -> bool:
	return Features.plank_lanes(j, x, clock).any(func(l): return absf(y - l) < j.w * 0.5 + 9.0)

func _into_hole(i: int, j: Dictionary) -> void:
	fall_t[i] = 0.7
	stats[i].falls += 1.0
	alt[i] = 0.0
	valt[i] = 0.0
	prog[i] = prog[i] + posmod(j.i + int(j.after) - prog[i], np)   # come back on the far side
	Sfx.play("pop", -6, 0.7)

func _fly(i: int, dt: float) -> void:
	var c := cars[i]
	c.position += c.vel * dt
	stats[i].air += dt
	c.immune_t = maxf(c.immune_t, 0.05)
	c.rotation = c.heading
	valt[i] -= GRAVITY * (0.45 if rule == "moon" else 1.0) * dt
	alt[i] += valt[i] * dt
	if alt[i] <= 0.0:
		alt[i] = 0.0
		valt[i] = 0.0
		c.scale = Vector2.ONE * size[i]
		c.vel *= 0.96
		_puff(c.position, 8, Color(0.95, 0.9, 0.8, 0.8), 130)
		Sfx.play("bump", -7, 0.7)
		shake = maxf(shake, 3.0)
		_jumps(i, c.position)   # landed in the hole after all?
		return
	c.scale = Vector2.ONE * size[i] * (1.0 + alt[i] / 130.0)

func _screen(p: Vector2) -> Vector2:
	return ((p - cam.position) * cam.zoom.x + HALF).clamp(Vector2(330, 190), Vector2(1590, 960))

func _left_behind(i: int) -> void:
	if Players.princess(i):   # the carriage brings her back, for free
		pops.append({"pos": _screen(cars[i].position), "s": Players.NAMES[i] + ": THE CARRIAGE IS COMING!", "col": Color("ff9cd2"), "t": 0.0})
		_gone(i)
		fall_t[i] = 0.6
		return
	hearts[i] -= 1
	stats[i].falls += 1.0
	if st_t > SUDDEN: hearts[i] = 0
	if charm[i]: hearts[i] = maxi(hearts[i], 1)   # the clover always leaves you one
	if hearts[i] <= 0:
		pops.append({"pos": _screen(cars[i].position), "s": Players.NAMES[i] + " IS OUT! Back next round", "col": Players.COLORS[i], "t": 0.0})
		_eliminate(i)
		return
	pops.append({"pos": _screen(cars[i].position), "s": Players.NAMES[i] + " LEFT BEHIND!  -1 heart", "col": Players.COLORS[i], "t": 0.0})
	_gone(i)

func _gone(i: int) -> void:
	away[i] = true
	fall_t[i] = AWAY
	cars[i].visible = false
	Sfx.play("pop", -4)
	var v := _view()
	_puff(cars[i].position.clamp(v.position, v.end), 12, Players.COLORS[i], 260)

## Drop back in just behind the last car on screen, already rolling.
func _rejoin(i: int) -> void:
	var lead := _leader()
	if lead >= 0:
		var k := prog[lead]
		for j in n:
			if j != i and cars[j].alive and fall_t[j] <= 0.0: k = mini(k, prog[j])
		k -= 6
		if not _view().grow(-130.0).has_point(pts[posmod(k, np)]): k = prog[lead] - 7
		if charm[i]: k = maxi(k, prog[lead] - (2 if Players.princess(i) else 5))      # close behind the leader
		elif luck: k = maxi(k, prog[lead] - 14)
		prog[i] = k
	away[i] = false
	_respawn(i)
	cars[i].vel = Vector2.from_angle(cars[i].heading) * 420.0
	cars[i].immune_t = 2.0
	back_t[i] = 1.8
	Sfx.play("go", -10, 1.3)

## Lucky Charm: the player drives. The car only helps near the edge of the road and in front of a ruler.
func _assist(i: int, inp: Dictionary) -> void:
	if inp.throttle <= 0.0 or on_cut[i] >= 0: return
	var c := cars[i]
	var k := prog[i] + 6 + int(c.vel.length() / 85.0)
	var lane := _lane(i, k, INF)
	var goal := pts[posmod(k, np)] - _dir(k).orthogonal() * (0.0 if is_inf(lane) else lane)
	var help := Players.point_at(goal - c.position, c.heading)
	var off := absf((c.position - pts[posmod(prog[i], np)]).dot(_dir(prog[i]).orthogonal())) / (float(trk.width) * 0.5)
	inp.turn = lerpf(inp.turn, help.turn, clampf(0.3 + off * 0.5, 0.3 if is_inf(lane) else 0.6, 0.8) if Players.princess(i) else clampf((off - 0.4) * 0.8, 0.0 if is_inf(lane) else 0.3, 0.45))

## Where across the road the next ruler is (0 = no ruler near).
func _lane(i: int, k: int, fallback: float) -> float:
	for j in trk.jumps:
		if j.kind == "plank" and posmod(k + 3 - j.i, np) < int(j.after) + 6:
			var x: float = clampf((cars[i].position - j.pos).dot(j.dir) + 95.0, 0.0, j.gap)
			var here: float = (cars[i].position - pts[posmod(prog[i], np)]).dot(_dir(prog[i]).orthogonal()) * -1.0
			var lanes := Features.plank_lanes(j, x, clock + 0.12)
			lanes.sort_custom(func(p, q): return absf(p - here) < absf(q - here))
			return lanes[0]
	return fallback

func _respawn(i: int) -> void:
	var k := prog[i]
	var d := _dir(k)
	for j in trk.jumps:   # never drop someone onto a ramp or into a hole
		var past := posmod(k + 7 - j.i, np)
		if past < 7 + int(j.after):
			k += int(j.after) - (past - 7)
			prog[i] = k
			d = _dir(k)
	cars[i].scale = Vector2.ONE * size[i]
	alt[i] = 0.0
	valt[i] = 0.0
	cars[i].setup(i, pts[posmod(k, np)], d.angle())
	cars[i].immune_t = 1.5
	fall_t[i] = 0.0; stuck_t[i] = 0.0; lost_t[i] = 0.0
	_puff(cars[i].position, 6, Color(1, 1, 1, 0.8), 100)

func _bot(i: int, dt: float) -> Dictionary:
	var c := cars[i]
	if randf() < dt * 0.6: bot_off[i] = randf_range(-60, 60)
	var ahead := 7 + int(c.vel.length() / 75.0)
	var k := prog[i] + ahead
	var off := bot_off[i]
	var fwd := Vector2.from_angle(c.heading)
	for o in trk.obstacles:   # steer around things lying on the road
		var m: Vector2 = o.a
		var to := m - c.position
		if to.length() < 260.0 and to.dot(fwd) > 0.0:
			var lat := (m - pts[posmod(k, np)]).dot(_dir(k).orthogonal())
			if absf(lat) < float(trk.width) * 0.5 + float(o.r): off = -signf(lat) * 45.0
	for o in oils:
		var to: Vector2 = o.pos - c.position
		if to.length() < 220.0 and to.dot(fwd) > 0.0 and i % 2 == 0:
			off = -signf((o.pos - pts[posmod(k, np)]).dot(_dir(k).orthogonal())) * 60.0
	for j in trk.jumps:   # line up for the ruler
		if j.kind == "plank" and posmod(k + 3 - j.i, np) < int(j.after) + 6:
			var x: float = clampf((c.position - j.pos).dot(j.dir) + 95.0, 0.0, j.gap)
			var here: float = (c.position - pts[posmod(prog[i], np)]).dot(_dir(prog[i]).orthogonal()) * -1.0
			var lanes := Features.plank_lanes(j, x, clock + 0.12)
			lanes.sort_custom(func(p, q): return absf(p - here) < absf(q - here))
			off = -float(lanes[0]) + bot_off[i] * 0.22
	var goal := pts[posmod(k, np)] + _dir(k).orthogonal() * off
	for q in trk.cuts.size():
		var cut: Dictionary = trk.cuts[q]
		var to := posmod(int(cut.i) - prog[i], np)
		if to == 8 and not gates[q].closing and randf() < 0.25: bot_cut[i] = q
		if bot_cut[i] == q and gates[q].closing and on_cut[i] < 0: bot_cut[i] = -1
		if bot_cut[i] == q:
			var past := posmod(prog[i] - int(cut.i) + 10, np)
			if past > int(cut.n) + 6: bot_cut[i] = -1
			elif to <= 3 or past >= 10: goal = Shortcuts.point(cut, float(Shortcuts.at(cut, c.position)[0]) + 130.0 / float(cut.len))
	var use := false
	if item[i] != "":
		bot_item_t[i] -= dt
		if bot_item_t[i] <= 0.0 and (item[i] != "boost" or _straightness(prog[i] + 10) > 0.9):
			use = true
			bot_item_t[i] = randf_range(0.6, 3.0)
	var r := Players.point_at(goal - c.position, c.heading, use)
	var bend := _dir(prog[i]).dot(_dir(prog[i] + 16))
	if bend < 0.55 and c.vel.length() > 470.0: r.throttle = 0.35
	return r

func _give_item(i: int) -> void:
	var ord := _alive()
	ord.sort_custom(func(a, b): return prog[a] > prog[b])
	var pos := ord.find(i)
	stats[i].gifts += 1.0
	var behind := float(pos) / maxf(1.0, ord.size() - 1.0)
	if charm[i]: behind = minf(1.0, behind + 0.35)
	var bag: Dictionary
	if not luck: bag = {"oil": 1.0, "boost": 1.0, "rocket": behind}
	elif behind <= 0.0: bag = {"oil": 5.0, "boost": 2.0, "dud": 2.0}
	elif behind < 0.6: bag = {"boost": 3.0, "rocket": 3.0, "oil": 1.5, "zap": 1.5, "dud": 0.5}
	else: bag = {"boost": 2.0, "rocket": 2.5, "star": 2.5, "swap": 2.0, "zap": 2.0}
	if luck and Opt.on("presents"):
		if behind <= 0.0: bag["bubble"] = 3.0
		else: bag.merge({"bubble": 1.0, "giant": 2.0, "hook": 2.0})
	var sum := 0.0
	for k in bag: sum += bag[k]
	var x := randf() * sum
	for k in bag:
		x -= bag[k]
		if x <= 0.0:
			item[i] = k
			break
	if ITEMS.has(item[i]): name_t[i] = 1.3
	if item[i] == "dud":   # an empty box
		item[i] = ""
		pops.append({"pos": _screen(cars[i].position), "s": "EMPTY BOX!", "col": Color.WHITE, "t": 0.6})
		_puff(cars[i].position, 14, Color("ff9ad0"), 200)
	Sfx.play("pick", -5)

func _use_item(i: int) -> void:
	var c := cars[i]
	var f := Vector2.from_angle(c.heading)
	match item[i]:
		"boost":
			c.boost_t = 0.8
			Sfx.play("boost", -3)
		"star":
			_star(i)
		"giant":
			big_t[i] = 4.0
			Sfx.play("boost", -2, 0.5)
		"bubble":
			bubble[i] = true
			Sfx.play("pop", -4, 0.8)
		"hook":
			var to := -1
			for j in n:
				if j != i and cars[j].alive and not away[j] and fall_t[j] <= 0.0 and prog[j] > prog[i] and (to < 0 or prog[j] < prog[to]): to = j
			if to >= 0:
				hook_to[i] = to
				hook_t[i] = 1.6
				Sfx.play("rocket", -6, 1.6)
			else: c.boost_t = 0.8
		"zap":
			for j in n:
				if j != i and not _mates(i, j) and cars[j].alive and prog[j] > prog[i] and star_t[j] <= 0.0:
					zap_t[j] = 2.2
					stats[j].hits += 1.0
					_puff(cars[j].position, 10, Color("fff27a"), 220)
			Sfx.play("boom", -8, 1.6)
		"swap":
			var l := _leader()
			if l >= 0 and l != i and alt[l] <= 0.0 and swap.is_empty():
				swap = {"a": i, "b": l, "t": 1.0}
				Sfx.play("beep", -4, 1.7)
			else: c.boost_t = 0.8
		"oil":
			oils.append({"pos": c.position - f * 60.0, "owner": i, "t": 0.0, "lvl": _level(i)})
			Sfx.play("splat", -3)
		"rocket":
			var tgt := -1
			for j in n:
				if j != i and not _mates(i, j) and cars[j].alive and fall_t[j] <= 0.0 and prog[j] > prog[i] and (tgt < 0 or prog[j] < prog[tgt]): tgt = j
			rockets.append({"pos": c.position + f * 45.0, "dir": f, "k": prog[i], "owner": i, "target": tgt, "t": 0.0})
			Sfx.play("rocket", -3)
	item[i] = ""

func _items(dt: float) -> void:
	for b in boxes:
		b.t = maxf(0.0, b.t - dt)
		if b.t > 0.0: continue
		for i in n:
			if cars[i].alive and fall_t[i] <= 0.0 and item[i] == "" and cars[i].position.distance_to(b.pos) < 46.0:
				_give_item(i)
				b.t = 4.0
				_puff(b.pos, 6, Color("ffe07a"), 130)
				break
	for o in oils:
		o.t += dt
		for i in n:
			if alt[i] <= 0.0 and _level(i) == o.lvl and cars[i].alive and fall_t[i] <= 0.0 and not (i == o.owner and o.t < 0.8) and not (i != o.owner and _mates(i, o.owner)) and cars[i].position.distance_to(o.pos) < 46.0 and _hit(i, 0.8):
				o.t = 99.0
	oils = oils.filter(func(o): return o.t < 20.0)
	for r in rockets:
		r.t += dt
		var want: Vector2 = r.dir
		if r.target >= 0 and cars[r.target].alive and r.pos.distance_to(cars[r.target].position) < 380.0:
			want = (cars[r.target].position - r.pos).normalized()
		else:
			var bd := INF
			var bk: int = r.k
			for o in range(0, 14):
				var d: float = r.pos.distance_to(pts[posmod(r.k + o, np)])
				if d < bd:
					bd = d
					bk = r.k + o
			r.k = bk
			want = (pts[posmod(bk + 7, np)] - r.pos).normalized()
		r.dir = (r.dir as Vector2).lerp(want, 1.0 - exp(-14.0 * dt)).normalized()
		r.pos += r.dir * 1050.0 * dt
		_puff(r.pos - r.dir * 20.0, 1, Color(0.8, 0.8, 0.8, 0.7), 25)
		for i in n:
			if i != r.owner and alt[i] < 40.0 and _level(i) == int(Features.on_deck(trk, r.k)) and cars[i].alive and fall_t[i] <= 0.0 and cars[i].position.distance_to(r.pos) < 42.0:
				if _hit(i, 1.0): cars[i].vel += r.dir * 160.0
				_puff(r.pos, 14, Color("ff9a3c"), 260)
				Sfx.play("boom", -3)
				shake = 14.0
				r.t = 99.0
				break
	rockets = rockets.filter(func(r): return r.t < 2.2)

func _eliminate(i: int) -> void:
	cars[i].alive = false
	cars[i].visible = false
	out_order.append(i)
	var v := _view()
	if bees: bees.join(i, cars[i].position.clamp(v.position, v.end))
	_puff(cars[i].position.clamp(v.position, v.end), 22, Players.COLORS[i], 420)
	Sfx.play("pop")
	shake = maxf(shake, 8.0)

func _take_photo() -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty(): return
	var f := img.get_width() / 1920.0   # the window may be smaller than the game
	var at: Vector2 = (cars[last_winner].position - cam.position) * cam.zoom.x + HALF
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
	for i in _alive(): order.append(i)
	order.reverse()
	last_winner = order[0]
	for r in n:
		gained[order[r]] = PTS[n][r] * jackpot
		score[order[r]] += PTS[n][r] * jackpot
	_puff(cars[last_winner].position, 40, Players.COLORS[last_winner], 500)
	Sfx.play("win", -4)
	state = "over"
	st_t = 0.0
	photo = null
	if Opt.on("photo"): slow_t = SLOW

func _puff(p: Vector2, cnt: int, col: Color, spd: float) -> void:
	if puffs.size() > 260: return
	for i in cnt:
		puffs.append({"pos": p, "vel": Vector2.from_angle(randf() * TAU) * spd * randf_range(0.3, 1.0), "r": randf_range(5, 13), "t": 0.0, "life": randf_range(0.25, 0.7), "col": col})

# ---------------------------------------------------------------- drawing
func _draw_ground(ci: Node2D) -> void:
	for s in skids: ci.draw_line(s.a, s.b, Color(0.05, 0.05, 0.08, 0.35), 7.0)
	for i in n:
		if cars[i].alive and alt[i] > 0.0:
			var a := alt[i]
			ci.draw_set_transform(cars[i].position + Vector2(a * 0.35, a * 0.7), cars[i].heading, Vector2.ONE * size[i])
			ci.draw_rect(Rect2(-27, -15, 54, 30), Color(0, 0, 0, 0.35))
			ci.draw_set_transform(Vector2.ZERO)
	for o in oils:
		if o.lvl == 1: continue
		ci.draw_circle(o.pos, 34, Color("15131c"))
		ci.draw_circle(o.pos + Vector2(20, 14), 18, Color("15131c"))
		ci.draw_circle(o.pos + Vector2(-9, -10), 9, Color("6d5a9e"))
	var tm := Time.get_ticks_msec() / 1000.0
	for b in boxes:
		if b.t > 0.0: continue
		var s := 1.0 + 0.08 * sin(tm * 5.0 + b.pos.x)
		ci.draw_set_transform(b.pos, 0.1 * sin(tm * 3.0), Vector2(s, s))
		ci.draw_rect(Rect2(-20, -16, 46, 46), Color(0, 0, 0, 0.25))
		ci.draw_rect(Rect2(-23, -23, 46, 46), Color("ff5fa2"))
		ci.draw_rect(Rect2(-23, -5, 46, 10), Color("fff3b0"))
		ci.draw_rect(Rect2(-5, -23, 10, 46), Color("fff3b0"))
		ci.draw_rect(Rect2(-23, -23, 46, 46), Color("7a1c48"), false, 3.0)
	ci.draw_set_transform(Vector2.ZERO)

func _star_shape(p: Vector2, r1: float, r2: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10: out.append(p + Vector2.from_angle(-PI / 2 + k * PI / 5.0) * (r2 if k % 2 else r1))
	return out

func _clover(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_line(p, p + Vector2(4, 12) * s, Color("1f8f45"), 3.0 * s)
	for k in 4: ci.draw_circle(p + Vector2.from_angle(PI / 4 + k * PI / 2) * 5.0 * s, 4.6 * s, Color("35c767"))

func draw_item(ci: CanvasItem, kind: String, p: Vector2, s: float) -> void:
	match kind:
		"star":
			ci.draw_colored_polygon(_star_shape(p, 16.0 * s, 7.0 * s), Color("ffb400"))
		"giant":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -15) * s, p + Vector2(13, 0) * s, p + Vector2(5, 0) * s, p + Vector2(5, 13) * s, p + Vector2(-5, 13) * s, p + Vector2(-5, 0) * s, p + Vector2(-13, 0) * s]), Color("2fae5d"))
		"bubble":
			ci.draw_circle(p, 13.0 * s, Color("9fdcff"))
			ci.draw_arc(p, 13.0 * s, 0, TAU, 24, Color("3a9fe0"), 3.0 * s)
			ci.draw_circle(p + Vector2(-5, -5) * s, 3.2 * s, Color.WHITE)
		"hook":
			ci.draw_line(p + Vector2(0, -14) * s, p + Vector2(0, 6) * s, Color("5a5f6e"), 5.0 * s)
			ci.draw_arc(p + Vector2(0, 3) * s, 9.0 * s, 0.0, PI, 14, Color("5a5f6e"), 5.0 * s)
			for q in [-1.0, 1.0]: ci.draw_colored_polygon(PackedVector2Array([p + Vector2(9 * q - 5, 4) * s, p + Vector2(9 * q + 5, 4) * s, p + Vector2(9 * q, -5) * s]), Color("5a5f6e"))
		"zap":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(3, -16) * s, p + Vector2(-9, 3) * s, p + Vector2(-1, 3) * s]), Color("e0a800"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(1, -3) * s, p + Vector2(9, -3) * s, p + Vector2(-3, 16) * s]), Color("e0a800"))
		"swap":
			for q in [1.0, -1.0]:
				ci.draw_line(p + Vector2(-10 * q, -5 * q) * s, p + Vector2(5 * q, -5 * q) * s, Color("8a4de0"), 5.0 * s)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(4 * q, -12 * q) * s, p + Vector2(13 * q, -5 * q) * s, p + Vector2(4 * q, 2 * q) * s]), Color("8a4de0"))
		"boost":
			for o in [-9.0, 5.0]:
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(o - 5, -12) * s, p + Vector2(o + 8, 0) * s, p + Vector2(o - 5, 12) * s]), Color("ffb01f"))
		"rocket":
			ci.draw_line(p + Vector2(-11, 8) * s, p + Vector2(7, -6) * s, Color("ff4a4a"), 9.0 * s)
			ci.draw_circle(p + Vector2(8, -7) * s, 5.5 * s, Color.WHITE)
		"oil":
			ci.draw_circle(p + Vector2(0, 3) * s, 9.0 * s, Color("3a3350"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -2) * s, p + Vector2(0, -15) * s, p + Vector2(7, -2) * s]), Color("3a3350"))
			ci.draw_circle(p + Vector2(-3, 3) * s, 2.5 * s, Color("a99be0"))

func _draw_fx(ci: Node2D) -> void:
	for r in rockets:
		ci.draw_line(r.pos - r.dir * 20.0, r.pos + r.dir * 14.0, Color("ff4a4a"), 15.0)
		ci.draw_circle(r.pos + r.dir * 16.0, 8, Color.WHITE)
	for i in n:   # driving under the bridge: show who is where
		if cars[i].alive and not trk.over.is_empty() and _level(i) == 0 and absi(posmod(prog[i] - trk.over.under + 6, np)) < 13:
			ci.draw_arc(cars[i].position, 26.0, 0, TAU, 24, Players.COLORS[i], 6.0)
	for o in oils:
		if o.lvl == 1: ci.draw_circle(o.pos, 34, Color("15131c"))
	for p in puffs:
		var f: float = 1.0 - p.t / p.life
		var col: Color = p.col
		col.a *= f
		ci.draw_circle(p.pos, p.r * (1.6 - f * 0.6), col)
	_draw_sleigh(ci)
	_draw_warning(ci)
	if Opt.on("speed"): _draw_speed(ci)
	if paw_t > 0.0:   # the cat
		var k := sin(clampf(paw_t / 0.6, 0.0, 1.0) * PI)
		var tip := paw + Vector2(0, -260.0 * (1.0 - k))
		ci.draw_line(tip + Vector2(0, -900), tip, Color("c97b3c"), 118.0)
		ci.draw_line(tip + Vector2(0, -900), tip, Color("f2a65a"), 100.0)
		for q in 4: ci.draw_line(tip + Vector2(-50, -170 - q * 120), tip + Vector2(50, -170 - q * 120), Color("c97b3c"), 26.0)
		ci.draw_circle(tip, 72.0, Color("c97b3c"))
		ci.draw_circle(tip, 63.0, Color("fff1de"))
		ci.draw_circle(tip + Vector2(0, 16), 24.0, Color("ff9db0"))
		for q in 3: ci.draw_circle(tip + Vector2(-32 + q * 32, -22 - (8 if q == 1 else 0)), 12.0, Color("ff9db0"))
	var v := _view()
	for i in n:
		var c := cars[i]
		if not c.alive or fall_t[i] > 0.0: continue
		if item[i] != "":
			ci.draw_circle(c.position + Vector2(0, -52), 21, Color(1, 1, 1, 0.92))
			draw_item(ci, item[i], c.position + Vector2(0, -52), 1.0)
			name_t[i] -= get_process_delta_time()
			if name_t[i] > 0.0 and Opt.on("names"): text(ci, c.position + Vector2(0, -92), ITEMS[item[i]][0], 28, Color("ffe66b"))
		if Players.princess(i): Players.tiara(ci, c.position + Vector2(-26, -38), 0.85)
		elif charm[i]: _clover(ci, c.position + Vector2(-30, -30), 1.0)
		if teams: ci.draw_arc(c.position, 34.0, 0, TAU, 28, Color(Players.TEAM_COL[Players.team(i)], 0.85), 4.0)
		if honk_t[i] > 0.0:
			var u := 1.0 - honk_t[i] / 0.5
			for q in 3: ci.draw_arc(c.position + Vector2.from_angle(c.heading) * 20.0, 26.0 + 22.0 * q + 30.0 * u, c.heading - 0.5, c.heading + 0.5, 10, Color(1, 1, 1, 0.9 * (1.0 - u)), 6.0)
		if bubble[i]:
			ci.draw_circle(c.position, 40.0, Color(0.6, 0.88, 1.0, 0.25))
			ci.draw_arc(c.position, 40.0, 0, TAU, 32, Color(0.85, 0.96, 1.0, 0.9), 4.0)
			ci.draw_arc(c.position, 31.0, -2.6, -1.9, 8, Color(1, 1, 1, 0.9), 5.0)
		if hook_t[i] > 0.0:
			ci.draw_line(c.position, cars[hook_to[i]].position, Color("2b2d36"), 7.0)
			ci.draw_line(c.position, cars[hook_to[i]].position, Color("c9ced8"), 3.5)
			ci.draw_arc(cars[hook_to[i]].position, 30.0, 0, TAU, 24, Color("c9ced8"), 5.0)
		if star_t[i] > 0.0: ci.draw_arc(c.position, 38.0, 0, TAU, 32, Color.from_hsv(fmod(clock * 1.5, 1.0), 0.6, 1.0), 9.0)
		if zap_t[i] > 0.0: draw_item(ci, "zap", c.position + Vector2(32, -26), 0.9)
		if back_t[i] > 0.0:
			ci.draw_arc(c.position, 40.0 + 8.0 * sin(st_t * 16.0), 0, TAU, 32, Players.COLORS[i], 6.0)
		if state == "count" or back_t[i] > 0.0:
			text(ci, c.position + Vector2(0, 44), Players.NAMES[i], 26, Players.COLORS[i])
		elif state == "race" and not v.grow(-120.0).has_point(c.position) and int(st_t * 8.0) % 2 == 0:
			text(ci, (c.position + Vector2(0, -60)).clamp(v.position + Vector2(40, 130), v.end - Vector2(40, 40)), "!", 64, Color("ff3b3b"), Color.WHITE)

func _heart(ci: CanvasItem, p: Vector2, c: Color) -> void:
	ci.draw_circle(p + Vector2(-5, -3), 6.2, c)
	ci.draw_circle(p + Vector2(5, -3), 6.2, c)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-10.5, 0), p + Vector2(10.5, 0), p + Vector2(0, 11)]), c)

func _draw_hud(ci: Node2D) -> void:
	if sky: sky.overlay(ci)
	if haz_on: haz.overlay(ci)
	if trial: trial.hud(ci)
	var w := 300.0
	var x0 := 960.0 - (w + 16.0) * n * 0.5 + 8.0
	for i in (0 if trial else n):
		var r := Rect2(x0 + i * (w + 16.0), 16, w, 74)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.07, 0.12, 0.85)
		sb.set_corner_radius_all(16)
		sb.border_color = Players.COLORS[i] if cars[i].alive else Color(0.4, 0.4, 0.45)
		sb.set_border_width_all(5)
		ci.draw_style_box(sb, r)
		text(ci, r.position + Vector2(82, 26), Players.NAMES[i], 28, Players.COLORS[i])
		var goal := target if rounds == 0 else rounds * 3
		if cars[i].alive:
			for h in HEARTS + int(charm[i]):
				_heart(ci, r.position + Vector2(52 + h * 30, 57), Color("ff5a6e") if h < hearts[i] else Color(1, 1, 1, 0.18))
		else:
			text(ci, r.position + Vector2(82, 57), "OUT", 22, Color("ff8a8a"))
		text(ci, r.position + Vector2(w - 90, 33), "%d/%d" % [score[i], goal] if rounds == 0 else str(score[i]), 38)
		if state == "over" and gained[i] > 0:
			text(ci, r.position + Vector2(w - 34, 33), "+%d" % gained[i], 32, Color("7dffa0"))
	if event != "" and state == "race":
		var f := clampf(1.3 - event_t, 0.0, 0.15) / 0.15
		ci.draw_rect(Rect2(0, 118, 1920, 92), Color(0.55, 0.2, 0.75, 0.85 * f))
		text(ci, Vector2(960, 164), EVENTS[event], 62, Color("ffe66b"))
	if state == "bonus":
		ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.08, 0.05, 0.16, 0.8))
		text(ci, Vector2(960, 240), "BONUS STARS!", 120, Color("ffe66b"))
		for k in bonus.size():
			if st_t < 0.8 + k * 1.5: continue
			ci.draw_colored_polygon(_star_shape(Vector2(360, 460 + k * 190), 74, 34), Color("ffc21f"))
			text(ci, Vector2(1040, 430 + k * 190), bonus[k].text, 62)
			text(ci, Vector2(1040, 505 + k * 190), "%s  +3" % Players.NAMES[bonus[k].who], 62, Players.COLORS[bonus[k].who])
	var lines: Array = []   # messages never cover each other or the banner
	for p in pops:
		if slow_t > 0.0: break
		var y: float = maxf(p.pos.y - p.t * 25.0, 262.0 if event != "" and state == "race" else 160.0)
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
	elif state == "race" and event == "" and st_t > SUDDEN and st_t < SUDDEN + 2.5:
		text(ci, Vector2(960, 200), "NO MORE RESPAWNS!", 64, Color("ff6b6b"))
	if teams:
		for k in 2:
			var tx := 165 if k == 0 else 1755
			text(ci, Vector2(tx, 34), Players.TEAM_NAME[k], 34, Players.TEAM_COL[k])
			text(ci, Vector2(tx, 76), "%d%s" % [_team_score(k), " / %d" % target if rounds == 0 else ""], 40, Players.TEAM_COL[k])
	if luck and state == "race" and st_t > LUCKY_CAP - 5.0:
		text(ci, Vector2(960, 330), str(ceili(LUCKY_CAP - st_t)), 170, Color("ffe66b"))
	if state == "over": _draw_photo(ci)
	if state == "over" and slow_t <= 0.0:
		text(ci, Vector2(960, 260), Players.NAMES[last_winner] + " WINS THE ROUND!", 96, Players.COLORS[last_winner])
