class_name ArenaCar
extends Car
## A car of the small games. The button is a dash: a short burst, then a wait. What a dash does to others is up to the
## game: ask dashing(). Every game sets its own numbers, see ArenaGame.add_car().
var dash_every := 2.0         # seconds from one dash to the next
var dash_time := 0.35         # how long it counts as a dash
var dash_push := 0.28         # how long the motor pushes
var dash_from := 0.0          # >0: the car leaps forward, at least this fast
var wait := 0.0               # until the next dash
var _dash := 0.0

func setup(i: int, pos: Vector2, h: float) -> void:
	super(i, pos, h)
	wait = 0.0
	_dash = 0.0

func dashing() -> bool:
	return _dash > 0.0

func stop_dash() -> void:
	_dash = 0.0
	boost_t = 0.0

## Once per tick, before drive(). A car that spins cannot dash.
func button(dt: float, pressed: bool) -> void:
	wait = maxf(0.0, wait - dt)
	_dash = maxf(0.0, _dash - dt)
	if not pressed or wait > 0.0 or spin_t > 0.0: return
	wait = dash_every
	_dash = dash_time
	boost_t = dash_push
	if dash_from > 0.0: vel = Vector2.from_angle(heading) * maxf(leap(), dash_from)
	Sfx.play("boost", -6, randf_range(0.95, 1.1))

## Speed right after the start of a dash.
func leap() -> float:
	return vel.dot(Vector2.from_angle(heading)) + 220.0
