class_name RaceAddon
extends Node2D
## Something extra in a race: weather, hazards, visitors, bees. racers.gd sets `race` before add_child, then calls
## reset() per round, step(dt) per race tick and overlay(ci) from the HUD.
## An add-on may use of the race: racers, n, trk, pts, np, cam, clock, st_t, state, event, shake,
## dir_at(), straightness(), alive(), leader(), view(), puff() and say(). Nothing that starts with _.
const Race = preload("res://games/racers.gd")
var race: Race

func reset() -> void: pass
func step(_dt: float) -> void: pass
func overlay(_ci: CanvasItem) -> void: pass
