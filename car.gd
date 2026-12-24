class_name Car
extends Node2D
## Toy car: arcade drift physics + drawing. No Godot physics engine involved.
const RADIUS = 23.0
var idx := 0
var vel := Vector2.ZERO
var heading := 0.0
var spin_t := 0.0        # >0: out of control
var immune_t := 0.0
var boost_t := 0.0
var alive := true
var max_speed := 640.0
var accel := 900.0
var grip := 5.0
var turn_rate := 3.9
var spin_vis := 0.0

func setup(i: int, pos: Vector2, h: float) -> void:
	idx = i
	position = pos
	heading = h
	rotation = h
	vel = Vector2.ZERO
	spin_t = 0.0
	boost_t = 0.0
	immune_t = 0.0
	alive = true
	visible = true
	scale = Vector2.ONE
	queue_redraw()

func spin(t := 1.0) -> bool:
	if immune_t > 0.0 or not alive:
		return false
	spin_t = t
	immune_t = t + 1.2
	Sfx.play("spin", -4)
	return true

## turn/throttle in -1..1; speed_mul and grip_mul come from the surface.
func drive(dt: float, turn: float, throttle: float, speed_mul := 1.0, grip_mul := 1.0) -> void:
	immune_t = maxf(0.0, immune_t - dt)
	if spin_t > 0.0:
		spin_t -= dt
		spin_vis += 14.0 * dt
		vel *= exp(-2.2 * dt)
	else:
		spin_vis = lerp_angle(spin_vis, 0.0, 1.0 - exp(-14.0 * dt))
		var top := max_speed * speed_mul
		var acc := accel
		if boost_t > 0.0:
			boost_t -= dt
			top *= 1.6
			acc *= 3.0
			throttle = 1.0
		var vf := vel.dot(Vector2.from_angle(heading))
		var tr := clampf(absf(vf) / 160.0, 0.45, 1.0)
		heading = wrapf(heading + turn * turn_rate * tr * (signf(vf) if vf < -30.0 else 1.0) * dt, -PI, PI)
		var fwd := Vector2.from_angle(heading)
		var side := fwd.orthogonal()
		vf = vel.dot(fwd)
		var vl := vel.dot(side)
		if absf(vf) > top:
			vf = move_toward(vf, top * signf(vf), 1500.0 * dt)
		elif throttle != 0.0:
			vf = move_toward(vf, top * throttle, acc * (2.0 if vf * throttle < 0.0 else 1.0) * dt)
		else:
			vf = move_toward(vf, 0.0, 420.0 * dt)
		vl *= exp(-grip * grip_mul * dt)
		vel = fwd * vf + side * vl
	position += vel * dt
	rotation = heading + spin_vis

func slip() -> float:
	return absf(vel.dot(Vector2.from_angle(heading).orthogonal()))

## Push two cars apart and bounce. Returns impact speed (0 = no contact).
static func collide(a: Car, b: Car, bounce := 0.9) -> float:
	var d := b.position - a.position
	var dist := d.length()
	if dist >= RADIUS * 2.0:
		return 0.0
	var n := d / dist if dist > 0.01 else Vector2.RIGHT
	var push := (RADIUS * 2.0 - dist) * 0.5
	a.position -= n * push
	b.position += n * push
	var rel := (a.vel - b.vel).dot(n)
	if rel <= 0.0:
		return 0.0
	var j := rel * (1.0 + bounce) * 0.5
	a.vel -= n * j
	b.vel += n * j
	return rel

## Bounce off a static capsule (a==b for a circle). Returns impact speed.
func hit_static(a: Vector2, b: Vector2, r: float) -> float:
	var c := Geometry2D.get_closest_point_to_segment(position, a, b) if a != b else a
	var d := position - c
	var dist := d.length()
	if dist >= r + RADIUS:
		return 0.0
	var n := d / dist if dist > 0.01 else Vector2.UP
	position = c + n * (r + RADIUS)
	var vn := vel.dot(n)
	if vn < 0.0:
		vel -= n * vn * 1.45
		return -vn
	return 0.0

func _draw() -> void:
	var col: Color = Players.COLORS[idx]
	var dark := col.darkened(0.35)
	draw_set_transform(Vector2(3, 5).rotated(-rotation))
	_box(Rect2(-29, -16, 58, 32), Color(0, 0, 0, 0.3), 8)
	draw_set_transform(Vector2.ZERO)
	for p in [Vector2(-18, -17), Vector2(18, -17), Vector2(-18, 17), Vector2(18, 17)]:
		_box(Rect2(p - Vector2(8, 5), Vector2(16, 10)), Color("1c1c22"), 3)
	_box(Rect2(-29, -15, 58, 30), dark, 9)
	_box(Rect2(-28, -13, 56, 26), col, 8)
	draw_rect(Rect2(-28, -4, 56, 8), Color(1, 1, 1, 0.85))
	_box(Rect2(-14, -11, 26, 22), Color("20283a"), 6)
	_box(Rect2(-10, -9, 15, 18), col.lightened(0.15), 4)
	draw_circle(Vector2(26, -9), 3.5, Color("fff6c8"))
	draw_circle(Vector2(26, 9), 3.5, Color("fff6c8"))
	draw_rect(Rect2(-31, -14, 5, 28), dark)

func _box(r: Rect2, c: Color, rad: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	draw_style_box(sb, r)
