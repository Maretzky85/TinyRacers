extends Node
## Menu (game and track, any device) -> setup (rules of this game) -> lobby (who plays, cars) -> game -> results -> menu.
## This file decides which screen comes next and starts and ends the games. What a screen does and how it looks is in
## menus/, who plays is in lobby.gd, the points are in match.gd.
const GAMES = ["racers", "football", "sumo", "balloons", "bombtag"]
const Tracks = preload("res://games/tracks.gd")
const Builder = preload("res://games/builder.gd")
const MenuArt = preload("res://menu_art.gd")
var state := "menu"         # a key of screens, "play" or "build"
var screens := {"menu": preload("res://menus/home.gd").new(), "race": preload("res://menus/race.gd").new(), "setup": preload("res://menus/setup.gd").new(),
	"lobby": preload("res://menus/cars.gd").new(), "versus": preload("res://menus/versus.gd").new(), "result": preload("res://menus/result.gd").new(), "extras": preload("res://menus/extras.gd").new(),
	"pads": preload("res://menus/pads.gd").new(), "update": preload("res://menus/update.gd").new(), "pause": preload("res://menus/pause.gd").new()}
var lobby := Lobby.new()
var chooser := ""           # device that picked the game
var pending := ""           # the game picked in the menu, starts when everybody is ready
var game: Minigame
var game_id := ""
var series: Match           # what is being played, or was last
var builder: Node2D
var t := 0.0                # seconds since this screen came up
var paused := false
var ui: Painter
var art := MenuArt.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	randomize()
	for s: MenuScreen in screens.values():
		s.main = self
		s.art = art
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	ui = Painter.make(layer, _draw_ui)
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

func go(s: String) -> void:
	state = s
	t = 0.0
	if screens.has(s): screens[s].open()

## The screen that is up, null during a game.
func _screen() -> MenuScreen:
	return screens.get("pause" if paused else state)

func _physics_process(dt: float) -> void:
	t += dt
	var s := _screen()
	if s: s.step(dt)
	elif state == "play" and Players.any_just("start"): pause(true)

func pause(p: bool) -> void:
	paused = p
	get_tree().paused = p

## The first player works the menus, so the others cannot jump about in them. Before anybody has joined it is any
## device, then whoever picked the game. If the first player's controller is off, the next player takes over.
func devs() -> Array:
	var here := Players.devices()
	for j in lobby.joined:
		if here.has(j.dev): return [j.dev]
	if state in ["setup", "pads", "update", "race"] and here.has(chooser): return [chooser]
	return here

func just(what: String) -> bool:
	return devs().any(func(d): return Players.get_state(d).get(what + "_just", false))

## Whose buttons the hints show.
func hint_dev() -> String:
	return Hint.who(devs())

## Who that is, for the bottom line of the menu; "" while it is anybody.
func _draw_boss(ci: Node2D, y: float) -> void:
	var d := devs()
	for k in lobby.joined.size():
		if d.size() == 1 and lobby.joined[k].dev == d[0] and lobby.joined.size() > 1: art.tape(ci, Vector2(1640, y), "%s CHOOSES" % Players.NAMES[k], 28, Players.COLORS[k])

# ---------------------------------------------------------------- from the menu into a game
## Rules of the picked game (Opt.SETUP). Games without questions go straight to the lobby.
func enter_setup(id: String) -> void:
	pending = id
	screens.setup.row = 0
	if Opt.SETUP.has(id): go("setup")
	else: enter_lobby(id)

func enter_lobby(id: String) -> void:
	pending = id
	lobby.open(chooser, id == "practice", teamed())
	go("lobby")

func leave_lobby() -> void:
	lobby.close()
	go("setup" if Opt.SETUP.has(pending) else picked_in())

## The menu a game was picked in.
func picked_in() -> String:
	return "race" if screens.race.has(pending) else "menu"

## Will the picked game be played 2 v 2? What is being played: series.teams.
func teamed() -> bool:
	return int(Opt.answers(pending).get("teams", 0)) == 1

## Starts it with the players in Players.roster.
func start(id: String) -> void:
	var rules := Opt.answers(id)
	if rules.has("teams"): rules.teams = int(lobby.sides)   # as they chose their cars; a new track is raced without teams
	if id == "build": _build_track()
	elif screens.race.has(id): _play(screens.race.match_for(id, rules))
	elif id == "mix": _play(Match.mix(int(rules.games), GAMES, rules))
	else: _play(Match.single(id, {}, rules))

func _build_track() -> void:
	builder = Builder.new()
	builder.theme = screens.race.theme()
	builder.done.connect(_track_built)
	add_child(builder)
	go("build")

func _track_built(path: String) -> void:
	builder.queue_free()
	builder = null
	if path == "":
		go("race")
		return
	screens.race.pick_newest()
	screens.menu.sel = 0
	pending = "racers"
	start(pending)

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
	go("play")

func _on_finished(r: Array) -> void:
	series.record(r)
	if finished():
		for i in series.winners():
			if not Players.is_bot(i): Opt.add_win(Players.NAMES[i])
	Players.standin = not finished()
	_drop_game.call_deferred()
	Sfx.play("win")
	Sfx.play_music("menu")
	go("result")

func _drop_game() -> void:
	if is_instance_valid(game): game.queue_free()
	game = null

## On from the results. offer: which of series.offer is the next track.
func next(offer: int) -> void:
	if finished():
		_rematch()
		return
	series.advance(offer)
	_launch()

## That was the last game of the match, not one in the middle of a mix or Grand Prix.
func finished() -> bool:
	return series.is_last()

## The same game with the same players, cars, teams and rules. Without a player (tests) back to the menu.
func _rematch() -> void:
	if pending == "" or lobby.joined.is_empty():
		to_menu()
		return
	Sfx.play("go")
	start(pending)

## Same game, but let us change teams, cars or rules first.
func change_rules() -> void:
	if pending == "":
		to_menu()
		return
	Players.standin = false
	Sfx.play("pick")
	enter_setup(pending)

func to_menu() -> void:
	Players.standin = false
	lobby.close()
	_drop_game()
	Sfx.play_music("menu")
	go("menu")

func _draw_ui(ci: Node2D) -> void:
	var s := _screen()
	if s: s.draw(ci)
	if state in ["menu", "race", "setup"]: _draw_boss(ci, 46)
