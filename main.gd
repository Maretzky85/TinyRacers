extends Node
## Menu (game and track, any device) -> setup (rules of this game) -> lobby (who plays, cars) -> game -> results -> menu.
const GAMES = {
	"racers": ["TINY RACERS", "Keep up with the pack"],
	"football": ["CAR FOOTBALL", "2 against 2 or all for all"],
	"sumo": ["SUMO BUMPERS", "Knock everyone off the arena"],
	"balloons": ["BALLOON BATTLE", "Pop theirs, guard yours"],
	"bombtag": ["BOMB TAG", "Don't be holding it"]}
const Tracks = preload("res://games/tracks.gd")
const MenuArt = preload("res://screens.gd")
var TRACKS: Array = ["RANDOM"] + Tracks.names()
const GPS = [3, 5, 7]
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
var game: Minigame
var game_id := ""
var series: Match           # what is being played, or was last
var gp_sel := 1
var offer_sel := 1
var t := 0.0
var paused := false
var ui: Painter
var art := MenuArt.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	randomize()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	ui = Painter.make(layer, _draw_ui)
	entries = ["racers", "football", "sumo", "balloons", "bombtag", "mix", "music", "extras", "pads", "quit"]   # six photos, then the signs
	add_child(art)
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
		"race": _race()
		"versus": _versus()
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
			if choosing():
				var s := Players.get_state(Players.roster[series.picker].dev)
				if s.nx_just != 0:
					offer_sel = posmod(offer_sel + int(s.nx_just), series.offer.size())
					Sfx.play("bump", -8)
				if t > 1.0 and s.action_just or t > 20.0: _next()
				elif _menu_just("back") and t > 1.0: _to_menu()
			elif t > (1.6 if finished() else 1.0) and _menu_just("action") or not finished() and t > 7.0: _next()
			elif _menu_just("back") and t > 1.0: _to_menu()
			elif finished() and _menu_just("start") and t > 1.0: _again_other()

func _set_pause(p: bool) -> void:
	paused = p
	get_tree().paused = p

## The first player works the menus, so the others cannot jump about in them. Before anybody has joined it is any
## device, then whoever picked the game. If the first player's controller is off, the next player takes over.
func _menu_devs() -> Array:
	var here := Players.devices()
	for j in joined:
		if here.has(j.dev): return [j.dev]
	if state in ["setup", "pads", "update", "race"] and here.has(chooser): return [chooser]
	return here

func _menu_just(what: String) -> bool:
	return _menu_devs().any(func(d): return Players.get_state(d).get(what + "_just", false))

## Who that is, for the bottom line of the menu; "" while it is anybody.
func _draw_boss(ci: Node2D, y: float) -> void:
	var d := _menu_devs()
	for k in joined.size():
		if d.size() == 1 and joined[k].dev == d[0] and joined.size() > 1: art.tape(ci, Vector2(1640, y), "%s CHOOSES" % Players.NAMES[k], 28, Players.COLORS[k])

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
			_go(_picked_in())
			return
		if s.action_just:
			Sfx.play("pick")
			_enter_lobby(pending)
			return

func teamed() -> bool:
	return int(Opt.answers(pending).get("teams", 0)) == 1

## Everybody's team: humans as they picked, bots where somebody is missing.
func team_list() -> Array:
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
			if not me.ready and teamed() and joined.filter(func(j): return j.ready and j.team == me.team).size() >= 2:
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
				4 when teamed(): me.team = 1 - int(me.team)
				4: total = clampi(total + int(s.nx_just), maxi(2, joined.size()), 4)
			Sfx.play("bump", -6)
	_colors()
	if joined.size() > 0 and joined.all(func(j): return j.ready):
		Players.roster = []
		var side := team_list()
		for j in joined: Players.roster.append({"dev": j.dev, "classic": j.classic, "charm": j.charm, "princess": j.princess, "model": j.model, "hat": j.hat})
		while not solo and Players.roster.size() < (4 if teamed() else total): Players.roster.append({"dev": "bot", "classic": false, "model": randi() % CarModels.LIST.size(), "hat": randi() % Hats.LIST.size()})
		for i in Players.roster.size(): Players.roster[i]["team"] = side[i]
		Sfx.play("go")
		if teamed(): _go("versus")
		else: _choose(pending)

## 2 v 2: who is with whom, for some seconds or until somebody presses.
func _versus() -> void:
	if t > 5.0 or t > 0.6 and Players.any_just("action"): _choose(pending)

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
	_go("setup" if Opt.SETUP.has(pending) else _picked_in())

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
func update_page() -> Array:
	var u := Updater.me
	var site := ["OPEN THE DOWNLOAD PAGE", func(): OS.shell_open(Updater.site)]
	var have := "You have %s. Your tracks, wins and settings stay." % Updater.mine()
	match u.state:
		"ready": return ["RESTART TO UPDATE?", ["Version %s is here. It is also installed when you quit the game." % u.news.version, have], [["RESTART NOW", u.restart], ["WHEN I QUIT", Callable()]]]
		"failed": return ["THE UPDATE FAILED", ["This version still works.", "No internet, or no room on the disk?"], [["TRY AGAIN", u.start] if u.can_swap() else site, site, ["NOT NOW", Callable()]]]
	if u.can_swap(): return ["VERSION %s IS OUT" % u.news.get("version", ""), [have, "It is fetched while you play."], [["UPDATE  (%d MB)" % u.megabytes(), u.start], ["NOT NOW", u.not_now]]]
	return ["VERSION %s IS OUT" % u.news.get("version", ""), [have, "This copy cannot replace itself: fetch the new one from the download page."], [site, ["NOT NOW", u.not_now]]]

func _update() -> void:
	if t < 0.6: return   # a button meant for the menu is no answer
	var b: Array = update_page()[2]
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

func _menu() -> void:
	_follow_update()
	if t < 0.2 or state != "menu": return
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		if s.nx_just != 0 or s.ny_just != 0:
			sel = MenuArt.step(sel, int(s.nx_just), int(s.ny_just), entries.size())
			Sfx.play("bump", -8)
		if s.action_just:
			Sfx.play("pick")
			chooser = dev
			match entries[sel]:
				"quit": get_tree().quit()
				"racers": _go("race")
				"extras": _go("extras")
				"update":
					if Updater.me.state != "loading": _open_update()
				"pads":
					controllers = Controllers.new()
					_go("pads")
				"music": Sfx.juke_step(1)
				_: _enter_setup(entries[sel])
			return

## What to do with the cars: one race, Grand Prix, practice or an own track. Left/right picks the track.
var race_sel := 0

func _race() -> void:
	if t < 0.2: return
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		var id: String = MenuArt.MODES[race_sel][0]
		if s.ny_just != 0: race_sel = posmod(race_sel + int(s.ny_just), MenuArt.MODES.size())
		elif s.nx_just != 0:
			match id:
				"racers": track_sel = posmod(track_sel + int(s.nx_just), TRACKS.size())
				"practice": trial_sel = posmod(trial_sel + int(s.nx_just), Tracks.count())
				"gp": gp_sel = posmod(gp_sel + int(s.nx_just), GPS.size())
				"build": theme_sel = posmod(theme_sel + int(s.nx_just), Builder.THEMES.size())
		if s.nx_just != 0 or s.ny_just != 0:
			ask_remove = false
			Sfx.play("bump", -8)
		if s.start_just and id == "racers" and Tracks.own_file(track_sel - 1) != "":
			if ask_remove and Tracks.remove_own(track_sel - 1):
				TRACKS = ["RANDOM"] + Tracks.names()
				track_sel = 0
				Sfx.play("splat")
			ask_remove = not ask_remove and track_sel > 0
		if s.back_just:
			ask_remove = false
			Sfx.play("splat", -8)
			_go("menu")
			return
		if s.action_just:
			ask_remove = false
			Sfx.play("pick")
			chooser = dev
			_enter_setup(id)
			return

## The menu a game was picked in.
func _picked_in() -> String:
	return "race" if MenuArt.MODES.any(func(q): return q[0] == pending) else "menu"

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
		_go("race")
		return
	Tracks.reload()
	TRACKS = ["RANDOM"] + Tracks.names()
	track_sel = Tracks.count()   # the newest is the last one
	sel = 0
	race_sel = 0
	pending = "racers"
	_play(Match.single("racers", {"track": track_sel - 1}, Opt.answers(pending)))

const Controllers = preload("res://controllers.gd")
var controllers: Controllers

var extra_col := 0
var extra_row := 0

func extra_id() -> String: return Opt.GROUPS[extra_col][1][extra_row]

func _extras() -> void:
	if t < 0.2: return
	for dev in _menu_devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0: extra_row = posmod(extra_row + int(s.ny_just), Opt.GROUPS[extra_col][1].size())
		elif s.nx_just != 0:
			extra_col = posmod(extra_col + int(s.nx_just), Opt.GROUPS.size())
			extra_row = mini(extra_row, Opt.GROUPS[extra_col][1].size() - 1)
		if s.ny_just != 0 or s.nx_just != 0: Sfx.play("bump", -8)
		if s.action_just:
			Opt.toggle(extra_id())
			Sfx.play("pick")
		if s.back_just:
			_go("menu")
			return

## Starts it with the players in Players.roster.
func _choose(id: String) -> void:
	if id == "build":
		_build_track()
		return
	var rules := Opt.answers(id)
	match id:
		"practice": _play(Match.single("racers", {"trial": 1, "track": trial_sel, "weather": "none", "night": 0}))
		"gp": _play(Match.grand_prix(GPS[gp_sel], Tracks.count(), rules))
		"mix": _play(Match.mix(int(rules.games), entries.filter(func(e): return GAMES.has(e)), rules))
		"racers": _play(Match.single(id, {"track": track_sel - 1}, rules))
		_: _play(Match.single(id, {}, rules))

func _play(what: Match) -> void:
	series = what
	_launch()

func _launch() -> void:
	game_id = series.id()
	game = load("res://games/%s.gd" % game_id).new()
	game.opts = series.opts()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.finished.connect(_on_finished)
	add_child(game)
	Players.standin = not game.opts.has("trial")
	_go("play")

func _on_finished(r: Array) -> void:
	series.record(r)
	offer_sel = 1
	if finished() and not Players.is_bot(series.winner()): Opt.add_win(Players.NAMES[series.winner()])
	Players.standin = not finished()
	_drop_game.call_deferred()
	Sfx.play("win")
	Sfx.play_music("menu")
	_go("result")

## Grand Prix: whoever is last (of the humans) picks the next track out of three.
func choosing() -> bool:
	return not series.offer.is_empty() and Opt.on("vote")

func _drop_game() -> void:
	if is_instance_valid(game): game.queue_free()
	game = null

func _next() -> void:
	if finished():
		_rematch()
		return
	series.advance(offer_sel if choosing() else 0)
	_launch()

## That was the last game of the match, not one in the middle of a mix or Grand Prix.
func finished() -> bool:
	return series.is_last()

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
func _draw_ui(ci: Node2D) -> void:
	match state:
		"lobby": art.draw_lobby(ci, self)
		"versus": art.draw_versus(ci, self)
		"menu": art.draw_menu(ci, self)
		"race": art.draw_race(ci, self)
		"extras": art.draw_extras(ci, self)
		"update": art.draw_update(ci, self)
		"setup": art.draw_setup(ci, self)
		"pads": art.draw_pads(ci, self)
		"result": art.draw_result(ci, self)
		"play":
			if paused: art.draw_pause(ci, self)
	if state in ["menu", "race", "setup"]: _draw_boss(ci, 46)

## Whose buttons the hints show.
func hint_dev() -> String:
	return Hint.who(_menu_devs())

func ticks() -> float: return Time.get_ticks_msec() / 1000.0

## [title, the line next to it]
func entry_text(id: String) -> Array:
	var ttl := ""
	var sub := ""
	match id:
		"mix":
			ttl = "MINIGAME MIX"
			sub = "%d games, the last one counts double" % Opt.answers("mix").games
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
			sub = "next song      (now: %s)" % Sfx.juke_name()
		"racers":
			ttl = GAMES[id][0]
			sub = "%d tracks, Grand Prix, practice, or your own road" % Tracks.count() if state == "menu" else "< %s >" % TRACKS[track_sel]
		_:
			ttl = GAMES[id][0]
			sub = GAMES[id][1]
	return [ttl, sub]
