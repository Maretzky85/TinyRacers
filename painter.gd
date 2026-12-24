class_name Painter
extends Node2D
## A layer that redraws every frame through a callable.
var fn: Callable
static func make(parent: Node, f: Callable, z := 0) -> Painter:
	var p := Painter.new()
	p.fn = f
	p.z_index = z
	parent.add_child(p)
	return p
func _process(_d: float) -> void:
	queue_redraw()
func _draw() -> void:
	fn.call(self)
