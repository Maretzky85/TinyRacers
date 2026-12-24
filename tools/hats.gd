extends Node2D
## Contact sheet of all hats. -- out.png
func _ready() -> void:
	Painter.make(self, func(ci):
		ci.draw_rect(Rect2(0, 0, 1920, 1080), Color("55506a"))
		for k in Hats.LIST.size() + 1:
			ci.draw_set_transform(Vector2(200 + (k % 4) * 500, 180 + (k / 4) * 340), -0.4, Vector2.ONE * 4.5)
			CarModels.draw(ci, k % 10, Players.COLORS[k % 4], 0.3)
			if k < Hats.LIST.size(): Hats.draw(ci, k, Players.COLORS[k % 4], 0.3)
			else: Hats.crown(ci)
		ci.draw_set_transform(Vector2.ZERO))
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
