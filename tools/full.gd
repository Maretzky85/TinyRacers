extends Node2D
## Whole table to PNG: args dir track
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var F = load("res://games/features.gd")
	var t = F.decorate(load("res://games/tracks.gd").get_track(int(a[1])))
	var N = load("res://games/nature.gd")
	if N.wanted(t):
		var nat = N.new(); nat.track = t; add_child(nat)
	var art = load("res://games/track_art.gd").new(); art.track = t; add_child(art)
	for z in [[load("res://games/shortcuts.gd").draw, 1], [F.draw_jumps, 1], [F.draw_deck_shadow, 2], [F.draw_deck, 4]]:
		var l := Node2D.new(); l.z_index = z[1]; l.draw.connect(func(): z[0].call(l, t)); add_child(l)
	var cam := Camera2D.new(); add_child(cam); cam.make_current(); cam.position = t.table.get_center()
	cam.zoom = Vector2.ONE * minf(1900.0 / t.table.size.x, 1060.0 / t.table.size.y)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/f%02d.png" % [a[0], int(a[1])])
	get_tree().quit()
