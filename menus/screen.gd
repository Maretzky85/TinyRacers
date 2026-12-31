class_name MenuScreen
extends RefCounted
## One screen of the menu: what is chosen on it, what the buttons do and how it looks. main.gd keeps one of each for
## the whole evening, calls open() when it comes up, then step() every tick and draw() every frame.
## A screen may use of main: t (seconds since it came up), pending, chooser, series, lobby, screens, go(), devs(),
## just(), hint_dev(), teamed(), finished() and what starts or ends a game. Nothing that starts with _.
const Art = preload("res://menu_art.gd")
var main: Node
var art: Art                  # the drawing kit

func open() -> void: pass
func step(_dt: float) -> void: pass
func draw(_ci: Node2D) -> void: pass
