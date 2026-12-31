class_name Racer
extends RefCounted
## One player in a race: the car and everything that can be going on with it. racers.gd and its add-ons ask here
## whether a car can be reached; nobody else combines the timers below.
signal popped                 # the bubble took a hit
const HEARTS = 3
var i := 0                    # player index
var car: Car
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
# bots
var bot_off := 0.0
var bot_skill := 0.9
var bot_item_t := 1.0
var bot_cut := -1             # the shortcut a bot has decided to take

func _init(player: int, c: Car) -> void:
	i = player
	car = c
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
	bot_off = randf_range(-55, 55)
	bot_skill = float(Players.roster[i].get("skill", randf_range(0.86, 0.97)))
	bot_cut = -1

## Can be seen on the table: not out, falling or away. May be in the air or changing places.
func present() -> bool:
	return car.alive and fall_t <= 0.0

## Drives or jumps by itself: present and not changing places.
func in_play() -> bool:
	return present() and glide.is_empty()

## On the road, so things on the road can touch it.
func grounded() -> bool:
	return in_play() and alt <= 0.0

func launch(speed: float) -> void:
	valt = speed
	alt = maxf(alt, 1.0)

func land() -> void:
	alt = 0.0
	valt = 0.0

## Gone from the table; racers.gd brings it back after t seconds.
func send_away(t: float) -> void:
	away = true
	fall_t = t
	car.visible = false

## Star and giant shrug everything off.
func untouchable() -> bool:
	return star_t > 0.0 or big_t > 0.0

## Spin the car unless it is protected. True if it spins.
func hit(t: float) -> bool:
	if untouchable(): return false
	if bubble and car.immune_t <= 0.0:
		bubble = false
		car.immune_t = 1.0
		popped.emit()
		return false
	if not car.spin(t * (0.45 if Players.princess(i) else 0.6 if charm else 1.0)): return false
	stats.hits += 1.0
	return true
