class_name Racer
extends RefCounted
## One player in a race: the car and everything that can be going on with it. racers.gd and its add-ons ask here
## whether something reaches a car and what it does to it; nobody else combines the timers below. The rule:
## star and giant stop everything, a bubble stops one hit of any kind, and a car that is changing places cannot be
## touched and picks nothing up. The callers add the sound, the smoke and the push.
signal popped                 # the bubble took a hit
const HEARTS = 3
const STAR = 4.0              # seconds
const GIANT = 4.0
const ZAP = 2.2
const HOOK = 1.6
var i := 0                    # player index
var car: Car
var road: Road
var prog := 0                 # progress in 20 px samples, laps included
# the whole match
var charm := false            # Lucky Charm chosen in the lobby
var score := 0
var stats := {"falls": 0.0, "hits": 0.0, "air": 0.0, "gifts": 0.0, "bumps": 0.0}   # for the bonus stars
# this round
var hearts := HEARTS
var gained := 0
var item := ""
var name_t := 0.0             # shows the present's name
var honk_t := 0.0             # counts down after a honk
var drift_t := 0.0            # how long the current slide has lasted
var band := 0.0               # catch-up help, 0.28 = 28 % faster
var size := 1.0               # eased: giant, tiny rounds
var on_cut := -1              # which shortcut the car is on, -1 = none
# where it is, if not simply on the road
var fall_t := 0.0             # >0: falling, or away
var away := false             # left behind, waiting to drop back in (fall_t counts down)
var alt := 0.0                # height above the road (jumps)
var valt := 0.0
var glide := {}               # {} or {from, k (road position it flies to), lat, v, t}: changing places
var back_t := 0.0             # just returned: show the name
var stuck_t := 0.0
var lost_t := 0.0
# what presents did to it
var star_t := 0.0             # invincible
var zap_t := 0.0              # slowed down
var big_t := 0.0              # giant
var bubble := false           # blocks the next hit
var hook_t := 0.0             # being pulled towards hook_to
var hook_to := 0
var wants_cut := -1           # the shortcut a bot has decided to take

func _init(player: int, c: Car, on: Road) -> void:
	i = player
	car = c
	road = on
	charm = bool(Players.roster[i].get("charm", false))

## A new round: the car stands at pos, road position k.
func reset(k: int, pos: Vector2, heading: float) -> void:
	car.setup(i, pos, heading)
	car.z_index = 3
	prog = k
	hearts = HEARTS + int(charm)
	gained = 0
	item = ""
	name_t = 0.0
	honk_t = 0.0
	drift_t = 0.0
	band = 0.0
	size = 1.0
	on_cut = -1
	fall_t = 0.0
	away = false
	land()
	glide = {}
	back_t = 0.0
	stuck_t = 0.0
	lost_t = 0.0
	star_t = 0.0
	zap_t = 0.0
	big_t = 0.0
	bubble = false
	hook_t = 0.0
	wants_cut = -1

## Every tick of the race, whatever the car is doing.
func tick(dt: float) -> void:
	back_t = maxf(0.0, back_t - dt)
	name_t = maxf(0.0, name_t - dt)
	honk_t = maxf(0.0, honk_t - dt)
	star_t = maxf(0.0, star_t - dt)
	zap_t = maxf(0.0, zap_t - dt)
	big_t = maxf(0.0, big_t - dt)
	hook_t = maxf(0.0, hook_t - dt)

## Can be seen on the table: not out, falling or away. May be in the air or changing places.
func present() -> bool:
	return car.alive and fall_t <= 0.0

## Drives or jumps by itself: present and not changing places.
func in_play() -> bool:
	return present() and glide.is_empty()

## On the road, so things on the road can touch it.
func grounded() -> bool:
	return in_play() and alt <= 0.0

## 1 = on the bridge, 0 = below.
func level() -> int:
	return int(road.deck(prog))

## Does something at p touch the car? lvl as in level(), high = it reaches cars in a jump, too.
func reached(p: Vector2, radius: float, lvl: int, high := 0.0) -> bool:
	return in_play() and alt <= high and level() == lvl and car.position.distance_to(p) < radius

func launch(speed: float) -> void:
	valt = speed
	alt = maxf(alt, 1.0)

func land() -> void:
	alt = 0.0
	valt = 0.0

## Into a hole or off the table; racers.gd brings it back.
func fall() -> void:
	fall_t = 0.7
	stats.falls += 1.0
	land()

## Gone from the table; racers.gd brings it back after t seconds.
func send_away(t: float) -> void:
	away = true
	fall_t = t
	car.visible = false

## Star and giant: nothing on the road can do anything to this car.
func untouchable() -> bool:
	return star_t > 0.0 or big_t > 0.0

## May trams, water, the UFO and the police have it? Not in the air, and not just after it came back.
func fair_game() -> bool:
	return grounded() and not untouchable() and back_t <= 0.0

## Something hits the car: does its protection stop it? A bubble is gone then.
func shrugs_off() -> bool:
	if untouchable() or not glide.is_empty(): return true
	if not bubble: return false
	bubble = false
	car.immune_t = maxf(car.immune_t, 1.0)
	popped.emit()
	return true

## Spin the car for about t seconds. True if it does; not if it is protected or has only just stopped spinning.
func hit(t: float) -> bool:
	if car.immune_t > 0.0 or shrugs_off(): return false
	if not car.spin(t * (0.45 if Players.princess(i) else 0.6 if charm else 1.0)): return false
	stats.hits += 1.0
	return true

## Lightning. True if it slows the car.
func zap() -> bool:
	if shrugs_off(): return false
	zap_t = ZAP
	stats.hits += 1.0
	return true

## Ran into this one: does a star or a giant do it any harm? touching = the bodies met. True if it was flattened.
func run_over_by(other: Racer, touching: bool) -> bool:
	if other.big_t > 0.0 and car.position.distance_to(other.car.position) < 72.0 and hit(0.9): return true
	if other.star_t > 0.0 and touching: hit(0.9)
	return false
