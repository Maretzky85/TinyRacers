extends Node
## Menu (game and track, any device) -> setup (rules of this game) -> lobby (who plays, cars) -> game -> results -> menu.
const GAMES = {
	"racers": ["TINY RACERS", "Keep up with the pack"],
	"football": ["CAR FOOTBALL", "2 against 2 or all for all"],
	"sumo": ["SUMO BUMPERS", "Knock everyone off the arena"],
	"balloons": ["BALLOON BATTLE", "Pop theirs, guard yours"],
	"bombtag": ["BOMB TAG", "Don't be holding it"]}
const Tracks = preload("res://games/tracks.gd")
var TRACKS: Array = ["RANDOM"] + Tracks.names()
const MIXES = [3, 6, 9]
const GPS = [3, 5, 7]
const GP_POINTS = {4: [10, 7, 4, 2], 3: [10, 6, 3], 2: [10, 5], 1: [10]}
const BONUS = {4: [3, 2, 1, 0], 3: [3, 1, 0], 2: [2, 0], 1: [1]}
var state := "menu"
var joined: Array = []      # [{dev, classic, ready}]
var total := 4              # players including bots
var entries: Array = []     # menu ids
var sel := 0
var track_sel := 0
var trial_sel := 0
var full_t := 0.0           # "that team is full" is on the screen
var chooser := ""           # device that picked the game
var pending := ""           # the game picked in the menu, starts when everybody is ready
var crowd: Array = []       # everybody else, while one player practises
var ask_remove := false     # own track: the button must be pressed twice
var mix_sel := 0
var game: Minigame
var game_id := ""
var mix: Array = []
var mix_pos := -1           # -1 = single game
var ranking: Array = []
var gp := false             # Grand Prix: the mix machinery, but only races
var gp_sel := 1
var gp_used: Array = []     # track numbers already raced
var gp_pick: Array = []     # three tracks to choose from
var gp_cur := 1
var gp_who := 0             # who chooses: the last human
var gain: Array = []
var t := 0.0
var paused := false
var ui: Painter

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	randomize()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	ui = Painter.make(layer, _draw_ui)
	entries = ["racers", "gp", "practice", "build", "mix"]
	for g in ["football", "sumo", "balloons", "bombtag"]:
		if ResourceLoader.exists("res://games/%s.gd" % g): entries.append(g)
	entries.append("music")
	entries.append("extras")
	entries.append("pads")
	entries.append("quit")
	add_child(Updater.new())
	Sfx.play_music("menu")
	var top := CanvasLayer.new()
	top.layer = 60
	add_child(top)
	Painter.make(top, func(ci):
		_draw_lost(ci)
		if Opt.on("fps"): Minigame.text(ci, Vector2(1840, 1050), "%d fps" % Engine.get_frames_per_second(), 34, Color("7dffa0")))


## A controller went away during a game: say so.
func _draw_lost(ci: Node2D) -> void:
	if state != "play" and state != "result": return
	var k := 0
	for i in Players.roster.size():
		if not Players.roster[i].has("lost"): continue
		Minigame.text(ci, Vector2(960, 1046 - k * 44), "%s: NO CONTROLLER, A BOT IS DRIVING" % Players.NAMES[i], 34, Players.COLORS[i])
		k += 1

func _go(s: String) -> void:
	state = s
	t = 0.0

func _physics_process(dt: float) -> void:
	t += dt
	full_t -= dt
	match state:
		"lobby": _lobby()
		"menu": _menu()
		"setup": _setup()
		"extras": _extras()
		"update": _update()
		"pads":
			if controllers.step(dt, _menu_devs()): _go("menu")
		"build": pass   # games/builder.gd runs itself
		"play":
			if paused:
				for dev in Players.st:
					var s: Dictionary = Players.st[dev]
					if s.nx_just != 0: Opt.set_volume("Music", int(s.nx_just))
					if s.ny_just != 0:
						Opt.set_volume("Effects", -int(s.ny_just))
						Sfx.play("pick")
				if Players.any_just("back"):
					_set_pause(false)
					_to_menu()
				elif Players.any_just("start") or Players.any_just("action"): _set_pause(false)
			elif Players.any_just("start"): _set_pause(true)
		"result":
			if _choosing():
				var s := Players.get_state(Players.roster[gp_who].dev)
				if s.nx_just != 0:
					gp_cur = posmod(gp_cur + int(s.nx_just), gp_pick.size())
					Sfx.play("bump", -8)
				if t > 1.0 and s.action_just or t > 20.0: _next()
				elif _menu_just("back") and t > 1.0: _to_menu()
			elif t > (1.6 if _finished() else 1.0) and _menu_just("action") or mix_pos >= 0 and mix_pos < mix.size() - 1 and t > 7.0: _next()
			elif _menu_just("back") and t > 1.0: _to_menu()
			elif _finished() and _menu_just("start") and t > 1.0: _again_other()

func _set_pause(p: bool) -> void:
	paused = p
	get_tree().paused = p

## The first player works the menus, so the others cannot jump about in them. Before anybody has joined it is any
## device, then whoever picked the game. If the first player's controller is off, the next player takes over.
func _menu_devs() -> Array:
	var here := Players.devices()
	for j in joined:
		if here.has(j.dev): return [j.dev]
	if state in ["setup", "pads", "update"] and here.has(chooser): return [chooser]
	return here

func _menu_just(what: String) -> bool:
	return _menu_devs().any(func(d): return Players.get_state(d).get(what + "_just", false))

## Who that is, for the bottom line of the menu; "" while it is anybody.
func _draw_boss(ci: Node2D, y: float) -> void:
	var d := _menu_devs()
	for k in joined.size():
		if d.size() == 1 and joined[k].dev == d[0] and joined.size() > 1: Minigame.text(ci, Vector2(1660, y), "%s CHOOSES" % Players.NAMES[k], 30, Players.COLORS[k])

## Rules of the picked game (Opt.SETUP). Games without questions go straight to the lobby.
var setup_row := 0

func _enter_setup(id: String) -> void:
	pending = id
	setup_row = 0
	if Opt.SETUP.has(id): _go("setup")
	else: _enter_lobby(id)

func _setup() -> void:
	if t < 0.2: return
	var qs: Array = Opt.SETUP[pending]
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0:
			setup_row = posmod(setup_row + int(s.ny_just), qs.size())
			Sfx.play("bump", -8)
		elif s.nx_just != 0:
			Opt.set_pick(pending, qs[setup_row], int(s.nx_just))
			Sfx.play("pick", -4)
		if s.back_just:
			_go("menu")
			return
		if s.action_just:
			Sfx.play("pick")
			_enter_lobby(pending)
			return

func _teamed() -> bool:
	return int(Opt.answers(pending).get("teams", 0)) == 1

## Everybody's team: humans as they picked, bots where somebody is missing.
func _team_list() -> Array:
	var out := joined.map(func(j): return int(j.team))
	while out.size() < 4: out.append(0 if out.count(0) <= out.count(1) else 1)
	return out

func _lobby() -> void:
	if t < 0.2: return
	var solo := pending == "practice"
	var here := Players.devices()
	var gone := joined.filter(func(j): return not here.has(j.dev))
	if not gone.is_empty():   # controller switched off: free the place, but remember the car
		for j in gone: _leave(j)
		Sfx.play("splat", -8)
		if joined.is_empty():
			_leave_lobby()
			return
	for dev in here:
		var s := Players.get_state(dev)
		var me = null
		for j in joined:
			if j.dev == dev: me = j
		if me == null:
			if (s.action_just or s.start_just and dev != "kb1") and joined.size() < (1 if solo else 4):
				_join(dev)
				Sfx.play("pick")
			continue
		if s.back_just:
			if me.ready: me.ready = false
			elif solo or joined.size() == 1:
				Sfx.play("splat", -8)
				_leave_lobby()
				return
			else: _leave(me)
			Sfx.play("splat", -8)
		elif s.action_just:
			if not me.ready and _teamed() and joined.filter(func(j): return j.ready and j.team == me.team).size() >= 2:
				full_t = 2.5   # two are enough for one team
				me.row = 4
				Sfx.play("splat", -6)
				continue
			me.ready = not me.ready
			Sfx.play("beep")
		elif s.ny_just != 0 and not me.ready:
			me.row = posmod(int(me.row) + int(s.ny_just), 4 if solo else 5)
			Sfx.play("bump", -8)
		elif s.nx_just != 0 and not me.ready:
			match int(me.row):
				0: me.color = _free_color(int(me.color) + int(s.nx_just), int(s.nx_just))
				1: me.model = posmod(int(me.model) + int(s.nx_just), CarModels.LIST.size())
				2: me.hat = posmod(int(me.hat) + int(s.nx_just), Hats.LIST.size())
				3:
					var mode := posmod((3 if me.classic else 2 if me.princess else int(me.charm)) + int(s.nx_just), 4)
					me.classic = mode == 3
					me.princess = mode == 2
					me.charm = mode == 1 or mode == 2
				4 when _teamed(): me.team = 1 - int(me.team)
				4: total = clampi(total + int(s.nx_just), maxi(2, joined.size()), 4)
			Sfx.play("bump", -6)
	_colors()
	if joined.size() > 0 and joined.all(func(j): return j.ready):
		Players.roster = []
		var side := _team_list()
		for j in joined: Players.roster.append({"dev": j.dev, "classic": j.classic, "charm": j.charm, "princess": j.princess, "model": j.model, "hat": j.hat, "score": 0})
		while not solo and Players.roster.size() < (4 if _teamed() else total): Players.roster.append({"dev": "bot", "classic": false, "model": randi() % CarModels.LIST.size(), "hat": randi() % Hats.LIST.size(), "score": 0})
		for i in Players.roster.size(): Players.roster[i]["team"] = side[i]
		Sfx.play("go")
		_choose(pending)

var left := {}   # device: what its player had picked before leaving

func _leave(j: Dictionary) -> void:
	joined.erase(j)
	left[j.dev] = j

func _join(dev: String) -> void:
	var j := {"dev": dev, "classic": false, "charm": false, "princess": false, "model": 0, "hat": 0, "color": joined.size(), "team": 0 if joined.filter(func(q): return q.team == 0).size() < 2 else 1}
	if left.has(dev): j = left[dev]
	j.ready = false
	j.row = 0
	j.color = _free_color(int(j.color), 1)
	joined.append(j)
	total = maxi(total, joined.size())

## From the menu: whoever picked the game is in, the others join (or are still in from the last game).
func _enter_lobby(id: String) -> void:
	pending = id
	if not joined.any(func(j): return j.dev == chooser) and joined.size() < 4: _join(chooser)
	for j in joined:
		j.ready = false
		j.row = 0
	if id == "practice":
		crowd = joined
		joined = crowd.filter(func(j): return j.dev == chooser)
		if joined.is_empty(): joined = [crowd[0]]
	_colors()
	_go("lobby")

func _leave_lobby() -> void:
	_everybody()
	_go("setup" if Opt.SETUP.has(pending) else "menu")

## Practice is over: the others are back.
func _everybody() -> void:
	if crowd.is_empty(): return
	joined = crowd
	crowd = []
	_colors()

## First palette colour from k onwards (in direction d) that no other player has.
func _free_color(k: int, d: int) -> int:
	k = posmod(k, Players.PALETTE.size())
	while joined.any(func(j): return j.color == k): k = posmod(k + d, Players.PALETTE.size())
	return k

## Players keep their pick, bots take what is left.
func _colors() -> void:
	var picks := joined.map(func(j): return j.color)
	var k := 0
	while picks.size() < 4:
		if not picks.has(k): picks.append(k)
		k += 1
	Players.set_colors(picks)

## The menu line follows updater.gd. The question comes by itself once per version, only in the menu, and only
## when nobody is choosing something there.
var calm := 0.0
var update_sel := 0

func _follow_update() -> void:
	var there := entries.has("update")
	if Updater.me.shows() != there:
		var id: String = entries[sel]
		if there: entries.erase("update")
		else: entries.insert(entries.size() - 1, "update")
		sel = maxi(0, entries.find(id))
	var busy := Players.devices().any(func(d):
		var s := Players.get_state(d)
		return s.nx != 0 or s.ny != 0 or s.action or s.back or s.start)
	calm = 0.0 if busy else calm + get_physics_process_delta_time()
	if calm > 1.0 and Updater.me.asks(): _open_update()

func _open_update() -> void:
	Updater.me.asked = true
	update_sel = 0
	calm = 0.0
	_go("update")

## [title, lines, [[button, what it does]]]; the last button is also what B does.
func _update_page() -> Array:
	var u := Updater.me
	var site := ["OPEN THE DOWNLOAD PAGE", func(): OS.shell_open(Updater.site)]
	var have := "You have %s. Your tracks, wins and settings stay." % Updater.mine()
	match u.state:
		"ready": return ["RESTART TO UPDATE?", ["Version %s is here. The game closes and comes back as the new one." % u.news.version, have], [["RESTART NOW", u.restart], ["LATER", Callable()]]]
		"failed": return ["THE UPDATE FAILED", ["This version still works.", "No internet, or no room on the disk?"], [["TRY AGAIN", u.start] if u.can_swap() else site, site, ["NOT NOW", Callable()]]]
	if u.can_swap(): return ["VERSION %s IS OUT" % u.news.get("version", ""), [have, "It is fetched while you play."], [["UPDATE  (%d MB)" % u.megabytes(), u.start], ["NOT NOW", u.not_now]]]
	return ["VERSION %s IS OUT" % u.news.get("version", ""), [have, "This copy cannot replace itself: fetch the new one from the download page."], [site, ["NOT NOW", u.not_now]]]

func _update() -> void:
	if t < 0.6: return   # a button meant for the menu is no answer
	var b: Array = _update_page()[2]
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0:
			update_sel = posmod(update_sel + int(s.ny_just), b.size())
			Sfx.play("bump", -8)
		if s.action_just or s.back_just:
			Sfx.play("pick")
			var what: Callable = b[update_sel if s.action_just else b.size() - 1][1]
			_go("menu")
			if what.is_valid(): what.call()
			return

func _draw_update(ci: Node2D) -> void:
	_backdrop(ci)
	var p := _update_page()
	Minigame.text(ci, Vector2(960, 200), p[0], 100, Color("ffe66b"))
	for k in p[1].size(): Minigame.text(ci, Vector2(960, 340 + k * 64), p[1][k], 42)
	for k in p[2].size():
		var on: bool = k == update_sel
		var r := Rect2(460 - (20 if on else 0), 520 + k * 130, 1000 + (40 if on else 0), 110)
		_panel(ci, r, Color("ff5fa2") if on else Color(1, 1, 1, 0.07), Color.WHITE if on else Color(1, 1, 1, 0.15), 5 if on else 2)
		Minigame.text(ci, r.get_center(), p[2][k][0], 48)
	Minigame.text(ci, Vector2(960, 1000), "Up/Down: choose      A / Enter: OK      B / Backspace: %s" % str(p[2][-1][0]).to_lower(), 32, Color("c9d4ff"))

func _menu() -> void:
	_follow_update()
	if t < 0.2 or state != "menu": return
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0:
			sel = posmod(sel + int(s.ny_just), entries.size())
			Sfx.play("bump", -8)
		if s.nx_just != 0:
			if entries[sel] == "racers": track_sel = posmod(track_sel + int(s.nx_just), TRACKS.size())
			if entries[sel] == "practice": trial_sel = posmod(trial_sel + int(s.nx_just), Tracks.count())
			if entries[sel] == "gp": gp_sel = posmod(gp_sel + int(s.nx_just), GPS.size())
			if entries[sel] == "build": theme_sel = posmod(theme_sel + int(s.nx_just), Builder.THEMES.size())
			if entries[sel] == "mix": mix_sel = posmod(mix_sel + int(s.nx_just), MIXES.size())
			if entries[sel] == "music": Sfx.juke_step(int(s.nx_just))
			Sfx.play("bump", -8)
		if s.nx_just != 0 or s.ny_just != 0: ask_remove = false
		if s.start_just and entries[sel] == "racers" and Tracks.own_file(track_sel - 1) != "":
			if ask_remove and Tracks.remove_own(track_sel - 1):
				TRACKS = ["RANDOM"] + Tracks.names()
				track_sel = 0
				Sfx.play("splat")
			ask_remove = not ask_remove and track_sel > 0
		if s.back_just: ask_remove = false
		if s.action_just:
			ask_remove = false
			Sfx.play("pick")
			chooser = dev
			match entries[sel]:
				"quit": get_tree().quit()
				"extras": _go("extras")
				"update":
					if Updater.me.state != "loading": _open_update()
				"pads":
					controllers = Controllers.new()
					_go("pads")
				"music": Sfx.juke_step(1)
				_: _enter_setup(entries[sel])
			return

const Builder = preload("res://games/builder.gd")
var theme_sel := 0
var builder: Node2D

func _build_track() -> void:
	builder = Builder.new()
	builder.theme = Builder.THEMES[theme_sel]
	builder.done.connect(_track_built)
	add_child(builder)
	_go("build")

func _track_built(path: String) -> void:
	builder.queue_free()
	builder = null
	if path == "":
		_go("menu")
		return
	Tracks.reload()
	TRACKS = ["RANDOM"] + Tracks.names()
	track_sel = Tracks.count()   # the newest is the last one
	sel = 0
	pending = "racers"
	for r in Players.roster: r.score = 0
	mix_pos = -1
	gp = false
	_launch("racers", _with({"track": track_sel - 1}))

const Controllers = preload("res://controllers.gd")
var controllers: Controllers

const EXTRA_COLS = 3
var extra_sel := 0

func _extras() -> void:
	if t < 0.2: return
	var c: int = Opt.DEFS.size()
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0 or s.nx_just != 0:
			var to := extra_sel + int(s.ny_just) * EXTRA_COLS + (int(s.nx_just) if s.ny_just == 0 else 0)
			if to >= 0 and to < c: extra_sel = to
			Sfx.play("bump", -8)
		if s.action_just:
			Opt.toggle(Opt.DEFS[extra_sel][0])
			Sfx.play("pick")
		if s.back_just:
			_go("menu")
			return

## Starts it with the players in Players.roster.
func _choose(id: String) -> void:
	if id == "build":
		_build_track()
		return
	if id == "practice":
		mix_pos = -1
		gp = false
		_launch("racers", {"trial": 1, "track": trial_sel, "weather": "none", "night": 0})
		return
	for r in Players.roster: r.score = 0
	mix_pos = -1
	gp = id == "gp"
	if gp:
		mix = []
		for k in GPS[gp_sel]: mix.append("racers")
		mix_pos = 0
		gp_used = [randi() % Tracks.count()]
		_launch("racers", _with({"rounds": 3, "track": gp_used[0]}))
		return
	if id == "mix":
		mix = []
		var bag: Array = []
		while mix.size() < int(MIXES[mix_sel]):
			if bag.is_empty():
				bag = entries.filter(func(e): return GAMES.has(e))
				bag.shuffle()
				if mix.size() > 0 and bag[-1] == mix[-1]: bag.reverse()
			mix.append(bag.pop_back())
		mix_pos = 0
		_launch(mix[0], _with({"rounds": 2}))
	else:
		_launch(id, _with({"track": track_sel - 1} if id == "racers" else {}))

## o plus what was answered on the setup screen.
func _with(o: Dictionary) -> Dictionary:
	o.merge(Opt.answers("gp" if gp else "mix" if mix_pos >= 0 else pending))
	return o

func _launch(id: String, o: Dictionary) -> void:
	game_id = id
	game = load("res://games/%s.gd" % id).new()
	game.opts = o
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.finished.connect(_on_finished)
	add_child(game)
	Players.standin = not o.has("trial")
	_go("play")

func _on_finished(r: Array) -> void:
	ranking = r
	gain = []
	gain.resize(r.size())
	gain.fill(0)
	if mix_pos >= 0:
		var mul := 2 if mix_pos == mix.size() - 1 else 1
		for k in r.size():
			gain[r[k]] = (GP_POINTS if gp else BONUS)[r.size()][k] * mul
			Players.roster[r[k]].score += gain[r[k]]
		if mix_pos == mix.size() - 1:
			ranking = r.duplicate()
			var sum := [0, 0]
			for i in r.size(): sum[Players.team(i)] += Players.roster[i].score
			var ahead: int = 0 if sum[0] > sum[1] or sum[0] == sum[1] and Players.team(r[0]) == 0 else 1
			ranking.sort_custom(func(a, b):
				if _teamed() and Players.team(a) != Players.team(b): return Players.team(a) == ahead
				return Players.roster[a].score > Players.roster[b].score if Players.roster[a].score != Players.roster[b].score else r.find(a) < r.find(b))
	if gp and mix_pos < mix.size() - 1: _offer()
	if (mix_pos < 0 or mix_pos == mix.size() - 1) and not Players.is_bot(ranking[0]): Opt.add_win(Players.NAMES[ranking[0]])
	Players.standin = mix_pos >= 0 and mix_pos < mix.size() - 1
	_drop_game.call_deferred()
	Sfx.play("win")
	Sfx.play_music("menu")
	_go("result")

## Grand Prix: whoever is last (of the humans) picks the next track out of three.
func _offer() -> void:
	var free := range(Tracks.count()).filter(func(k): return not gp_used.has(k))
	free.shuffle()
	gp_pick = free.slice(0, 3)
	gp_cur = 1
	var who := range(Players.roster.size()).filter(func(i): return not Players.is_bot(i))
	who.sort_custom(func(a, b): return Players.roster[a].score < Players.roster[b].score)
	gp_who = who[0] if not who.is_empty() else 0

func _choosing() -> bool:
	return gp and mix_pos >= 0 and mix_pos < mix.size() - 1 and Opt.on("vote")

func _drop_game() -> void:
	if is_instance_valid(game): game.queue_free()
	game = null

func _next() -> void:
	if mix_pos >= 0 and mix_pos < mix.size() - 1:
		mix_pos += 1
		if gp:
			var k: int = gp_pick[gp_cur if Opt.on("vote") else 0]
			gp_used.append(k)
			_launch("racers", _with({"rounds": 3, "track": k}))
		else: _launch(mix[mix_pos], _with({"rounds": 2}))
	else: _rematch()

## That was the last game of the match, not one in the middle of a mix or Grand Prix.
func _finished() -> bool:
	return mix_pos < 0 or mix_pos == mix.size() - 1

## The same game with the same players, cars, teams and rules. Without a player (tests) back to the menu.
func _rematch() -> void:
	if pending == "" or joined.is_empty():
		_to_menu()
		return
	Sfx.play("go")
	_choose(pending)

## Same game, but let us change teams, cars or rules first.
func _again_other() -> void:
	if pending == "":
		_to_menu()
		return
	Players.standin = false
	Sfx.play("pick")
	_enter_setup(pending)

func _to_menu() -> void:
	Players.standin = false
	_everybody()
	_drop_game()
	Sfx.play_music("menu")
	_go("menu")

# ---------------------------------------------------------------- drawing
func _panel(ci: Node2D, r: Rect2, col: Color, border: Color, bw := 6) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(24)
	sb.border_color = border
	sb.set_border_width_all(bw)
	ci.draw_style_box(sb, r)

func _backdrop(ci: Node2D) -> void:
	ci.draw_rect(Rect2(0, 0, 1920, 1080), Color("2a2350"))
	var tm := Time.get_ticks_msec() / 1000.0
	for i in 16:
		var x := fposmod(i * 260.0 + tm * 40.0, 2400.0) - 300.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 110, 0), Vector2(x - 190, 1080), Vector2(x - 300, 1080)]), Color(1, 1, 1, 0.025))

func _toy(ci: Node2D, p: Vector2, s: float, col: Color, ang := 0.0, model := 0, hat := 0) -> void:
	ci.draw_set_transform(p, ang, Vector2(s, s))
	CarModels.draw(ci, model if Opt.on("models") else 0, col, t)
	if Opt.on("hats"): Hats.draw(ci, hat, col, t)
	ci.draw_set_transform(Vector2.ZERO)

func _draw_ui(ci: Node2D) -> void:
	match state:
		"lobby": _draw_lobby(ci)
		"menu": _draw_menu(ci)
		"extras": _draw_extras(ci)
		"update": _draw_update(ci)
		"setup": _draw_setup(ci)
		"pads":
			_backdrop(ci)
			controllers.draw(ci, self)
		"result": _draw_result(ci)
		"play":
			if paused:
				ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.65))
				var top := 420.0
				if game_id == "racers":
					top = 130.0
					var k := 0
					for id: String in game.ITEMS:
						var p := Vector2(250 + (k % 3) * 510, 520 + (k / 3) * 125)
						ci.draw_circle(p, 40.0, Color(1, 1, 1, 0.94))
						game.draw_item(ci, id, p, 1.8)
						ci.draw_string(ThemeDB.fallback_font, p + Vector2(56, -4), game.ITEMS[id][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("ffe66b"))
						ci.draw_string(ThemeDB.fallback_font, p + Vector2(56, 28), game.ITEMS[id][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
						k += 1
				var bar := 960.0 if game_id == "racers" else 800.0
				for q in 2:
					var id: String = ["Music", "Effects"][q]
					var x := 330 + q * 690
					Minigame.text(ci, Vector2(x + 90, bar), ["MUSIC  < >", "EFFECTS  ^ v"][q], 32, Color("c9d4ff"))
					for v in 10: ci.draw_rect(Rect2(x + 220 + v * 34, bar - 8 - v * 2.4, 26, 22 + v * 2.4), Color("7dffa0") if v < Opt.volume[id] else Color(1, 1, 1, 0.18))
				Minigame.text(ci, Vector2(960, top), "PAUSED", 130)
				Minigame.text(ci, Vector2(960, top + 130), "A / Enter: continue", 46)
				Minigame.text(ci, Vector2(960, top + 190), "B / Backspace: quit to menu", 46, Color("ff9a9a"))

func _draw_lobby(ci: Node2D) -> void:
	_backdrop(ci)
	var solo := pending == "practice"
	var ttl := _entry_text(pending)
	Minigame.text(ci, Vector2(960, 120), ttl[0], 110, Color("ffe66b"))
	var sides := _teamed()
	var who := _team_list()
	var rules := "" if not Opt.SETUP.has(pending) else "      " + str(Opt.VERSUS[1] if sides else Opt.VERSUS[0])
	Minigame.text(ci, Vector2(960, 220), ttl[1].replace("< ", "").replace(" >", "") + rules, 42)
	Minigame.text(ci, Vector2(960, 300), "CHOOSE YOUR CAR" if solo else "WHO IS PLAYING?  CHOOSE YOUR CARS", 38, Color("c9d4ff"))
	for i in 1 if solo else 4:
		var r := Rect2(757 if solo else 90 + i * 445, 350, 405, 470)
		var c := r.get_center()
		var col: Color = Players.COLORS[i]
		if i < joined.size():
			var j: Dictionary = joined[i]
			_panel(ci, r, col.darkened(0.65), col, 12 if j.ready else 5)
			_toy(ci, Vector2(c.x, 438), 2.7, col, -0.25 + 0.06 * sin(t * 4.0 + i), j.model, j.hat)
			if j.princess: Players.tiara(ci, Vector2(c.x, 385), 1.7)
			Minigame.text(ci, Vector2(c.x, 520), Players.dev_name(j.dev), 30, Color("c9d4ff"))
			var w := int(Opt.wins.get(Players.NAMES[i], 0))
			if w > 0 and Opt.on("records"):   # little cup
				var cup := r.position + Vector2(38, 40)
				ci.draw_colored_polygon(PackedVector2Array([cup + Vector2(-15, -15), cup + Vector2(15, -15), cup + Vector2(9, 5), cup + Vector2(-9, 5)]), Color("ffcf3a"))
				ci.draw_rect(Rect2(cup + Vector2(-3, 4), Vector2(6, 9)), Color("c98f12"))
				ci.draw_rect(Rect2(cup + Vector2(-10, 12), Vector2(20, 5)), Color("c98f12"))
				Minigame.text(ci, cup + Vector2(38, 0), str(w), 32, Color("ffe66b"))
			var rows := [Players.NAMES[i], CarModels.LIST[j.model][1] + ("  (%s)" % CarModels.FEEL[CarModels.LIST[j.model][0]][5] if Opt.on("handling") and int(j.row) == 1 else ""), Hats.LIST[j.hat] if Opt.on("hats") else "(hats are off)", "PRO: steer + gas" if j.classic else ("PRINCESS: super easy" if j.princess else "LUCKY CHARM" if j.charm else "EASY: point to drive"), "%d BOTS" % (total - joined.size()) if total - joined.size() != 1 else "1 BOT"]
			if sides: rows[4] = Players.TEAM_NAME[who[i]]
			for q in 4 if solo else 5:
				var on: bool = int(j.row) == q and not j.ready
				var y := 563.0 + q * 43
				if on: _panel(ci, Rect2(r.position.x + 18, y - 21, r.size.x - 36, 42), Color(1, 1, 1, 0.16), Color.WHITE, 2)
				Minigame.text(ci, Vector2(c.x, y), "< %s >" % rows[q] if on else rows[q], 29, [col, Color("ffeeb0"), Color("ffc4e0"), Color("ff9cd2") if j.princess else Color("7dffa0") if j.charm else Color.WHITE, Players.TEAM_COL[who[i]] if sides else Color("c9d4ff")][q])
			Minigame.text(ci, Vector2(c.x, 782), "READY!" if j.ready else "press again when ready", 46 if j.ready else 26, Color("7dffa0") if j.ready else Color.WHITE)
		elif i < total or sides:
			_panel(ci, r, Color(1, 1, 1, 0.05), col.darkened(0.3), 4)
			_toy(ci, Vector2(c.x, 500), 3.6, col.darkened(0.45), -0.25)
			Minigame.text(ci, Vector2(c.x, 640), "BOT", 50, col)
			if sides: Minigame.text(ci, Vector2(c.x, 695), Players.TEAM_NAME[who[i]], 32, Players.TEAM_COL[who[i]])
			Minigame.text(ci, Vector2(c.x, 745), "press A / Enter / Space", 28)
			Minigame.text(ci, Vector2(c.x, 780), "to join", 28)
		else:
			_panel(ci, r, Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.15), 3)
			Minigame.text(ci, c, "EMPTY", 40, Color(1, 1, 1, 0.4))
		if sides: ci.draw_rect(Rect2(r.position + Vector2(24, -16), Vector2(r.size.x - 48, 14)), Players.TEAM_COL[who[i]])
	if full_t > 0.0 and sides:
		Minigame.text(ci, Vector2(960, 875), "THAT TEAM IS FULL: PICK THE OTHER ONE", 50, Color("ff9a9a"))
	else: Minigame.text(ci, Vector2(960, 875), "Up/Down: colour, car, hat, driving style%s      Left/Right: change" % ("" if solo else ", team" if sides else ", bots"), 36)
	Minigame.text(ci, Vector2(960, 965), "Keyboard: arrows + Enter, or WASD + Space      B / Backspace: %s" % ("back" if joined.size() < 2 else "leave"), 32, Color("c9d4ff"))

## [title, the line next to it]
func _entry_text(id: String) -> Array:
	var ttl := ""
	var sub := ""
	match id:
		"mix":
			ttl = "MINIGAME MIX"
			sub = "< %d games >  last one counts double" % MIXES[mix_sel]
		"quit": ttl = "QUIT"
		"update":
			var u := Updater.me
			ttl = {"loading": "UPDATE: %d%%" % u.percent(), "ready": "RESTART TO UPDATE", "failed": "UPDATE FAILED"}.get(u.state, "UPDATE")
			sub = "It is fetched while you play" if u.state == "loading" else "Choose for more" if u.state == "failed" else "Version %s is %s" % [u.news.get("version", ""), "here" if u.state == "ready" else "out"]
		"gp":
			ttl = "GRAND PRIX"
			sub = "< %d races >  the last one picks the next track" % GPS[gp_sel]
		"build":
			ttl = "DRIVE YOUR OWN TRACK"
			sub = "< %s >" % Builder.LABELS[Builder.THEMES[theme_sel]]
		"practice":
			ttl = "PRACTICE"
			sub = "< %s >  solo" % Tracks.names()[trial_sel % Tracks.count()]
		"extras":
			ttl = "EXTRAS"
			sub = "switch things on and off"
		"pads":
			ttl = "CONTROLLERS"
			sub = "Switch pad: swap A and B here"
		"music":
			ttl = "JUKEBOX"
			sub = "< %s >" % Sfx.juke_name()
		"racers":
			ttl = GAMES[id][0]
			sub = "< %s >" % TRACKS[track_sel]
		_:
			ttl = GAMES[id][0]
			sub = GAMES[id][1]
	return [ttl, sub]

func _draw_setup(ci: Node2D) -> void:
	_backdrop(ci)
	_draw_boss(ci, 40)
	var txt := _entry_text(pending)
	Minigame.text(ci, Vector2(960, 130), txt[0], 110, Color("ffe66b"))
	Minigame.text(ci, Vector2(960, 230), str(txt[1]).replace("< ", "").replace(" >", ""), 42)
	var qs: Array = Opt.SETUP[pending]
	var y := 560.0 - qs.size() * 60.0
	for k in qs.size():
		var on := k == setup_row
		var r := Rect2(260 - (20 if on else 0), y + k * 120, 1400 + (40 if on else 0), 104)
		_panel(ci, r, Color("ff5fa2") if on else Color(1, 1, 1, 0.07), Color.WHITE if on else Color(1, 1, 1, 0.15), 5 if on else 2)
		Minigame.text(ci, Vector2(520, r.get_center().y), qs[k][1], 38)
		var what: String = qs[k][2][Opt.pick(pending, qs[k])]
		Minigame.text(ci, Vector2(1180, r.get_center().y), "< %s >" % what if on else what, 38, Color("ffeeb0"))
	Minigame.text(ci, Vector2(960, 900), "A / Enter: on to the cars%s" % (" and teams" if _teamed() else ""), 46, Color("7dffa0"))
	Minigame.text(ci, Vector2(960, 985), "Up/Down: question      Left/Right: answer      B / Backspace: other game", 32, Color("c9d4ff"))

func _draw_menu(ci: Node2D) -> void:
	_backdrop(ci)
	_draw_boss(ci, 95)
	Minigame.text(ci, Vector2(960, 95), "TINY RACERS", 100, Color("ffe66b"))
	var h := minf(118.0, 830.0 / entries.size())
	for k in entries.size():
		var id: String = entries[k]
		var on := k == sel
		var r := Rect2(380 - (20 if on else 0), 175 + k * h, 1160 + (40 if on else 0), h - 14)
		_panel(ci, r, Color("ff5fa2") if on else Color(1, 1, 1, 0.07), Color.WHITE if on else Color(1, 1, 1, 0.15), 5 if on else 2)
		var txt := _entry_text(id)
		var ttl: String = txt[0]
		var sub: String = txt[1]
		if sub == "": Minigame.text(ci, r.get_center(), ttl, 46)
		else:
			Minigame.text(ci, r.get_center() + Vector2(-300, 0), ttl, 38)
			Minigame.text(ci, r.get_center() + Vector2(270, 0), sub, 27, Color("ffeeb0"))
	if entries[sel] == "racers" and Tracks.own_file(track_sel - 1) != "":
		Minigame.text(ci, Vector2(960, 1040), "Press Start / Esc again to remove %s" % TRACKS[track_sel] if ask_remove else "A / Enter: play      Start / Esc: remove this track", 30, Color("ff9a9a") if ask_remove else Color("c9d4ff"))
	else:
		Minigame.text(ci, Vector2(960, 1040), "Up/Down: game      Left/Right: track or length      A / Enter: choose", 30, Color("c9d4ff"))

func _draw_offer(ci: Node2D) -> void:
	Minigame.text(ci, Vector2(960, 755), "%s PICKS THE NEXT TRACK%s" % [Players.NAMES[gp_who], "  (DOUBLE POINTS!)" if mix_pos + 1 == mix.size() - 1 else ""], 46, Players.COLORS[gp_who])
	for k in gp_pick.size():
		var on := k == gp_cur
		var r := Rect2(150 + k * 550, 800, 520, 250)
		_panel(ci, r, Color("ff5fa2") if on else Color(1, 1, 1, 0.07), Color.WHITE if on else Color(1, 1, 1, 0.2), 6 if on else 2)
		var trk: Dictionary = Tracks.get_track(gp_pick[k])
		var box := Rect2(trk.pts[0], Vector2.ZERO)
		for p in trk.pts: box = box.expand(p)
		var s := minf(420.0 / box.size.x, 160.0 / box.size.y)
		var line := PackedVector2Array()
		for q in range(0, trk.pts.size(), 4): line.append(r.position + Vector2(260, 108) + (trk.pts[q] - box.get_center()) * s)
		line.append(line[0])
		ci.draw_polyline(line, Color(0.08, 0.06, 0.16), 15.0)
		ci.draw_polyline(line, Color.WHITE, 8.0)
		Minigame.text(ci, r.position + Vector2(260, 218), trk.name, 30)

func _draw_extras(ci: Node2D) -> void:
	_backdrop(ci)
	Minigame.text(ci, Vector2(960, 95), "EXTRAS", 90, Color("ffe66b"))
	var rows := ceili(Opt.DEFS.size() / float(EXTRA_COLS))
	var h := minf(112.0, 730.0 / rows)
	for k in Opt.DEFS.size():
		var d: Array = Opt.DEFS[k]
		var on: bool = Opt.on(d[0])
		var here := k == extra_sel
		var r := Rect2(75 + (k % EXTRA_COLS) * 595, 180 + (k / EXTRA_COLS) * h, 580, h - 14)
		_panel(ci, r, Color("ff5fa2") if here else Color(1, 1, 1, 0.07), Color.WHITE if here else Color(1, 1, 1, 0.15), 5 if here else 2)
		var y := r.get_center().y
		Minigame.text(ci, Vector2(r.position.x + 225, y), d[1], 34, Color.WHITE if on else Color(1, 1, 1, 0.9 if here else 0.55))
		_panel(ci, Rect2(r.end.x - 122, y - 25, 104, 50), Color("2fae5d") if on else Color("4a4668"), Color.WHITE, 3)
		Minigame.text(ci, Vector2(r.end.x - 70, y), "ON" if on else "OFF", 30)
	Minigame.text(ci, Vector2(960, 965), Opt.DEFS[extra_sel][2], 42, Color("ffeeb0"))
	Minigame.text(ci, Vector2(960, 1040), "A / Enter: on or off      B / Backspace: back", 30, Color("c9d4ff"))

const AGAIN = "A / Enter: PLAY AGAIN      Start / Esc: change rules or teams      B / Backspace: menu"

func _draw_result(ci: Node2D) -> void:
	_backdrop(ci)
	var final := mix_pos < 0 or mix_pos == mix.size() - 1
	var win: int = ranking[0]
	var champ: String = Players.TEAM_NAME[Players.team(win)] if _teamed() and game_id != "bombtag" or _teamed() and final else Players.NAMES[win]
	if final and Opt.on("podium"):
		Podium.draw(ci, ranking, t, champ + (" WINS THE GRAND PRIX!" if gp else " WINS!"))
		if mix_pos >= 0 and t > 2.0:
			for k in ranking.size(): Minigame.text(ci, Vector2([960, 600, 1320, 1690][k], 1000), "%d points" % Players.roster[ranking[k]].score, 34)
		if t > 1.0: Minigame.text(ci, Vector2(960, 1050), AGAIN, 34, Color("ffe66b"))
		return
	Minigame.text(ci, Vector2(960, 120), champ + (" WINS!" if final else " WINS RACE %d!" % (mix_pos + 1) if gp else " TAKES " + GAMES[game_id][0] + "!"), 120 if final else 80, Players.COLORS[win])
	var order: Array = ranking.duplicate()
	if mix_pos >= 0 and not final:
		order.sort_custom(func(a, b): return Players.roster[a].score > Players.roster[b].score if Players.roster[a].score != Players.roster[b].score else ranking.find(a) < ranking.find(b))
	for k in order.size():
		var i: int = order[k]
		var slide := clampf(t * 3.0 - k * 0.3, 0.0, 1.0)
		var r := Rect2(360 + (1.0 - slide) * 1600.0, (180 if _choosing() else 250) + k * (138 if _choosing() else 150), 1200, 126)
		_panel(ci, r, Players.COLORS[i].darkened(0.6), Players.COLORS[i], 6)
		Minigame.text(ci, r.position + Vector2(70, 63), str(k + 1), 70)
		_toy(ci, r.position + Vector2(210, 63), 2.0, Players.COLORS[i], sin(t * 8.0) * 0.2 if k == 0 else 0.0, Players.roster[i].get("model", 0), Hats.of(i))
		Minigame.text(ci, r.position + Vector2(520, 63), Players.NAMES[i] + (" (bot)" if Players.is_bot(i) else ""), 56, Players.COLORS[i])
		if mix_pos >= 0:
			Minigame.text(ci, r.position + Vector2(1090, 63), str(Players.roster[i].score), 72)
			if gain[i] > 0: Minigame.text(ci, r.position + Vector2(930, 63), "+%d" % gain[i], 50, Color("7dffa0"))
	if _choosing():
		_draw_offer(ci)
		return
	var foot := AGAIN
	if not final:
		var last := mix_pos + 1 == mix.size() - 1
		foot = "Next (%d/%d): %s%s" % [mix_pos + 2, mix.size(), GAMES[mix[mix_pos + 1]][0], "  DOUBLE POINTS!" if last else ""]
	Minigame.text(ci, Vector2(960, 950), foot, 34 if final else 50, Color("ffe66b"))
