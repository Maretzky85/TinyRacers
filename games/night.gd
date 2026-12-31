extends Node2D
## Night race: everything dark except headlights, street lamps, rockets and stars. racers.gd sets `race` first.
const DARK = Color(0.30, 0.32, 0.52)
const LAMPS = 8            # pool; a canvas item can take 16 lights at most
var race
var heads: Array[PointLight2D] = []
var pool: Array[PointLight2D] = []
var spots: PackedVector2Array = []

func _ready() -> void:
	var m := CanvasModulate.new()
	m.color = DARK
	add_child(m)
	var beam := _texture(true)
	var glow := _texture(false)
	for i in race.n:
		heads.append(_light(beam, 5.2, 1.15, Color("fff0c4")))
	var lamps: PackedVector2Array = race.trk.get("lamps", PackedVector2Array())
	spots = lamps.duplicate()
	if spots.size() < 12:   # no street lamps here: little lanterns along the road
		var side := 1.0
		for k in range(0, race.road.np, 26):
			spots.append(race.road.point(k) + race.road.across(k) * side * (float(race.trk.width) * 0.5 + 34.0))
			side = -side
		var l := Painter.make(self, _draw_lanterns, 3)
		l.set_process(false)
	for i in LAMPS: pool.append(_light(glow, 4.2, 0.9, Color("ffc877")))

func _light(tex: Texture2D, s: float, e: float, c: Color) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = tex
	l.texture_scale = s
	l.energy = e
	l.color = c
	l.range_z_max = 10
	add_child(l)
	return l

func _texture(beam: bool) -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5) / 63.5
			var r := d.length()
			var v := pow(clampf(1.0 - r, 0.0, 1.0), 1.6)
			if beam:
				var a := absf(d.angle())
				v = pow(clampf(1.0 - r, 0.0, 1.0), 0.8) * smoothstep(0.55, 0.2, a) * smoothstep(0.03, 0.12, r) + pow(clampf(1.0 - r * 3.4, 0.0, 1.0), 1.2) * 0.85
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return ImageTexture.create_from_image(img)

func _process(_d: float) -> void:
	for i in race.n:
		var c: Car = race.racers[i].car
		heads[i].visible = c.alive and not race.racers[i].away
		heads[i].position = c.position
		heads[i].rotation = c.rotation
		heads[i].color = Color.from_hsv(fmod(race.clock * 1.5, 1.0), 0.5, 1.0) if race.racers[i].star_t > 0.0 else Color("fff0c4")
	var mid: Vector2 = race.cam.position
	var near: Array = []
	for p in spots:
		var d := p.distance_squared_to(mid)
		if d < 1.7e6: near.append([d, p])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for k in LAMPS:
		pool[k].visible = k < near.size()
		if k < near.size():
			pool[k].position = near[k][1]
			pool[k].energy = 0.9 * clampf((1.7e6 - near[k][0]) / 5.0e5, 0.0, 1.0)

func _draw_lanterns(ci: Node2D) -> void:
	for p in spots:
		ci.draw_circle(p + Vector2(3, 5), 15.0, Color(0, 0, 0, 0.3))
		ci.draw_circle(p, 14.0, Color("4a3a2a"))
		ci.draw_circle(p, 10.0, Color("fff2b8"))
