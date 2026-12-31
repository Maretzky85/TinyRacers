extends RaceAddon
## Presents in a race: the boxes on the road, who gets what, what each one does, its picture, and the oil and rockets
## it leaves behind. A new present: ITEMS, the bags in give(), effect() and icon(). What a running star, giant,
## lightning or hook does to the driving is in racers.gd, its timer in racer.gd.
const ITEMS = {"boost": ["TURBO", "A burst of speed"], "rocket": ["ROCKET", "Hits the next car ahead"], "oil": ["OIL", "Drops a slippery patch behind you"],
	"star": ["STAR", "Fast, and nothing can stop you"], "zap": ["LIGHTNING", "Slows everybody ahead"], "swap": ["SWAP", "Change places with the leader"],
	"giant": ["GIANT", "Grow and flatten the others"], "bubble": ["BUBBLE", "Blocks the next hit"], "hook": ["HOOK", "Pulls you to the next car ahead"]}
var boxes: Array = []           # {pos, t (>0: just taken), life (INF: comes back)}
var oils: Array = []            # {pos, owner, t, lvl}
var rockets: Array = []         # {pos, dir, k, owner, target, t}

func _ready() -> void:
	if race.opts.has("trial"): return
	for k in race.trk.items:
		var side := race.dir_at(k).orthogonal()
		for o in [-0.27, 0.0, 0.27]: drop(race.pts[k] + side * o * float(race.trk.width))

func reset() -> void:
	boxes = boxes.filter(func(b): return b.life == INF)
	oils.clear()
	rockets.clear()

## Puts a box on the road. With a life it is there for one player, for that many seconds.
func drop(pos: Vector2, life := INF) -> void:
	boxes.append({"pos": pos, "t": 0.0, "life": life})

## An oil patch close in front of somebody at p who looks along fwd. Vector2.INF = none.
func oil_ahead(p: Vector2, fwd: Vector2) -> Vector2:
	var found := Vector2.INF
	for o in oils:
		var to: Vector2 = o.pos - p
		if to.length() < 220.0 and to.dot(fwd) > 0.0: found = o.pos
	return found

## Player i gets a surprise: the further behind, the better.
func give(i: int) -> void:
	var me := race.racers[i]
	var ord := race.alive()
	ord.sort_custom(func(a, b): return race.racers[a].prog > race.racers[b].prog)
	var pos := ord.find(i)
	me.stats.gifts += 1.0
	var behind := float(pos) / maxf(1.0, ord.size() - 1.0)
	if me.charm: behind = minf(1.0, behind + 0.35)
	var bag: Dictionary
	if not race.lucky: bag = {"oil": 1.0, "boost": 1.0, "rocket": behind}
	elif behind <= 0.0: bag = {"oil": 5.0, "boost": 2.0, "dud": 2.0}
	elif behind < 0.6: bag = {"boost": 3.0, "rocket": 3.0, "oil": 1.5, "zap": 1.5, "dud": 0.5}
	else: bag = {"boost": 2.0, "rocket": 2.5, "star": 2.5, "swap": 2.0, "zap": 2.0}
	if race.lucky and Opt.on("presents"):
		if behind <= 0.0: bag["bubble"] = 3.0
		else: bag.merge({"bubble": 1.0, "giant": 2.0, "hook": 2.0})
	var sum := 0.0
	for k in bag: sum += bag[k]
	var x := randf() * sum
	for k in bag:
		x -= bag[k]
		if x <= 0.0:
			me.item = k
			break
	if ITEMS.has(me.item): me.name_t = 1.3
	if me.item == "dud":   # an empty box
		me.item = ""
		race.say(me.car.position, "EMPTY BOX!", Color.WHITE, 0.6)
		race.puff(me.car.position, 14, Color("ff9ad0"), 200)
	Sfx.play("pick", -5)

func use(i: int) -> void:
	effect(i, race.racers[i].item)
	race.racers[i].item = ""

## What a present does, however player i came by it.
func effect(i: int, kind: String) -> void:
	var me := race.racers[i]
	var c := me.car
	var f := Vector2.from_angle(c.heading)
	match kind:
		"boost":
			c.boost_t = 0.8
			Sfx.play("boost", -3)
		"star":
			me.star_t = 4.0
			Sfx.play("win", -6, 1.5)
		"giant":
			me.big_t = 4.0
			Sfx.play("boost", -2, 0.5)
		"bubble":
			me.bubble = true
			Sfx.play("pop", -4, 0.8)
		"hook":
			var to := -1
			for j in race.n:
				if j != i and race.racers[j].present() and race.racers[j].prog > me.prog and (to < 0 or race.racers[j].prog < race.racers[to].prog): to = j
			if to >= 0:
				me.hook_to = to
				me.hook_t = 1.6
				Sfx.play("rocket", -6, 1.6)
			else: c.boost_t = 0.8
		"zap":
			for j in race.n:
				if j != i and not race.mates(i, j) and race.racers[j].car.alive and race.racers[j].prog > me.prog and race.racers[j].star_t <= 0.0:
					race.racers[j].zap_t = 2.2
					race.racers[j].stats.hits += 1.0
					race.puff(race.racers[j].car.position, 10, Color("fff27a"), 220)
			Sfx.play("boom", -8, 1.6)
		"swap":
			var l := race.leader()
			if l >= 0 and l != i and race.racers[l].alt <= 0.0 and not race.places.busy():
				race.places.swap(i, l)
				Sfx.play("beep", -4, 1.7)
			else: c.boost_t = 0.8
		"oil":
			oils.append({"pos": c.position - f * 60.0, "owner": i, "t": 0.0, "lvl": race.level(i)})
			Sfx.play("splat", -3)
		"rocket":
			var tgt := -1
			for j in race.n:
				if j != i and not race.mates(i, j) and race.racers[j].present() and race.racers[j].prog > me.prog and (tgt < 0 or race.racers[j].prog < race.racers[tgt].prog): tgt = j
			rockets.append({"pos": c.position + f * 45.0, "dir": f, "k": me.prog, "owner": i, "target": tgt, "t": 0.0})
			Sfx.play("rocket", -3)

func step(dt: float) -> void:
	boxes = boxes.filter(func(b): return b.life == INF or b.life > 0.0 and b.t <= 0.0)
	for b in boxes:
		b.t = maxf(0.0, b.t - dt)
		if b.t > 0.0: continue
		for i in race.n:
			if race.racers[i].present() and race.racers[i].item == "" and race.racers[i].car.position.distance_to(b.pos) < 46.0:
				give(i)
				b.t = 4.0
				race.puff(b.pos, 6, Color("ffe07a"), 130)
				break
	for b in boxes: b.life -= dt
	for o in oils:
		o.t += dt
		for i in race.n:
			if race.racers[i].alt <= 0.0 and race.level(i) == o.lvl and race.racers[i].present() and not (i == o.owner and o.t < 0.8) and not (i != o.owner and race.mates(i, o.owner)) and race.racers[i].car.position.distance_to(o.pos) < 46.0 and race.racers[i].hit(0.8):
				o.t = 99.0
	oils = oils.filter(func(o): return o.t < 20.0)
	for r in rockets:
		r.t += dt
		var want: Vector2 = r.dir
		if r.target >= 0 and race.racers[r.target].car.alive and r.pos.distance_to(race.racers[r.target].car.position) < 380.0:
			want = (race.racers[r.target].car.position - r.pos).normalized()
		else:
			var bd := INF
			var bk: int = r.k
			for o in range(0, 14):
				var d: float = r.pos.distance_to(race.pts[posmod(r.k + o, race.np)])
				if d < bd:
					bd = d
					bk = r.k + o
			r.k = bk
			want = (race.pts[posmod(bk + 7, race.np)] - r.pos).normalized()
		r.dir = (r.dir as Vector2).lerp(want, 1.0 - exp(-14.0 * dt)).normalized()
		r.pos += r.dir * 1050.0 * dt
		race.puff(r.pos - r.dir * 20.0, 1, Color(0.8, 0.8, 0.8, 0.7), 25)
		for i in race.n:
			if i != r.owner and race.racers[i].alt < 40.0 and race.level(i) == int(race.Features.on_deck(race.trk, r.k)) and race.racers[i].present() and race.racers[i].car.position.distance_to(r.pos) < 42.0:
				if race.racers[i].hit(1.0): race.racers[i].car.vel += r.dir * 160.0
				race.puff(r.pos, 14, Color("ff9a3c"), 260)
				Sfx.play("boom", -3)
				race.shake = 14.0
				r.t = 99.0
				break
	rockets = rockets.filter(func(r): return r.t < 2.2)

# ---------------------------------------------------------------- drawing
static func star_shape(p: Vector2, r1: float, r2: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10: out.append(p + Vector2.from_angle(-PI / 2 + k * PI / 5.0) * (r2 if k % 2 else r1))
	return out

## The picture of a present, about 30 pixels wide.
static func icon(ci: CanvasItem, kind: String, p: Vector2, s: float) -> void:
	match kind:
		"star":
			ci.draw_colored_polygon(star_shape(p, 16.0 * s, 7.0 * s), Color("ffb400"))
		"giant":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -15) * s, p + Vector2(13, 0) * s, p + Vector2(5, 0) * s, p + Vector2(5, 13) * s, p + Vector2(-5, 13) * s, p + Vector2(-5, 0) * s, p + Vector2(-13, 0) * s]), Color("2fae5d"))
		"bubble":
			ci.draw_circle(p, 13.0 * s, Color("9fdcff"))
			ci.draw_arc(p, 13.0 * s, 0, TAU, 24, Color("3a9fe0"), 3.0 * s)
			ci.draw_circle(p + Vector2(-5, -5) * s, 3.2 * s, Color.WHITE)
		"hook":
			ci.draw_line(p + Vector2(0, -14) * s, p + Vector2(0, 6) * s, Color("5a5f6e"), 5.0 * s)
			ci.draw_arc(p + Vector2(0, 3) * s, 9.0 * s, 0.0, PI, 14, Color("5a5f6e"), 5.0 * s)
			for q in [-1.0, 1.0]: ci.draw_colored_polygon(PackedVector2Array([p + Vector2(9 * q - 5, 4) * s, p + Vector2(9 * q + 5, 4) * s, p + Vector2(9 * q, -5) * s]), Color("5a5f6e"))
		"zap":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(3, -16) * s, p + Vector2(-9, 3) * s, p + Vector2(-1, 3) * s]), Color("e0a800"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(1, -3) * s, p + Vector2(9, -3) * s, p + Vector2(-3, 16) * s]), Color("e0a800"))
		"swap":
			for q in [1.0, -1.0]:
				ci.draw_line(p + Vector2(-10 * q, -5 * q) * s, p + Vector2(5 * q, -5 * q) * s, Color("8a4de0"), 5.0 * s)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(4 * q, -12 * q) * s, p + Vector2(13 * q, -5 * q) * s, p + Vector2(4 * q, 2 * q) * s]), Color("8a4de0"))
		"boost":
			for o in [-9.0, 5.0]:
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(o - 5, -12) * s, p + Vector2(o + 8, 0) * s, p + Vector2(o - 5, 12) * s]), Color("ffb01f"))
		"rocket":
			ci.draw_line(p + Vector2(-11, 8) * s, p + Vector2(7, -6) * s, Color("ff4a4a"), 9.0 * s)
			ci.draw_circle(p + Vector2(8, -7) * s, 5.5 * s, Color.WHITE)
		"oil":
			ci.draw_circle(p + Vector2(0, 3) * s, 9.0 * s, Color("3a3350"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -2) * s, p + Vector2(0, -15) * s, p + Vector2(7, -2) * s]), Color("3a3350"))
			ci.draw_circle(p + Vector2(-3, 3) * s, 2.5 * s, Color("a99be0"))

## Below the cars.
func draw_ground(ci: Node2D) -> void:
	for o in oils:
		if o.lvl == 1: continue
		ci.draw_circle(o.pos, 34, Color("15131c"))
		ci.draw_circle(o.pos + Vector2(20, 14), 18, Color("15131c"))
		ci.draw_circle(o.pos + Vector2(-9, -10), 9, Color("6d5a9e"))
	var tm := Time.get_ticks_msec() / 1000.0
	for b in boxes:
		if b.t > 0.0: continue
		var s := 1.0 + 0.08 * sin(tm * 5.0 + b.pos.x)
		ci.draw_set_transform(b.pos, 0.1 * sin(tm * 3.0), Vector2(s, s))
		ci.draw_rect(Rect2(-20, -16, 46, 46), Color(0, 0, 0, 0.25))
		ci.draw_rect(Rect2(-23, -23, 46, 46), Color("ff5fa2"))
		ci.draw_rect(Rect2(-23, -5, 46, 10), Color("fff3b0"))
		ci.draw_rect(Rect2(-5, -23, 10, 46), Color("fff3b0"))
		ci.draw_rect(Rect2(-23, -23, 46, 46), Color("7a1c48"), false, 3.0)
	ci.draw_set_transform(Vector2.ZERO)

## Above the cars.
func draw_over(ci: Node2D) -> void:
	for r in rockets:
		ci.draw_line(r.pos - r.dir * 20.0, r.pos + r.dir * 14.0, Color("ff4a4a"), 15.0)
		ci.draw_circle(r.pos + r.dir * 16.0, 8, Color.WHITE)
	for o in oils:
		if o.lvl == 1: ci.draw_circle(o.pos, 34, Color("15131c"))

## What a car carries.
func draw_held(ci: Node2D, me: Racer) -> void:
	var c := me.car
	if me.item != "":
		ci.draw_circle(c.position + Vector2(0, -52), 21, Color(1, 1, 1, 0.92))
		icon(ci, me.item, c.position + Vector2(0, -52), 1.0)
		me.name_t -= get_process_delta_time()
		if me.name_t > 0.0 and Opt.on("names"): Minigame.text(ci, c.position + Vector2(0, -92), ITEMS[me.item][0], 28, Color("ffe66b"))

## What a present is doing to a car right now.
func draw_effects(ci: Node2D, me: Racer) -> void:
	var c := me.car
	if me.bubble:
		ci.draw_circle(c.position, 40.0, Color(0.6, 0.88, 1.0, 0.25))
		ci.draw_arc(c.position, 40.0, 0, TAU, 32, Color(0.85, 0.96, 1.0, 0.9), 4.0)
		ci.draw_arc(c.position, 31.0, -2.6, -1.9, 8, Color(1, 1, 1, 0.9), 5.0)
	if me.hook_t > 0.0:
		ci.draw_line(c.position, race.racers[me.hook_to].car.position, Color("2b2d36"), 7.0)
		ci.draw_line(c.position, race.racers[me.hook_to].car.position, Color("c9ced8"), 3.5)
		ci.draw_arc(race.racers[me.hook_to].car.position, 30.0, 0, TAU, 24, Color("c9ced8"), 5.0)
	if me.star_t > 0.0: ci.draw_arc(c.position, 38.0, 0, TAU, 32, Color.from_hsv(fmod(race.clock * 1.5, 1.0), 0.6, 1.0), 9.0)
	if me.zap_t > 0.0: icon(ci, "zap", c.position + Vector2(32, -26), 0.9)
