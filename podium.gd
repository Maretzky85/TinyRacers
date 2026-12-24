class_name Podium
## Winners' ceremony: cars on the steps, trophy, fireworks and confetti. draw(ci, order, t, names) paints the whole screen.
const STEP_H = [330.0, 230.0, 150.0]
const STEP_X = [960.0, 600.0, 1320.0]

static func draw(ci: CanvasItem, order: Array, t: float, title: String) -> void:
	for k in 12:   # evening sky
		ci.draw_rect(Rect2(0, k * 90, 1920, 91), Color("1b1640").lerp(Color("6b3a7a"), k / 11.0))
	for k in 60:
		var p := Vector2(fmod(k * 397.0, 1920.0), fmod(k * 211.0, 620.0))
		ci.draw_circle(p, 1.5 + (k % 3), Color(1, 1, 1, 0.35 + 0.35 * sin(t * 2.0 + k)))
	for k in 7: _firework(ci, k, t)
	_crowd(ci, t)
	ci.draw_rect(Rect2(0, 900, 1920, 180), Color("3a3350"))
	ci.draw_rect(Rect2(0, 900, 1920, 10), Color("5b5080"))
	for place in [2, 1, 0]:   # third first
		if place >= order.size(): continue
		var i: int = order[place]
		var show := clampf((t - (2 - place) * 0.9) * 2.2, 0.0, 1.0)
		if show <= 0.0: continue
		var h: float = STEP_H[place] * (1.0 - pow(1.0 - show, 3.0))
		var x: float = STEP_X[place]
		var col: Color = [Color("ffcf3a"), Color("cfd6e2"), Color("d08a4e")][place]
		ci.draw_rect(Rect2(x - 170, 900 - h, 340, h), col.darkened(0.25))
		ci.draw_rect(Rect2(x - 170, 900 - h, 340, 22), col)
		if h > 100.0: Minigame.text(ci, Vector2(x, 900 - h * 0.5 + 10), str(place + 1), 110, col.lightened(0.4), col.darkened(0.6))
		if show >= 1.0:
			var drop := clampf((t - (2 - place) * 0.9 - 0.45) * 3.0, 0.0, 1.0)
			var y := lerpf(-120.0, 900 - h - 62.0, drop * drop)
			if drop >= 1.0: y -= 22.0 * absf(sin(t * 5.0 + place)) * (1.6 if place == 0 else 0.6)
			ci.draw_set_transform(Vector2(x, y), sin(t * 4.0 + place) * 0.12 - PI * 0.5 * float(place == 0 and fmod(t, 4.0) > 3.0) * sin(fmod(t, 1.0) * PI), Vector2.ONE * (3.9 if place == 0 else 3.0))
			CarModels.draw(ci, int(Players.roster[i].get("model", 0)) if Opt.on("models") else 0, Players.COLORS[i], t)
			if place == 0 and Opt.on("hats"): Hats.crown(ci)
			else: Hats.draw(ci, Hats.of(i), Players.COLORS[i], t)
			ci.draw_set_transform(Vector2.ZERO)
			Minigame.text(ci, Vector2(x, 948), Players.NAMES[i], 56, Players.COLORS[i])
	if order.size() > 3 and t > 1.0:
		var i: int = order[3]   # the fourth waits at the side with a balloon
		var p := Vector2(1690, 850)
		ci.draw_line(p, p + Vector2(20 * sin(t), -190), Color(1, 1, 1, 0.7), 3.0)
		ci.draw_circle(p + Vector2(20 * sin(t), -225), 42.0, Players.COLORS[i].lightened(0.2))
		ci.draw_set_transform(p, sin(t * 3.0) * 0.08, Vector2.ONE * 2.3)
		CarModels.draw(ci, int(Players.roster[i].get("model", 0)) if Opt.on("models") else 0, Players.COLORS[i], t)
		Hats.draw(ci, Hats.of(i), Players.COLORS[i], t)
		ci.draw_set_transform(Vector2.ZERO)
		Minigame.text(ci, Vector2(1690, 948), Players.NAMES[i], 44, Players.COLORS[i])
	if t > 2.4:
		_trophy(ci, Vector2(960, 250 + 8.0 * sin(t * 2.0)), minf(1.0, (t - 2.4) * 3.0))
		for k in 90:   # confetti
			var x := fmod(k * 173.0 + 40.0 * sin(t * 2.0 + k), 1920.0)
			var y := fmod(k * 97.0 + (t - 2.4) * (150.0 + (k % 7) * 26.0), 1160.0) - 60.0
			ci.draw_set_transform(Vector2(x, y), t * 4.0 + k)
			ci.draw_rect(Rect2(-8, -5, 16, 10), Players.COLORS[order[0]].lightened(0.3 * (k % 3)) if k % 2 else Color.from_hsv(fmod(k * 0.13, 1.0), 0.7, 1.0))
		ci.draw_set_transform(Vector2.ZERO)
	Minigame.text(ci, Vector2(960, 80), title, 96, Players.COLORS[order[0]])

static func _firework(ci: CanvasItem, k: int, t: float) -> void:
	var life := 2.6
	var tt := t + k * 0.77
	var run := floorf(tt / life)
	var u := fmod(tt, life)
	var h := fmod(absf(sin((run + 1.0) * 12.9 + k * 78.2)) * 437.5, 1.0)
	var p := Vector2(160 + h * 1600, 150 + fmod(h * 7.0, 1.0) * 330)
	var c := Color.from_hsv(fmod(h * 3.0, 1.0), 0.65, 1.0)
	if u < 0.7:
		ci.draw_circle(Vector2(p.x, lerpf(900, p.y, 1.0 - pow(1.0 - u / 0.7, 2.0))), 5.0, Color(1, 0.9, 0.7, 0.9))
		return
	var s := (u - 0.7) / (life - 0.7)
	for q in 18:
		var d := Vector2.from_angle(q * TAU / 18.0) * 190.0 * (1.0 - pow(1.0 - s, 3.0)) + Vector2(0, 90.0 * s * s)
		ci.draw_circle(p + d, 7.0 * (1.0 - s), Color(c, 1.0 - s))
		ci.draw_circle(p + d * 0.6, 5.0 * (1.0 - s), Color(c.lightened(0.5), 1.0 - s))

static func _crowd(ci: CanvasItem, t: float) -> void:
	for row in 2:
		for k in 49:
			var x := k * 41.0 - 20.0 + row * 20.0
			var y := 838.0 + row * 42.0 - 13.0 * absf(sin(t * 6.0 + k * 1.7 + row))
			var c := Color.from_hsv(fmod(k * 0.37 + row * 0.2, 1.0), 0.45, 0.42 + 0.12 * row)
			ci.draw_circle(Vector2(x, y + 34), 21.0, c)
			ci.draw_circle(Vector2(x, y), 14.0, Color("c9a083").darkened(0.35 - 0.1 * row))

static func _trophy(ci: CanvasItem, p: Vector2, s: float) -> void:
	var gold := Color("ffcf3a")
	var dark := Color("c98f12")
	ci.draw_set_transform(p, 0.0, Vector2(s, s))
	for q in [-1.0, 1.0]: ci.draw_arc(Vector2(58 * q, -22), 32.0, 0, TAU, 28, dark, 13.0)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-66, -72), Vector2(66, -72), Vector2(54, 4), Vector2(22, 38), Vector2(-22, 38), Vector2(-54, 4)]), gold)
	ci.draw_rect(Rect2(-70, -82, 140, 15), Color("ffe48a"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-44, -60), Vector2(-26, -60), Vector2(-24, 12), Vector2(-34, 0)]), Color(1, 1, 1, 0.45))
	ci.draw_rect(Rect2(-11, 36, 22, 30), dark)
	ci.draw_rect(Rect2(-44, 64, 88, 24), Color("4a3a2a"))
	ci.draw_set_transform(Vector2.ZERO)
