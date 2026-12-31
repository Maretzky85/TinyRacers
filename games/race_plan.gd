class_name RacePlan
extends RefCounted
## What kind of race it will be: decided once, before anything is built, from the answers of the setup screen, the
## EXTRAS and the dice. racers.gd only builds what is written here. tools/demo.gd may force anything with its opts.
const Tracks = preload("res://games/tracks.gd")
const RULES = {"ice": "THE ROAD IS ICE!", "giant": "EVERYBODY IS HUGE!", "rockets": "ROCKETS FOR EVERYONE!", "turbo": "TURBO ROUND!", "tiny": "TINY TINY RACERS!"}
var track := 0                # index into Tracks.names()
var backwards := false
var weather := "none"         # "none", "rain", "snow"
var night := false
var solo := false             # practice: nobody and nothing else on the road
var teams := false            # 2 v 2
var target := 9               # points to win
var rounds := 0               # >0: stop after that many rounds instead
var luck := true              # events, wild presents and bonus stars
var hazards := true
var visitors := true
var bees := true
var _rule = null              # forced silly rule

## opts: track (-1 = surprise), target, rounds, short (part of a mix), teams, trial, and to force something: reverse, weather, night, luck, rule
static func make(opts: Dictionary, players: int) -> RacePlan:
	var p := RacePlan.new()
	p.solo = opts.has("trial")
	p.backwards = not p.solo and Opt.on("reverse") and randf() < 0.25
	if opts.has("reverse"): p.backwards = int(opts.reverse) == 1
	p.track = int(opts.get("track", -1))
	if p.track < 0:
		var all := range(Tracks.count())
		if int(opts.get("night", 0)) == 1: all = all.filter(func(i): return Tracks.theme(i) != "darkroom")
		p.track = all[randi() % all.size()]
	p.track %= Tracks.count()
	p.teams = players == 4 and int(opts.get("teams", 0)) == 1
	p.target = int(opts.get("target", 9))
	if p.teams: p.target = p.target * 5 / 3   # points of two players together
	p.rounds = int(opts.get("rounds", 2 if int(opts.get("short", 0)) == 1 else 0))
	p.luck = int(opts.get("luck", 1)) != 0 and Opt.on("luck") and not p.solo
	p.hazards = Opt.on("hazards") and not p.solo
	p.visitors = Opt.on("visitors") and not p.solo
	p.bees = Opt.on("bees") and not p.solo
	var theme := Tracks.theme(p.track)
	if Opt.on("weather"):   # indoors only the christmas table gets snow
		if theme in ["garden", "map"] and randf() < 0.35: p.weather = "rain" if randf() < 0.55 else "snow"
		elif theme == "christmas" and randf() < 0.5: p.weather = "snow"
	p.weather = str(opts.get("weather", p.weather))
	if never_dark(p.track) == "": p.night = int(opts.get("night", int(Opt.on("night") and randf() < 0.25))) == 1
	p._rule = opts.get("rule")
	return p

## Why there can be no night race on this track (-1 = surprise), "" = there can.
static func never_dark(track_: int) -> String:
	if Opt.on("light"): return "NO NIGHT WITH LIGHTER GRAPHICS (EXTRAS)"
	return "THE DARKROOM HAS ITS OWN LIGHT: NO NIGHT HERE" if track_ >= 0 and Tracks.theme(track_) == "darkroom" else ""

## The next round: how many times its points count.
func jackpot(round_no: int) -> int:
	return 2 if luck and round_no > 1 and randf() < 0.35 else 1

## The next round: its silly rule, a key of RULES or "".
func rule(round_no: int) -> String:
	var r: String = RULES.keys().pick_random() if Opt.on("crazy") and round_no > 1 and randf() < 0.34 else ""
	return r if _rule == null else str(_rule)

## For the first 3-2-1.
func title() -> String:
	return Tracks.names()[track] + (" REVERSED" if backwards else "") + (" BY NIGHT" if night else "") + {"rain": " IN THE RAIN", "snow": " IN THE SNOW"}.get(weather, "")
