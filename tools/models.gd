extends Node2D
## Contact sheet of all car models. -- out.png
func _ready() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color("4a4d57"))
	for m in CarModels.LIST.size():
		var p := Vector2(200 + (m % 5) * 380, 250 + (m / 5) * 420)
		draw_set_transform(p, -0.3, Vector2(5, 5)); CarModels.draw(self, m, Players.COLORS[m % 4])
		draw_set_transform(p + Vector2(0, 190), 0.0, Vector2(1, 1)); CarModels.draw(self, m, Players.COLORS[(m + 1) % 4])
	draw_set_transform(Vector2.ZERO)
