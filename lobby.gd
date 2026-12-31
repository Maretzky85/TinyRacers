class_name Lobby
extends RefCounted
## Who plays, in which car, in which colour and on which side. Knows nothing of screens: open() it, call step() every
## tick until it says how it ended, then the players are in Players.roster. menus/cars.gd draws it.
const STYLES = ["EASY", "LUCKY CHARM", "PRINCESS", "PRO"]   # j.style; the princess has the lucky charm too
enum {COLOR, MODEL, HAT, STYLE, LAST}                       # j.row; LAST = team, or how many cars
var joined: Array = []      # [{dev, model, hat, color, style, team, row, ready}], in the order of the colours on screen
var total := 4              # cars including bots
var solo := false           # practice: one player, no bots
var sides := false          # 2 v 2
var full_t := 0.0           # >0: somebody wanted into a team that is full
var _crowd: Array = []      # everybody else, while one player practises
var _left := {}             # device: what its player had picked before leaving

## chooser: the device that picked the game. It is in; the others join, or are still in from the last game.
func open(chooser: String, alone: bool, teams: bool) -> void:
	close()
	solo = alone
	sides = teams
	if not joined.any(func(j): return j.dev == chooser) and joined.size() < 4: join(chooser)
	for j in joined:
		j.ready = false
		j.row = 0
	if solo:
		_crowd = joined
		joined = _crowd.filter(func(j): return j.dev == chooser)
		if joined.is_empty(): joined = [_crowd[0]]
	_colors()

## Practice is over: the others are back.
func close() -> void:
	if _crowd.is_empty(): return
	joined = _crowd
	_crowd = []
	_colors()

## "" = still choosing, "back" = nobody wants to play, "go" = everybody is ready and Players.roster is filled.
func step(dt: float) -> String:
	full_t -= dt
	var here := Players.devices()
	var gone := joined.filter(func(j): return not here.has(j.dev))
	if not gone.is_empty():   # controller switched off: free the place, but remember the car
		for j in gone: leave(j)
		Sfx.play("splat", -8)
		if joined.is_empty(): return "back"
	for dev in here:
		var s := Players.get_state(dev)
		var me = null
		for j in joined:
			if j.dev == dev: me = j
		if me == null:
			if (s.action_just or s.start_just and dev != "kb1") and joined.size() < (1 if solo else 4):
				join(dev)
				Sfx.play("pick")
		elif s.back_just:
			Sfx.play("splat", -8)
			if me.ready: me.ready = false
			elif joined.size() == 1: return "back"
			else: leave(me)
		elif s.action_just:
			if not me.ready and sides and joined.filter(func(j): return j.ready and j.team == me.team).size() >= 2:
				full_t = 2.5   # two are enough for one team
				me.row = LAST
				Sfx.play("splat", -6)
				continue
			me.ready = not me.ready
			Sfx.play("beep")
		elif s.ny_just != 0 and not me.ready:
			me.row = posmod(int(me.row) + int(s.ny_just), LAST if solo else LAST + 1)
			Sfx.play("bump", -8)
		elif s.nx_just != 0 and not me.ready:
			_change(me, int(s.nx_just))
			Sfx.play("bump", -6)
	_colors()
	if joined.is_empty() or not joined.all(func(j): return j.ready): return ""
	_fill()
	Sfx.play("go")
	return "go"

func _change(me: Dictionary, d: int) -> void:
	match int(me.row):
		COLOR: me.color = _free_color(int(me.color) + d, d)
		MODEL: me.model = posmod(int(me.model) + d, CarModels.LIST.size())
		HAT: me.hat = posmod(int(me.hat) + d, Hats.LIST.size())
		STYLE: me.style = posmod(int(me.style) + d, STYLES.size())
		LAST when sides: me.team = 1 - int(me.team)
		LAST: total = clampi(total + d, maxi(2, joined.size()), 4)

func join(dev: String) -> void:
	var j := {"dev": dev, "style": 0, "model": 0, "hat": 0, "color": joined.size(), "team": 0 if joined.filter(func(q): return q.team == 0).size() < 2 else 1}
	if _left.has(dev): j = _left[dev]
	j.ready = false
	j.row = 0
	j.color = _free_color(int(j.color), 1)
	joined.append(j)
	total = maxi(total, joined.size())

func leave(j: Dictionary) -> void:
	joined.erase(j)
	_left[j.dev] = j

## Everybody's team: humans as they picked, bots where somebody is missing.
func team_list() -> Array:
	var out := joined.map(func(j): return int(j.team))
	while out.size() < 4: out.append(0 if out.count(0) <= out.count(1) else 1)
	return out

func _fill() -> void:
	var side := team_list()
	Players.roster = joined.map(func(j): return {"dev": j.dev, "classic": j.style == 3, "charm": j.style in [1, 2], "princess": j.style == 2, "model": j.model, "hat": j.hat})
	while not solo and Players.roster.size() < (4 if sides else total): Players.roster.append({"dev": "bot", "classic": false, "model": randi() % CarModels.LIST.size(), "hat": randi() % Hats.LIST.size()})
	for i in Players.roster.size(): Players.roster[i]["team"] = side[i]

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
