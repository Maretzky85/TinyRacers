class_name Match
extends RefCounted
## What is played from the lobby to the podium: one game, a Minigame Mix or a Grand Prix. Knows which game comes next
## and who is ahead. No screens, no sound. Players are indexes into Players.roster, which says who is a bot and in
## which team. main.gd plays current(), calls record() with its ranking, then advance() unless is_last().
const MIX_POINTS = {4: [3, 2, 1, 0], 3: [3, 1, 0], 2: [2, 0], 1: [1]}
const GP_POINTS = {4: [10, 7, 4, 2], 3: [10, 6, 3], 2: [10, 5], 1: [10]}
var kind := "single"        # "single" | "mix" | "gp"
var games: Array = []       # ids, in order
var at := 0                 # the one being played, or just finished
var points: Array = []      # per player, whole match; stays 0 in a single game
var gain: Array = []        # per player, from the last game
var offer: Array = []       # Grand Prix, between two races: three tracks to choose from
var picker := 0             # and who chooses: the human furthest behind
var _opts := {}             # for the current game
var _rules := {}            # answers of the setup screen, for every game
var _result: Array = []     # ranking of the last game
var _unused: Array = []     # Grand Prix: tracks not raced yet

func _init(what: String, ids: Array, opts: Dictionary, rules: Dictionary) -> void:
	kind = what
	games = ids
	_opts = opts
	_rules = rules
	points.resize(Players.roster.size())
	points.fill(0)
	gain = points.duplicate()

static func single(id: String, opts: Dictionary, rules := {}) -> Match:
	return Match.new("single", [id], opts, rules)

## count games out of pool: each once before any comes back, never the same twice in a row.
static func mix(count: int, pool: Array, rules := {}) -> Match:
	var ids: Array = []
	var bag: Array = []
	while ids.size() < count:
		if bag.is_empty():
			bag = pool.duplicate()
			bag.shuffle()
			if ids.size() > 0 and bag[-1] == ids[-1]: bag.reverse()
		ids.append(bag.pop_back())
	return Match.new("mix", ids, {"rounds": 2}, rules)

static func grand_prix(races: int, track_count: int, rules := {}) -> Match:
	var ids: Array = []
	ids.resize(races)
	ids.fill("racers")
	var first := randi() % track_count
	var m := Match.new("gp", ids, {}, rules)
	m._unused = range(track_count)
	m._race_on(first)
	return m

func _race_on(track: int) -> void:
	_unused.erase(track)
	_opts = {"rounds": 3, "track": track}

func id() -> String:
	return games[at]

## What the current game gets as its opts.
func opts() -> Dictionary:
	return _opts.merged(_rules)

func is_series() -> bool:
	return kind != "single"

func is_last() -> bool:
	return at == games.size() - 1

## The last game of a series counts double. Asked before it starts.
func doubled_next() -> bool:
	return is_series() and at + 1 == games.size() - 1

## The current game is over; ranking: player indexes, best first.
func record(ranking: Array) -> void:
	_result = ranking
	gain.fill(0)
	if not is_series(): return
	var table: Array = (GP_POINTS if kind == "gp" else MIX_POINTS)[ranking.size()]
	for place in ranking.size():
		gain[ranking[place]] = table[place] * (2 if is_last() else 1)
		points[ranking[place]] += gain[ranking[place]]
	if kind == "gp" and not is_last(): _make_offer()

func _make_offer() -> void:
	var free := _unused.duplicate()
	free.shuffle()
	offer = free.slice(0, 3)
	var humans := range(points.size()).filter(func(i): return not Players.is_bot(i))
	humans.sort_custom(func(a, b): return points[a] < points[b])
	picker = humans[0] if not humans.is_empty() else 0

## On to the next game. pick: which of the offered tracks.
func advance(pick := 0) -> void:
	at += 1
	if kind == "gp": _race_on(offer[pick])
	offer = []

## Of the game just played; after the last one, of the whole match.
func winner() -> int:
	return standings()[0] if is_last() else _result[0]

## Best first. The last result breaks ties. At the end of a 2 v 2 both winners stand before both losers.
func standings() -> Array:
	var order := _result.duplicate()
	if not is_series(): return order
	var by_team := is_last() and int(_rules.get("teams", 0)) == 1
	var ahead := _team_ahead() if by_team else -1
	order.sort_custom(func(a, b):
		if by_team and Players.team(a) != Players.team(b): return Players.team(a) == ahead
		return points[a] > points[b] if points[a] != points[b] else _result.find(a) < _result.find(b))
	return order

func _team_ahead() -> int:
	var sum := [0, 0]
	for i in points.size(): sum[Players.team(i)] += points[i]
	if sum[0] == sum[1]: return Players.team(_result[0])
	return 0 if sum[0] > sum[1] else 1
