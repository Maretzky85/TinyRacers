class_name RaceAddon
extends Node2D
## A part of a race: presents, places, luck, and the extras weather, hazards, visitors, bees. racers.gd sets `race`
## before add_child, then calls reset() per round, step(dt) per race tick and overlay(ci) from the HUD.
## It may use of the race: opts, plan, racers, n, trk, road, cam, clock, st_t, state, shake, guests, presents,
## places, luck, alive(), in_order(), foes_ahead(), next_foe(), leader(), mates(), view(), puff() and say(). Nothing that starts with _.
## What happens to a car goes through its Racer: reached(), fair_game(), shrugs_off(), hit(), zap().
const Race = preload("res://games/racers.gd")
var race: Race

func reset() -> void: pass
func step(_dt: float) -> void: pass
func overlay(_ci: CanvasItem) -> void: pass
