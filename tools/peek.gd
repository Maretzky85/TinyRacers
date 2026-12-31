extends Node2D
## Snapshot of each jump on a track: args dir track
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var t = load("res://games/tracks.gd").get_track(int(a[1]))
	var picture = load("res://games/track_picture.gd").new(); picture.track = t; add_child(picture)
	var cam := Camera2D.new(); cam.zoom = Vector2(1.3, 1.3); add_child(cam); cam.make_current()
	var spots: Array = t.jumps.map(func(j): return j.pos + j.dir * 60.0)
	if not t.over.is_empty(): spots.append(t.pts[t.over.mid])
	for k in spots.size():
		cam.position = spots[k]
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/p%02d_%d.png" % [a[0], int(a[1]), k])
	get_tree().quit()
