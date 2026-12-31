extends "res://tools/bench.gd"
## Points, ties, teams and track offers of match.gd, no game is played. Prints MATCHTEST OK or what is wrong.
## Players 0 and 1 are humans unless told otherwise; teams 0+1 against 2+3.
func seats(n: int, humans := 2) -> void:
	Players.roster = []
	for i in n: Players.roster.append({"dev": "kb%d" % i if i < humans else "bot", "team": i / 2})

## Plays the whole match with these results.
func play(m: Match, results: Array) -> Match:
	for k in results.size():
		if k > 0: m.advance()
		m.record(results[k])
	return m

func _ready() -> void:
	seed(1)
	seats(4)
	var m := Match.single("sumo", {"best": 5}, {"best": 3, "teams": 1})
	same("own opts before the rules", m.opts(), {"best": 5, "teams": 1})
	m.record([2, 0, 3, 1])
	same("single: the game decides", [m.winner(), m.standings(), m.is_last(), m.is_series()], [2, [2, 0, 3, 1], true, false])
	same("single: no points", m.points, [0, 0, 0, 0])

	m = play(Match.mix(3, ["a", "b", "c"]), [[0, 1, 2, 3]])
	same("mix: 3 2 1 0", m.points, [3, 2, 1, 0])
	same("not doubled yet", m.doubled_next(), false)
	m.advance()
	m.record([1, 3, 0, 2])
	same("added up", m.points, [4, 5, 1, 2])
	same("points of this game", m.gain, [1, 3, 0, 2])
	same("the last one is announced as double", m.doubled_next(), true)
	m.advance()
	m.record([3, 2, 1, 0])
	same("last game doubled", [m.gain, m.points], [[0, 2, 4, 6], [4, 7, 5, 8]])
	same("champion of the match", [m.winner(), m.standings()], [3, [3, 1, 2, 0]])

	m = play(Match.mix(3, ["a", "b", "c"]), [[0, 1, 2, 3], [1, 0, 2, 3]])   # 5 5 2 0
	same("in between the winner is that of the game", m.winner(), 1)
	same("a tie goes to the better last result", m.standings(), [1, 0, 2, 3])

	m = play(Match.mix(3, ["a", "b", "c"], {"teams": 1}), [[0, 2, 3, 1], [2, 0, 3, 1]])   # 5 0 5 2
	same("2 v 2: the leading team first between games too", m.standings(), [2, 3, 0, 1])
	m = play(Match.mix(3, ["a", "b", "c"], {"teams": 1}), [[0, 2, 3, 1]])   # 3 0 2 1
	same("2 v 2 level between games", [m.winner(), m.standings()], [0, [0, 1, 2, 3]])

	# player 0 has most points, but the other team has more together
	m = play(Match.mix(3, ["a", "b", "c"], {"teams": 1}), [[0, 2, 3, 1], [0, 3, 2, 1], [2, 0, 3, 1]])   # 10 0 9 5
	same("2 v 2 points", m.points, [10, 0, 9, 5])
	same("2 v 2: the better team first", m.standings(), [2, 3, 0, 1])
	m = play(Match.mix(3, ["a", "b", "c"], {"teams": 1}), [[0, 2, 3, 1], [0, 2, 3, 1], [3, 0, 1, 2]])   # 10 2 4 8
	same("2 v 2 level: the team that won the last game", m.standings(), [3, 2, 0, 1])

	for n in [2, 3]:
		seats(n)
		m = play(Match.mix(3, ["a", "b", "c"]), [range(n)])
		same("mix with %d" % n, m.points, [2, 0] if n == 2 else [3, 1, 0])
		m = play(Match.grand_prix(3, 12), [range(n)])
		same("Grand Prix with %d" % n, m.points, [10, 5] if n == 2 else [10, 6, 3])

	seats(4)
	for k in 50:
		m = Match.mix(9, ["a", "b", "c", "d"])
		same("nine games", m.games.size(), 9)
		for q in range(1, 9): same("never twice in a row", m.games[q] != m.games[q - 1], true)
		same("each before any comes back", m.games.slice(0, 4).map(func(g): return m.games.slice(0, 4).count(g)), [1, 1, 1, 1])

	for k in 50:
		m = Match.grand_prix(7, 12)
		var raced := [m.opts().track]
		for q in 6:
			m.record([0, 2, 3, 1])
			same("three tracks", m.offer.size(), 3)
			same("the human furthest behind picks", m.picker, 1)
			var want: int = m.offer[2]
			m.advance(2)
			same("the picked one", [m.opts().track, m.opts().rounds, m.id()], [want, 3, "racers"])
			raced.append(want)
		same("no track twice", raced.filter(func(x): return raced.count(x) > 1), [])
		m.record([0, 1, 2, 3])
		same("nothing to pick after the last", [m.is_last(), m.offer], [true, []])
	same("Grand Prix: 10 7 4 2, last doubled", [m.gain, m.points[0]], [[20, 14, 8, 4], 80])
	# who stands where
	seats(4)
	same("points, then whoever did better last", Ranking.best_first([3, 5, 3, 0], [2, 0, 1, 3]), [1, 2, 0, 3])
	same("the leading team first", Ranking.best_first([9, 0, 5, 5], [0, 1, 2, 3], true), [2, 3, 0, 1])
	same("the teams have points of their own", Ranking.best_first([9, 0, 5, 5], [0, 1, 2, 3], true, [2, 1]), [0, 1, 2, 3])
	same("teams level: the one with the last winner", Ranking.best_first([5, 5, 9, 1], [3, 0, 1, 2], true), [2, 3, 0, 1])
	var firsts := {}
	for k in 60: firsts[Ranking.best_first([1, 1, 1, 1], Ranking.lots(4))[0]] = true
	same("a complete tie is anybody's", firsts.size(), 4)
	m = Match.single("sumo", {}, {"teams": 1})
	m.record([3, 2, 0, 1])
	same("both of a team have won", m.winners(), [2, 3])
	m = Match.single("sumo", {}, {"teams": 0})
	m.record([3, 2, 0, 1])
	same("without teams only one has", m.winners(), [3])
	done()
