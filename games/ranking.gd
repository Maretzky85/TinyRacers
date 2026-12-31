class_name Ranking
## Who stands where: the leading team first, then points, then whoever did better last. Never the player number.
const POINTS = {4: [3, 2, 1, 0], 3: [3, 1, 0], 2: [2, 0], 1: [1]}   # by number of players: 1st, 2nd...

## Best first. points: per player. last: all players, best first, decides between equals. teams: 2 v 2, side: what
## each team has, if that is not simply the points of its players.
static func best_first(points: Array, last: Array, teams := false, side: Array = []) -> Array:
	var ahead := -1
	if teams:
		var sum := side.duplicate()
		if sum.is_empty():
			sum = [0, 0]
			for i in points.size(): sum[Players.team(i)] += points[i]
		ahead = Players.team(last[0]) if sum[0] == sum[1] else 0 if sum[0] > sum[1] else 1
	var order := last.duplicate()
	order.sort_custom(func(a, b):
		if teams and Players.team(a) != Players.team(b): return Players.team(a) == ahead
		return points[a] > points[b] if points[a] != points[b] else last.find(a) < last.find(b))
	return order

## Nobody did better last: they draw lots.
static func lots(n: int) -> Array:
	var out := range(n)
	out.shuffle()
	return out
