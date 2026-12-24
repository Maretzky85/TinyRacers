extends Node
## Extras the players can switch on and off (menu: EXTRAS). Use Opt.on("id"). Saved in user://extras.cfg.
const PATH = "user://extras.cfg"
const DEFS = [   # id, label, what it does, on by default
	["models", "CAR MODELS", "Everybody drives the car they picked", true],
	["handling", "CAR HANDLING", "Heavy bus, nimble mini, wild hot rod...", true],
	["hats", "HATS", "Pick a hat in the lobby; the leader wears a crown", true],
	["luck", "LUCKY EVENTS", "Cat, swaps, jackpots, bonus stars", true],
	["presents", "MORE PRESENTS", "Giant car, bubble shield, grappling hook", true],
	["engines", "ENGINE SOUNDS", "Quiet motors and squealing tyres", true],
	["horn", "HORN", "Honk when you have no present to use", true],
	["drift", "DRIFT BOOST", "For good drivers: a long slide gives a little turbo", false],
	["bees", "BEES", "Out of the round? Fly on and drop honey", true],
	["teams", "TEAMS 2 v 2", "First and last car against the two in between", false],
	["records", "WIN COUNTER", "Lobby shows how often each colour has won", true],
	["speed", "SPEED SIGNS", "Flames and a ring for turbo, wind for catching up", true],
	["names", "PRESENT NAMES", "Says what you got when you pick up a present", true],
	["vote", "LAST PICKS THE TRACK", "Grand Prix: the last player chooses what comes next", true],
	["podium", "PODIUM", "Trophy, fireworks and confetti at the end", true],
	["relay", "BUILD TOGETHER", "Own track: the wheel goes round every 7 seconds", true],
	["santa", "SANTA", "Now and then a sleigh drops presents on the road", true],
	["reverse", "REVERSE TRACKS", "One race in four is driven the other way round", true],
	["photo", "PHOTO FINISH", "Slow motion and a real snapshot when a round is won", true],
	["visitors", "UFO AND POLICE", "Sometimes they come for whoever is leading", true],
	["cuts", "SHORTCUTS", "Trails across the corners; a barrier keeps the leader out", true],
	["crazy", "CRAZY ROUNDS", "One round in three has a silly rule", true],
	["night", "NIGHT RACES", "One race in four is run by headlight", true],
	["weather", "WEATHER", "Sometimes rain or snow: less grip", true],
	["hazards", "MOVING HAZARDS", "Trams, sprinkler, toast, trains...", true],
	["flash", "ENLARGER FLASH", "Darkroom: everybody is blinded for a second", true],
	["tiles", "FAST TABLE", "Paints the table once instead of every frame", true],
	["light", "LIGHTER GRAPHICS", "If it stutters: rougher edges, no night, less rain", false],
	["fps", "FRAME COUNTER", "Shows frames per second", false],
]
var values := {}
var save := true
var volume := {"Music": 8, "Effects": 8}   # 0 (silent) to 10; 8 is the normal mix
var wins := {}             # colour name: matches won by a human

func _ready() -> void:
	defaults()
	# Test runs (headless or tools/) must not depend on, or change, what the players chose.
	save = DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty()
	var rec := ConfigFile.new()
	if save and rec.load("user://records.cfg") == OK and rec.has_section("wins"):
		for k in rec.get_section_keys("wins"): wins[k] = int(rec.get_value("wins", k))
	var c := ConfigFile.new()
	if save and c.load(PATH) == OK:
		for d in DEFS: values[d[0]] = bool(c.get_value("extras", d[0], d[3]))
		for k in volume: volume[k] = clampi(int(c.get_value("volume", k, 8)), 0, 10)
	for k: String in volume:
		if AudioServer.get_bus_index(k) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, k)
		_apply(k)

func add_win(who: String) -> void:
	if not save: return
	wins[who] = int(wins.get(who, 0)) + 1
	var c := ConfigFile.new()
	for k in wins: c.set_value("wins", k, wins[k])
	c.save("user://records.cfg")

func defaults() -> void:
	for d in DEFS: values[d[0]] = d[3]

func on(id: String) -> bool:
	return values.get(id, false)

func toggle(id: String) -> void:
	values[id] = not on(id)
	_write()

func set_volume(k: String, d: int) -> void:
	volume[k] = clampi(volume[k] + d, 0, 10)
	_apply(k)
	_write()

func _apply(k: String) -> void:
	var b := AudioServer.get_bus_index(k)
	AudioServer.set_bus_mute(b, volume[k] == 0)
	AudioServer.set_bus_volume_db(b, linear_to_db(maxf(volume[k], 0.1) / 8.0))

func _write() -> void:
	if not save: return
	var c := ConfigFile.new()
	for k in values: c.set_value("extras", k, values[k])
	for k in volume: c.set_value("volume", k, volume[k])
	c.save(PATH)
