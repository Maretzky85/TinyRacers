extends Node2D
## Whole table to PNG: args dir track
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var t = load("res://games/tracks.gd").get_track(int(a[1]))
	var picture = load("res://games/track_picture.gd").new(); picture.track = t; add_child(picture)
	var cam := Camera2D.new(); add_child(cam); cam.make_current(); cam.position = t.table.get_center()
	cam.zoom = Vector2.ONE * minf(1900.0 / t.table.size.x, 1060.0 / t.table.size.y)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/f%02d.png" % [a[0], int(a[1])])
	get_tree().quit()
