extends Minigame
## PAINT WAR: roll over the canvas, cover the most of it in 45 s. Button = splat dash.
## `own` (one byte per cell, 0 = bare, i+1 = player i) is the truth; `bytes` mirrors it with one colour
## channel per player, so the shader gets smooth per-player coverage from plain linear filtering.
const AREA = Rect2(30, 150, 1860, 900)
const CELL = 10.0
const GW = 186
const GH = 90
const DURATION = 45.0
const HIDE_T = 8.0
const R = 48.0              # body radius
const BRUSH = 46.0
const DASH_BRUSH = 76.0
const SPEED = 430.0
const DASH_SPEED = 1150.0
const DASH_T = 0.22
const DASH_CD = 2.0
const STUN_T = 0.7
const BIG_T = 5.0
const BOMB_R = 215.0
const CHANNEL = [0x000000ff, 0x0000ff00, 0x00ff0000, 0xff000000]
const SHADER = "
shader_type canvas_item;
uniform sampler2D cover : filter_linear, repeat_disable;
uniform vec4 cols[4];
const vec2 GRID = vec2(186.0, 90.0);
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec4 soft(vec2 c) {
	return (texture(cover, (c + vec2(0.7, 0.3)) / GRID) + texture(cover, (c + vec2(-0.3, 0.7)) / GRID)
		+ texture(cover, (c + vec2(-0.7, -0.3)) / GRID) + texture(cover, (c + vec2(0.3, -0.7)) / GRID)) * 0.25;
}
void fragment() {
	vec2 c = UV * GRID;
	c += (vec2(noise(c * 0.36), noise(c * 0.36 + 57.0)) - 0.5) * 1.9;
	vec4 w = soft(c);
	float bare = 1.0 - (w.r + w.g + w.b + w.a);
	float best = max(max(w.r, w.g), max(w.b, w.a));
	vec2 g = floor(UV * GRID / 6.0);
	vec3 paper = mix(vec3(0.93, 0.91, 0.87), vec3(0.89, 0.87, 0.83), mod(g.x + g.y, 2.0));
	vec3 col = paper;
	if (best > bare) {
		vec4 who = step(vec4(best - 0.0001), w);
		int k = who.r > 0.5 ? 0 : (who.g > 0.5 ? 1 : (who.b > 0.5 ? 2 : 3));
		vec3 p = cols[k].rgb;
		vec4 mask = vec4(float(k == 0), float(k == 1), float(k == 2), float(k == 3));
		float lit = dot(texture(cover, (c + vec2(1.1, 1.3)) / GRID), mask) - dot(texture(cover, (c - vec2(1.1, 1.3)) / GRID), mask);
		p *= 0.95 + 0.09 * noise(UV * GRID * vec2(0.16, 0.22));
		p += max(lit, 0.0) * 0.30;
		p *= 1.0 - max(-lit, 0.0) * 0.42;
		col = p;
	} else {
		col *= 1.0 - smoothstep(0.12, 0.5, 1.0 - bare) * 0.28;
	}
	COLOR = vec4(col, 1.0);
}"

var own := PackedByteArray()
var bytes := PackedByteArray()
var counts: Array[int] = [0, 0, 0, 0]
var img: Image
var tex: ImageTexture
var dirty := true
var world: Node2D
var hud: Node2D
var ps: Array = []
var items: Array = []
var drops: Array = []
var rings: Array = []
var phase := "ready"        # ready, play, count, win
var t := 0.0                # time in phase
var clock := 0.0
var left := DURATION
var item_t := 4.0
var last_beep := 99
var rank: Array = []
var shake := 0.0
var warm := false
var shown: Array[float] = [0.0, 0.0, 0.0, 0.0]
var locked: Array[bool] = [false, false, false, false]

class Blob:
	var i := 0
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var face := Vector2.RIGHT
	var dash := 0.0
	var ddir := Vector2.RIGHT
	var cd := 0.0
	var stun := 0.0
	var safe := 0.0
	var big := 0.0
	var help := 1.0         # quiet catch-up brush factor
	var ready_pop := 0.0
	var phase := 0.0
	# bot brain
	var goal := Vector2.ZERO
	var think := 0.0
	var skill := 1.0
	var wob := 0.0

func _ready() -> void:
	own.resize(GW * GH)
	bytes.resize(GW * GH * 4)
	img = Image.create_from_data(GW, GH, false, Image.FORMAT_RGBA8, bytes)
	tex = ImageTexture.create_from_image(img)
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("cover", tex)
	var cols := []
	for c: Color in Players.COLORS:
		cols.append(c.darkened(0.1))
	mat.set_shader_parameter("cols", cols)
	var floor_rect := ColorRect.new()
	floor_rect.position = AREA.position
	floor_rect.size = AREA.size
	floor_rect.material = mat
	add_child(floor_rect)
	world = Node2D.new()
	world.draw.connect(_draw_world)
	add_child(world)
	hud = Node2D.new()
	hud.draw.connect(_draw_hud)
	add_child(hud)
	var spots := [Vector2(0.12, 0.11), Vector2(0.88, 0.89), Vector2(0.88, 0.11), Vector2(0.12, 0.89)]
	spots.shuffle()
	for i in n:
		var b := Blob.new()
		b.i = i
		b.pos = AREA.position + AREA.size * spots[i % 4]
		b.goal = b.pos
		b.face = (AREA.get_center() - b.pos).normalized()
		b.skill = randf_range(0.86, 0.98)
		b.phase = randf() * TAU
		ps.append(b)
		_stamp(b.pos, 85.0, i)

# ---------------------------------------------------------------- painting

func _stamp(at: Vector2, radius: float, who: int) -> void:
	var c := (at - AREA.position) / CELL - Vector2(0.5, 0.5)
	var r := radius / CELL
	var y0 := maxi(0, ceili(c.y - r))
	var y1 := mini(GH - 1, floori(c.y + r))
	var mark := who + 1
	var bits: int = CHANNEL[who]
	for y in range(y0, y1 + 1):
		var half := sqrt(maxf(0.0, r * r - (y - c.y) * (y - c.y)))
		var x0 := maxi(0, ceili(c.x - half))
		var x1 := mini(GW - 1, floori(c.x + half))
		var k := y * GW + x0
		for x in range(x0, x1 + 1):
			var old := own[k]
			if old != mark:
				if old > 0:
					counts[old - 1] -= 1
				counts[who] += 1
				own[k] = mark
				bytes.encode_u32(k * 4, bits)
				dirty = true
			k += 1

## A big round splash with satellite blobs around it.
func _splash(at: Vector2, radius: float, who: int) -> void:
	_stamp(at, radius, who)
	var k := int(radius / 14.0)
	for j in k:
		var a := TAU * j / k + randf_range(-0.2, 0.2)
		_stamp(at + Vector2.from_angle(a) * radius * randf_range(0.85, 1.25), radius * randf_range(0.1, 0.24), who)
	_spray(at, who, mini(26, int(radius / 7.0)), radius * 4.0)
	rings.append({"pos": at, "r": radius, "t": 0.0, "i": who})

func _spray(at: Vector2, who: int, count: int, power: float) -> void:
	for j in count:
		if drops.size() > 130: return
		drops.append({"pos": at, "vel": Vector2.from_angle(randf() * TAU) * power * randf_range(0.3, 1.0),
			"life": randf_range(0.3, 0.6), "r": randf_range(6, 15), "i": who})

func _share(i: int) -> float:
	return 100.0 * counts[i] / float(GW * GH)

# ---------------------------------------------------------------- logic

func _physics_process(dt: float) -> void:
	var steps := maxi(1, ceili(dt * 40.0))
	for s in steps:
		_step(dt / steps, s == 0)
	world.queue_redraw()
	hud.queue_redraw()

func _process(_dt: float) -> void:
	if dirty:
		dirty = false
		img.set_data(GW, GH, false, Image.FORMAT_RGBA8, bytes)
		tex.update(img)

func _step(dt: float, first: bool) -> void:
	t += dt
	clock += dt
	shake = maxf(0.0, shake - dt * 40.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if shake > 0.0 else Vector2.ZERO
	_effects(dt)
	match phase:
		"ready":
			var c := ceili(3.0 - t / 0.7)
			if c != last_beep and c > 0:
				last_beep = c
				Sfx.play("beep")
			if t >= 2.1:
				_go("play")
				Sfx.play("go")
				Sfx.play_music("race")
				last_beep = 99
		"play":
			left = maxf(0.0, left - dt)
			for b: Blob in ps:
				_move(b, dt, first)
			_contacts()
			_pickups(dt)
			_catch_up()
			if left <= 5.0 and ceili(left) != last_beep and left > 0.0:
				last_beep = ceili(left)
				Sfx.play("beep", -4)
			if left <= 0.0:
				_go("count")
				Sfx.play_music("")
				Sfx.play("go", 0.0, 0.7)
				rank = range(n)
				rank.sort_custom(func(a, b): return counts[a] > counts[b])
		"count":
			_count_up()
		"win":
			if randf() < dt * 14.0:
				_spray(Vector2(randf_range(200, 1720), randf_range(180, 500)), rank[0], 7, 500.0)
			if t > 1.9:
				finish(rank)

func _go(p: String) -> void:
	phase = p
	t = 0.0

func _effects(dt: float) -> void:
	for k in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[k]
		d.life -= dt
		d.vel *= exp(-3.0 * dt)
		d.pos += d.vel * dt
		if d.life <= 0.0:
			if phase == "play" and randf() < 0.35:
				_stamp(d.pos, d.r * 1.1, d.i)
			drops.remove_at(k)
	for k in range(rings.size() - 1, -1, -1):
		rings[k].t += dt
		if rings[k].t > 0.35:
			rings.remove_at(k)

func _move(b: Blob, dt: float, first: bool) -> void:
	var had_cd := b.cd > 0.0
	b.cd = maxf(0.0, b.cd - dt)
	if had_cd and b.cd == 0.0:
		b.ready_pop = 0.3
	b.ready_pop = maxf(0.0, b.ready_pop - dt)
	b.big = maxf(0.0, b.big - dt)
	b.safe = maxf(0.0, b.safe - dt)
	if b.stun > 0.0:
		b.stun -= dt
		b.vel *= exp(-5.0 * dt)
		b.pos += b.vel * dt
		_clamp(b)
		return
	var dir := Vector2.ZERO
	var press := false
	var top := SPEED
	if Players.is_bot(b.i):
		var o := _bot(b, dt)
		dir = o[0]
		press = o[1]
		top *= b.skill
	else:
		var s: Dictionary = Players.get_state(Players.roster[b.i].dev)
		dir = s.dir
		press = first and s.action_just
	if dir.length() > 0.2:
		b.face = dir.normalized()
	if press and b.cd <= 0.0:
		b.cd = DASH_CD
		b.dash = DASH_T
		b.ddir = b.face
		_spray(b.pos, b.i, 8, 420.0)
		Sfx.play("boost", -7, randf_range(1.2, 1.4))
	var width := (BRUSH * (1.65 if b.big > 0.0 else 1.0)) * b.help
	if b.dash > 0.0:
		b.dash -= dt
		b.vel = b.ddir * DASH_SPEED
		width = maxf(width, DASH_BRUSH)
		if b.dash <= 0.0:
			b.vel = b.ddir * SPEED
			_stamp(b.pos + b.ddir * 30.0, 88.0, b.i)
	else:
		b.vel = b.vel.lerp(dir * top, 1.0 - exp(-11.0 * dt))
	b.pos += b.vel * dt
	_clamp(b)
	if b.vel.length() > 40.0:
		_stamp(b.pos, width * randf_range(0.93, 1.05), b.i)
		if randf() < dt * 5.0:
			var side := b.vel.normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
			_stamp(b.pos + side * width * randf_range(1.05, 1.4), randf_range(10, 19), b.i)

func _clamp(b: Blob) -> void:
	b.pos = b.pos.clamp(AREA.position + Vector2(28, 28), AREA.end - Vector2(28, 28))

func _contacts() -> void:
	for x in n:
		for y in range(x + 1, n):
			var a: Blob = ps[x]
			var b: Blob = ps[y]
			var d := b.pos - a.pos
			var dist := d.length()
			var reach := R * 2.0 + (18.0 if a.dash > 0.0 or b.dash > 0.0 else 0.0)
			if dist >= reach: continue
			var nrm := d / dist if dist > 0.01 else Vector2.RIGHT
			var hit_b := a.dash > 0.0 and b.safe <= 0.0
			var hit_a := b.dash > 0.0 and a.safe <= 0.0
			if hit_a: _stun(a, -nrm, b.i)
			if hit_b: _stun(b, nrm, a.i)
			var push := maxf(0.0, R * 2.0 - dist) * 0.5
			a.pos -= nrm * push
			b.pos += nrm * push
			_clamp(a)
			_clamp(b)

func _stun(b: Blob, away: Vector2, by: int) -> void:
	b.stun = STUN_T
	b.safe = STUN_T + 1.0
	b.dash = 0.0
	b.vel = away * 620.0
	_splash(b.pos, 105.0, by)
	shake = 9.0
	Sfx.play("splat")

func _pickups(dt: float) -> void:
	item_t -= dt
	if item_t <= 0.0 and items.size() < 2 and left > 3.0:
		item_t = randf_range(4.0, 6.0)
		var best := Vector2.ZERO
		var score := -1.0
		for k in 8:      # somewhere nobody is standing
			var p := AREA.position + Vector2(randf_range(120, AREA.size.x - 120), randf_range(110, AREA.size.y - 110))
			var near := 700.0
			for b: Blob in ps: near = minf(near, b.pos.distance_to(p))
			if near > score:
				score = near
				best = p
		items.append({"pos": best, "kind": "brush" if randf() < 0.5 else "bomb", "t": 0.0})
		Sfx.play("pop", -6)
	for k in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[k]
		it.t += dt
		for b: Blob in ps:
			if b.stun <= 0.0 and b.pos.distance_to(it.pos) < R + 42.0:
				if it.kind == "brush":
					b.big = BIG_T
					Sfx.play("pick")
				else:
					_splash(it.pos, BOMB_R, b.i)
					shake = 14.0
					Sfx.play("boom")
				items.remove_at(k)
				break

func _catch_up() -> void:
	var low := 0
	for i in n:
		if counts[i] < counts[low]: low = i
	for b: Blob in ps:
		b.help = 1.16 if b.i == low and left < DURATION - 5.0 else 1.0

func _count_up() -> void:
	if t < 1.0: return
	# All bars climb at the same pace and drop out one by one; the last one climbing wins.
	var top := _share(rank[0])
	var u := clampf((t - 1.0) / 2.6, 0.0, 1.0)
	var level := top * (1.0 - pow(1.0 - u, 1.7))
	if int(level) > last_beep or last_beep > 90:
		last_beep = int(level)
		Sfx.play("pop", -10, 0.8 + 1.0 * u)
	for i in n:
		shown[i] = minf(level, _share(i))
		if not locked[i] and level >= _share(i) and i != rank[0]:
			locked[i] = true
			Sfx.play("bump", -3)
	if u >= 1.0:
		_go("win")
		Sfx.play("win")
		shake = 10.0

# ---------------------------------------------------------------- bots

func _bot(b: Blob, dt: float) -> Array:
	b.think -= dt
	b.wob += dt * randf_range(1.0, 4.0)
	if b.think <= 0.0 or b.pos.distance_to(b.goal) < 45.0:
		b.think = randf_range(0.7, 1.5)
		var best := -99.0
		for k in 9:
			var p := AREA.position + Vector2(clampf(randf_range(-70, AREA.size.x + 70), 32, AREA.size.x - 32), clampf(randf_range(-70, AREA.size.y + 70), 32, AREA.size.y - 32))
			var gain := 0.0
			for q in 7:    # what lies along the way is what gets painted
				var c := Vector2i((b.pos.lerp(p, 0.25 + 0.125 * q) - AREA.position) / CELL)
				var o := own[clampi(c.y, 0, GH - 1) * GW + clampi(c.x, 0, GW - 1)]
				gain += 0.0 if o == b.i + 1 else (1.15 if o > 0 else 1.0)
			var v := gain - b.pos.distance_to(p) / 420.0 + randf() * 1.5
			if v > best:
				best = v
				b.goal = p
		for it in items:
			if b.pos.distance_to(it.pos) < 620.0 and randf() < 0.65:
				b.goal = it.pos
	var dir := (b.goal - b.pos).normalized().rotated(sin(b.wob) * 0.45)
	var press := false
	if b.cd <= 0.0:
		for o: Blob in ps:
			if o != b and o.safe <= 0.0:
				var d := o.pos - b.pos
				if d.length() < 250.0 and absf(b.face.angle_to(d)) < 0.5 and randf() < dt * 2.5:
					press = true
		if randf() < dt * 0.22:
			press = true
	return [dir, press]

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(-40, -40, 2000, 1160), Color("2b2438"))
	draw_rect(AREA.grow(16), Color("171221"))
	draw_rect(AREA.grow(10), Color("8a5a3c"))

func _draw_world() -> void:
	var w := world
	for r in rings:
		var u: float = r.t / 0.35
		w.draw_arc(r.pos, r.r * (0.6 + 0.7 * u), 0, TAU, 40, Color(1, 1, 1, 1.0 - u), 14.0 * (1.0 - u) + 2.0)
	for it in items:
		_draw_item(it)
	for d in drops:
		var c: Color = Players.COLORS[d.i]
		w.draw_circle(d.pos, d.r * minf(1.0, d.life * 4.0) + 2.5, Color(0.1, 0.08, 0.14, 0.7))
		w.draw_circle(d.pos, d.r * minf(1.0, d.life * 4.0), c.lightened(0.15))
	var order := ps.duplicate()
	order.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for b in order:
		_draw_blob(b)
	w.draw_set_transform(Vector2.ZERO)

func _draw_item(it: Dictionary) -> void:
	var w := world
	var pop := minf(1.0, it.t * 5.0)
	var p: Vector2 = it.pos
	var s := pop * (1.0 + 0.07 * sin(clock * 6.0))
	w.draw_set_transform(p, 0.0, Vector2(s, s))
	w.draw_circle(Vector2(4, 8), 50, Color(0, 0, 0, 0.3))
	w.draw_circle(Vector2.ZERO, 50, Color("1d1828"))
	w.draw_circle(Vector2.ZERO, 44, Color("ffffff"))
	if it.kind == "brush":
		w.draw_set_transform(p, 0.7, Vector2(s, s))
		w.draw_rect(Rect2(-6, 2, 12, 36), Color("8a5a3c"))
		w.draw_rect(Rect2(-17, -8, 34, 13), Color("9aa3b5"))
		w.draw_colored_polygon(PackedVector2Array([Vector2(-17, -8), Vector2(17, -8), Vector2(14, -28), Vector2(4, -36), Vector2(-14, -28)]), Color("d94bd0"))
	else:
		w.draw_circle(Vector2(-2, 6), 27, Color("2a2438"))
		w.draw_circle(Vector2(-11, -3), 7, Color(1, 1, 1, 0.7))
		w.draw_line(Vector2(12, -16), Vector2(24, -30), Color("8a5a3c"), 7)
		w.draw_circle(Vector2(25, -31), 7.0 + 3.0 * sin(clock * 20.0), Color("ff8a1f"))
	w.draw_set_transform(Vector2.ZERO)

func _draw_blob(b: Blob) -> void:
	var w := world
	var col: Color = Players.COLORS[b.i]
	var dark := Color("1d1828")
	var speed := b.vel.length()
	# cooldown ring on the floor
	w.draw_set_transform(b.pos + Vector2(0, 10))
	w.draw_arc(Vector2.ZERO, 71, 0, TAU, 40, Color(0.08, 0.06, 0.12, 0.55), 13)
	var full := 1.0 - b.cd / DASH_CD
	w.draw_arc(Vector2.ZERO, 71, -PI / 2, -PI / 2 + TAU * full, 40, Color.WHITE if full >= 1.0 else Color(1, 1, 1, 0.6), 7.0 + 12.0 * b.ready_pop)
	if b.big > 0.0:
		w.draw_arc(Vector2.ZERO, 86, -PI / 2, -PI / 2 + TAU * b.big / BIG_T, 40, Color("d94bd0"), 10)
	# squash along the movement
	var st := clampf(speed / 2600.0, 0.0, 0.32)
	var bob := sin(clock * (13.0 if speed > 60.0 else 4.0) + b.phase) * 0.05
	var ang := b.vel.angle() if speed > 60.0 else 0.0
	if b.stun > 0.0:
		st = -0.18
		ang = 0.0
	var pts := PackedVector2Array()
	for k in 30:
		var a := TAU * k / 30.0
		var rr := 1.0 + 0.02 * sin(a * 3.0 + clock * 7.0 + b.phase) + 0.015 * sin(a * 5.0 - clock * 9.0)
		var v := (Vector2.from_angle(a) * rr).rotated(-ang) * Vector2(1.0 + st, 1.0 - st * 0.8)
		pts.append(v.rotated(ang) * Vector2(1.0 - bob, 1.0 + bob))
	for layer in [[R + 7.0, dark], [R, col.lightened(0.12)]]:
		w.draw_set_transform(b.pos, 0.0, Vector2.ONE * layer[0])
		w.draw_colored_polygon(pts, layer[1])
	w.draw_set_transform(b.pos, 0.0, Vector2.ONE * (R / 40.0))
	# drip tuft and shine
	w.draw_circle(Vector2(0, -46), 13, dark)
	w.draw_circle(Vector2(0, -46), 8.5, col.lightened(0.12))
	w.draw_circle(Vector2(-18, -23), 8, Color(1, 1, 1, 0.75))
	if b.stun > 0.0:
		for sx in [-16, 16]:
			for k in [-1, 1]:
				w.draw_line(Vector2(sx - 9, -4 - 9 * k), Vector2(sx + 9, -4 + 9 * k), dark, 6)
		w.draw_circle(Vector2(0, 21), 9, dark)
		for k in 3:
			var a := clock * 7.0 + TAU * k / 3.0
			w.draw_circle(Vector2(cos(a) * 50, -52 + sin(a) * 14), 9, dark)
			w.draw_circle(Vector2(cos(a) * 50, -52 + sin(a) * 14), 6, Color("ffe14d"))
		return
	var look := b.face * 7.0
	for sx in [-16, 16]:
		w.draw_circle(Vector2(sx, -5) + look * 0.7, 14, dark)
		w.draw_circle(Vector2(sx, -5) + look * 0.7, 11.5, Color.WHITE)
		w.draw_circle(Vector2(sx, -5) + look * 1.4, 6.5, dark)
	if b.dash > 0.0 or phase == "win" and b.i == rank[0]:
		w.draw_circle(Vector2(0, 19) + look * 0.6, 10, dark)
		w.draw_circle(Vector2(0, 23) + look * 0.6, 5, Color("ff8fa0"))
	else:
		w.draw_arc(Vector2(0, 12) + look * 0.6, 10, 0.3, PI - 0.3, 10, dark, 5)

func _box(r: Rect2, c: Color, rad: int, border := 0, bc := Color.WHITE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	sb.set_border_width_all(border)
	sb.border_color = bc
	hud.draw_style_box(sb, r)

## Animated text: one font size, scaled by the transform. A changing font size would rasterise new glyphs every frame.
func _zoom(ci: CanvasItem, pos: Vector2, s: String, size: int, zoom: float, col := Color.WHITE, outline := Color(0.08, 0.07, 0.12)) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2.ONE * zoom)
	text(ci, Vector2.ZERO, s, size, col, outline)
	ci.draw_set_transform(Vector2.ZERO)

## Rasterise the big glyphs during the first frame instead of in the middle of play.
func _warm_up() -> void:
	warm = true
	var none := Color(1, 1, 1, 0)
	for w in [["0123456789%?", 54], ["0123456789", 96], ["GO!TIME!", 220], ["0123456789.%", 84], ["REDBLUEYELLOWGREEN WINS!", 170], ["SCORES HIDDEN!", 90], ["REDBLUEYELLOWGREEN", 58]]:
		text(hud, Vector2(960, 540), w[0], w[1], none, none)

func _draw_hud() -> void:
	if not warm: _warm_up()
	var secret := left < HIDE_T
	if phase == "ready" or phase == "play":
		var most := 1.0
		for i in n: most = maxf(most, _share(i))
		for i in n:
			var slot := i if i < 2 else i + 1       # middle slot = timer
			var x := 30.0 + slot * 376.0
			var col: Color = Players.COLORS[i]
			_box(Rect2(x, 14, 356, 108), Color("171221"), 22, 5, col)
			text(hud, Vector2(x + 92, 50), Players.NAMES[i], 34, col)
			var bar := Rect2(x + 20, 84, 316, 24)
			_box(bar, Color("3a324c"), 12)
			if secret:
				text(hud, Vector2(x + 272, 48), "? ?", 54)
				for k in 6:
					hud.draw_circle(Vector2(bar.position.x + 28 + k * 52, 96), 7.0 + 3.0 * sin(clock * 8.0 + k), col)
			else:
				text(hud, Vector2(x + 272, 48), "%d%%" % roundi(_share(i)), 54)
				_box(Rect2(bar.position, Vector2(maxf(24.0, bar.size.x * _share(i) / maxf(most, 25.0)), 24)), col, 12)
		var hot := left <= 5.0 and phase == "play"
		var beat := 1.0 + (0.25 * fposmod(left, 1.0) if hot else 0.0)
		_zoom(hud, Vector2(960, 68), str(ceili(left)), 96, beat, Color("ff5a5a") if hot else Color.WHITE)
	if phase == "ready":
		hud.draw_rect(Rect2(0, 330, 1920, 420), Color(0.07, 0.05, 0.12, 0.82))
		text(hud, Vector2(960, 420), "PAINT WAR", 110, Color("ffc928"))
		text(hud, Vector2(960, 532), "Cover the most canvas!   Button = SPLAT DASH", 58)
		var u := fposmod(t, 0.7) / 0.7
		_zoom(hud, Vector2(960, 660), str(clampi(ceili(3.0 - t / 0.7), 1, 3)), 150, 1.0 - 0.27 * u)
	elif phase == "play":
		if t < 0.7:
			_zoom(hud, Vector2(960, 560), "GO!", 220, 1.0 + 0.7 * t, Color(1, 1, 1, 1.0 - t / 0.7), Color(0.08, 0.07, 0.12, 1.0 - t / 0.7))
		if secret and left > HIDE_T - 1.4:
			text(hud, Vector2(960, 230), "SCORES HIDDEN!", 90, Color("ffc928"))
	else:
		_draw_result()

func _draw_result() -> void:
	if phase == "count" and t < 1.0:
		_zoom(hud, Vector2(960, 540), "TIME!", 220, 1.36 - 0.36 * minf(1.0, t * 4.0), Color("ffc928"))
		return
	hud.draw_rect(Rect2(-40, -40, 2000, 1160), Color(0.07, 0.05, 0.12, 0.78 if phase == "win" else 0.78 * minf(1.0, (t - 1.0) * 4.0)))
	var top := maxf(1.0, _share(rank[0]))
	for i in n:
		var x := 960.0 + (i - (n - 1) * 0.5) * 380.0
		var col: Color = Players.COLORS[i]
		var h := maxf(30.0, 560.0 * shown[i] / top)
		var champ: bool = phase == "win" and i == rank[0]
		if champ:
			x += sin(t * 18.0) * 5.0
		_box(Rect2(x - 120, 930 - h, 240, h), col if not locked[i] or phase == "win" else col.darkened(0.25), 26, 8, Color.WHITE if champ else col.lightened(0.35))
		_zoom(hud, Vector2(x, 930 - h - 60), "%.1f%%" % shown[i], 84, 1.0 if not champ else 1.24)
		text(hud, Vector2(x, 990), Players.NAMES[i], 58, col)
	if phase == "win":
		for d in drops:
			hud.draw_circle(d.pos, d.r * minf(1.0, d.life * 4.0), Players.COLORS[d.i])
		_zoom(hud, Vector2(960, 130), "%s WINS!" % Players.NAMES[rank[0]], 170, 1.0 + 0.12 * sin(t * 9.0), Players.COLORS[rank[0]])
