class_name Driver
extends RefCounted
## Who drives a car in the race: a human, or a bot that thinks for itself. input() answers for both, and helps the
## players with a Lucky Charm. Sees its racer, the road, the barriers of the shortcuts and the oil, nothing else.
const Shortcuts = preload("res://games/shortcuts.gd")
var me: Racer
var road: Road
var gates: Array              # see racers.gd
var oil: Callable             # (position, looking along) -> an oil patch close in front, Vector2.INF = none
# bots
var skill := 0.9
var off := 0.0                # likes to drive this far from the middle
var item_t := 1.0             # until it uses its present

func _init(r: Racer, on: Road, barriers: Array, oil_ahead: Callable) -> void:
	me = r
	road = on
	gates = barriers
	oil = oil_ahead

## A new round.
func reset() -> void:
	item_t = 1.0
	off = randf_range(-55, 55)
	skill = float(Players.roster[me.i].get("skill", randf_range(0.86, 0.97)))

## Bots are a little slower than the car could go.
func pace() -> float:
	return skill if Players.is_bot(me.i) else 1.0

## {turn, throttle, item: use the present}. now = the race's clock.
func input(dt: float, now: float) -> Dictionary:
	if not Players.is_bot(me.i):
		var inp := Players.drive_input(me.i, me.car.heading)
		if me.charm: _assist(inp, now)
		return inp
	var inp := _bot(dt, now)
	var clumsy: float = Players.roster[me.i].get("clumsy", 0.0)   # only used by tools/demo.gd to imitate a beginner
	if clumsy > 0.0:
		inp.turn = clampf(inp.turn + clumsy * (sin(now * 2.3 + me.i) + 0.7 * sin(now * 5.1)), -1.0, 1.0)
		if fmod(now + me.i, 4.0) < clumsy: inp.throttle = 0.0
		if me.charm: _assist(inp, now)
	return inp

## Lucky Charm: the player drives. The car only helps near the edge of the road and in front of a ruler.
func _assist(inp: Dictionary, now: float) -> void:
	if inp.throttle <= 0.0 or me.on_cut >= 0: return
	var c := me.car
	var k := me.prog + 6 + int(c.vel.length() / 85.0)
	var lane := road.ruler(c.position, me.prog, k, now)
	var free := is_inf(lane)
	var goal := road.point(k) + road.across(k) * (0.0 if free else lane)
	var help := Players.point_at(goal - c.position, c.heading)
	var out := absf(road.side(c.position, me.prog)) / road.half
	inp.turn = lerpf(inp.turn, help.turn, clampf(0.05 + out * 0.42, 0.05 if free else 0.4, 0.5) if Players.princess(me.i) else clampf((out - 0.4) * 0.8, 0.0 if free else 0.3, 0.45))

func _bot(dt: float, now: float) -> Dictionary:
	var c := me.car
	if randf() < dt * 0.6: off = randf_range(-60, 60)
	var k := me.prog + 7 + int(c.vel.length() / 75.0)
	var fwd := Vector2.from_angle(c.heading)
	var lat := off
	for o in road.track.obstacles:   # steer around things lying on the road
		var to: Vector2 = o.a - c.position
		if to.length() < 260.0 and to.dot(fwd) > 0.0:
			var at := road.side(o.a, k)
			if absf(at) < road.half + float(o.r): lat = -signf(at) * 45.0
	var slip: Vector2 = oil.call(c.position, fwd) if me.i % 2 == 0 else Vector2.INF
	if slip != Vector2.INF: lat = -signf(road.side(slip, k)) * 60.0
	var lane := road.ruler(c.position, me.prog, k, now)
	if not is_inf(lane): lat = lane + off * 0.22
	var goal := road.point(k) + road.across(k) * lat
	var cuts: Array = road.track.cuts
	for q in cuts.size():
		var cut: Dictionary = cuts[q]
		var to := posmod(int(cut.i) - me.prog, road.np)
		if to == 8 and not gates[q].closing and randf() < 0.25: me.wants_cut = q
		if me.wants_cut == q and gates[q].closing and me.on_cut < 0: me.wants_cut = -1
		if me.wants_cut == q:
			var past := posmod(me.prog - int(cut.i) + 10, road.np)
			if past > int(cut.n) + 6: me.wants_cut = -1
			elif to <= 3 or past >= 10: goal = Shortcuts.point(cut, float(Shortcuts.at(cut, c.position)[0]) + 130.0 / float(cut.len))
	var use := false
	if me.item != "":
		item_t -= dt
		if item_t <= 0.0 and (me.item != "boost" or road.straightness(me.prog + 10) > 0.9):
			use = true
			item_t = randf_range(0.6, 3.0)
	var r := Players.point_at(goal - c.position, c.heading, use)
	var bend := road.dir(me.prog).dot(road.dir(me.prog + 16))
	if bend < 0.55 and c.vel.length() > 470.0: r.throttle = 0.35
	return r
