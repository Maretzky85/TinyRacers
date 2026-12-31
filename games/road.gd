class_name Road
extends RefCounted
## Questions about the road of a finished track (tracks.gd). k is always a road sample, 20 px apart, and may count laps:
## before the start line and after many laps are both fine. "Side" is measured from the middle of the road.
const Features = preload("res://games/features.gd")
var track: Dictionary
var pts: PackedVector2Array
var np := 0                   # samples in a lap
var half := 0.0               # half the width

func _init(t: Dictionary) -> void:
	track = t
	pts = t.pts
	np = pts.size()
	half = float(t.width) * 0.5

func point(k: int) -> Vector2:
	return pts[posmod(k, np)]

func dir(k: int) -> Vector2:
	return (point(k + 1) - point(k - 1)).normalized()

## Points to the side that counts as positive.
func across(k: int) -> Vector2:
	return dir(k).orthogonal()

## 1 = straight as far as one can see, less in and before a corner.
func straightness(k: int) -> float:
	return minf(dir(k - 12).dot(dir(k)), dir(k).dot(dir(k + 14)))

## How far p is from the middle of the road at k, with a sign.
func side(p: Vector2, k: int) -> float:
	return (p - point(k)).dot(across(k))

## Samples from a to b, whichever way round is shorter.
func apart(a: int, b: int) -> int:
	var d := posmod(a - b, np)
	return mini(d, np - d)

## The sample nearest to p, looked for from `back` before k to `ahead` after it.
func nearest(p: Vector2, k: int, back: int, ahead: int) -> int:
	var best := k
	var bd := INF
	for q in range(k - back, k + ahead + 1):
		var d := p.distance_squared_to(point(q))
		if d < bd:
			bd = d
			best = q
	return best

## Distance from p to the middle of the road, wherever that is.
func distance(p: Vector2) -> float:
	var d := INF
	for k in range(0, np, 2): d = minf(d, p.distance_to(pts[k]))
	return d

## Is k on the bridge?
func deck(k: int) -> bool:
	return Features.on_deck(track, k)

## Is the bridge at p, wherever that is?
func over(p: Vector2) -> bool:
	if track.over.is_empty(): return false
	for k in range(track.over.from, track.over.to + 1):
		if p.distance_to(point(k)) < half: return true
	return false

## Is there a jump at k, or does one begin less than `before` samples after it or end less than `behind` before it?
func jump(k: int, before: int, behind: int, only_holes := false) -> bool:
	return track.jumps.any(func(j): return (not only_holes or j.gap > 0.0) and _at(j, k, before, behind))

func _at(j: Dictionary, k: int, before: int, behind: int) -> bool:
	return posmod(k + before - j.i, np) < before + int(j.after) + behind

## k, or the first sample behind the jump if somebody put down at k would stand on a ramp or in a hole.
func past_jumps(k: int) -> int:
	for j in track.jumps:
		if _at(j, k, 7, 0): k += int(j.after) - posmod(k + 7 - j.i, np) + 7
	return k

## Which side (see side()) to drive on to hit the ruler that comes at k, for somebody at p, road sample `from`.
## INF = no ruler there. Rulers move, now = the race's clock.
func ruler(p: Vector2, from: int, k: int, now: float) -> float:
	for j in track.jumps:
		if j.kind != "plank" or not _at(j, k, 3, 3): continue
		var here := -side(p, from)
		var lanes := Features.plank_lanes(j, clampf((p - j.pos).dot(j.dir) + 95.0, 0.0, j.gap), now + 0.12)
		lanes.sort_custom(func(a, b): return absf(a - here) < absf(b - here))
		return -lanes[0]
	return INF
