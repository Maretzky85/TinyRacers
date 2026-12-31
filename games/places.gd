extends RaceAddon
## Cars changing places: everybody involved flashes first, then flies over in an arc.
const FLIGHT = 0.75
var pending := {}               # a swap that is about to happen {a, b, t}

func reset() -> void:
	pending = {}

func busy() -> bool:
	return not pending.is_empty()

## In a second a and b change places, if both can still be reached then.
func swap(a: int, b: int) -> void:
	pending = {"a": a, "b": b, "t": 1.0}

## Off they go, now: {car: whose place it gets}.
func send(who: Dictionary) -> void:
	var slots := {}
	for i in who: slots[i] = _slot(i)
	for i in who: _start_glide(i, slots[who[i]])

func _slot(i: int) -> Dictionary:
	var me := race.racers[i]
	var c := me.car
	var v := maxf(200.0, c.vel.length())
	var k := me.prog + v * FLIGHT / 20.0   # the place keeps moving while you fly
	for j in race.trk.jumps:   # never land on a ramp or in a hole
		var past := posmod(int(k) + 7 - j.i, race.np)
		if past < 7 + int(j.after): k += int(j.after) - (past - 7)
	return {"k": k, "v": v, "lat": clampf((c.position - race.pts[posmod(me.prog, race.np)]).dot(race.dir_at(me.prog).orthogonal()), -70.0, 70.0)}

func _start_glide(i: int, slot: Dictionary) -> void:
	var me := race.racers[i]
	me.glide = slot.merged({"from": me.car.position, "h": me.car.heading, "t": 0.0})
	me.car.spin_t = 0.0
	me.hook_t = 0.0
	me.bot_cut = -1
	me.on_cut = -1

## Moves a car whose `glide` is not empty.
func fly(i: int, dt: float) -> void:
	var me := race.racers[i]
	var g: Dictionary = me.glide
	var c := me.car
	g.t += dt
	var k := int(g.k)
	var to: Vector2 = race.pts[posmod(k, race.np)] + race.dir_at(k).orthogonal() * float(g.lat)
	var f := smoothstep(0.0, 1.0, g.t / FLIGHT)
	c.position = (g.from as Vector2).lerp(to, f)
	c.heading = lerp_angle(g.h, race.dir_at(k).angle(), f)
	c.rotation = c.heading
	c.immune_t = maxf(c.immune_t, 0.6)
	c.scale = Vector2.ONE * me.size * (1.0 + 0.7 * sin(PI * f))
	c.z_index = 7
	if randf() < 0.7: race.puff(c.position, 1, Players.COLORS[i], 40)
	if g.t < FLIGHT: return
	me.prog = k
	c.vel = race.dir_at(k) * float(g.v)
	c.z_index = 3
	me.back_t = 1.3
	me.lost_t = 0.0
	me.glide = {}
	race.puff(c.position, 8, Players.COLORS[i], 200)

func step(dt: float) -> void:
	if pending.is_empty(): return
	var a: int = pending.a
	var b: int = pending.b
	var ok := func(i): return race.racers[i].in_play()
	if not ok.call(a) or not ok.call(b):
		pending = {}
		return
	pending.t -= dt
	if pending.t > 0.0 or race.racers[a].alt > 0.0 or race.racers[b].alt > 0.0: return
	send({a: b, b: a})
	pending = {}
	Sfx.play("go", -3, 1.5)

## Blinking rings, faster and faster, with a dotted line to where each car is going.
## A pending swap goes before the cars in `who` {car: whose place it gets, or itself}, for which `left` seconds are left.
func draw_warning(ci: Node2D, who: Dictionary, left: float) -> void:
	if not pending.is_empty():
		who = {pending.a: pending.b, pending.b: pending.a}
		left = maxf(pending.t, 0.0)
	var on := fmod(left * (4.0 + 6.0 * (1.0 - minf(left, 1.0))), 1.0) < 0.55
	for i in who:
		var p := race.racers[i].car.position
		var q := race.racers[who[i]].car.position
		var col: Color = Players.COLORS[i]
		if on:
			ci.draw_arc(p, 50.0, 0, TAU, 32, Color.WHITE, 11.0)
			ci.draw_arc(p, 50.0, 0, TAU, 32, col, 6.0)
		var ln := p.distance_to(q)
		if ln < 110.0: continue
		var d := (q - p) / ln
		var side := d.orthogonal() * 12.0
		var x := 60.0 + fmod(race.clock * 160.0, 34.0)
		while x < ln - 55.0:
			ci.draw_circle(p + d * x + side, 6.0, Color(col, 0.85))
			x += 34.0
