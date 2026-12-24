extends Node
## -- gp [shots=/dir] plays a Grand Prix instead.
## Plays a whole 5-game Minigame Mix with bots through the real main.gd.
func _ready() -> void:
	Engine.time_scale = 12.0
	Engine.physics_ticks_per_second = 720
	Engine.max_physics_steps_per_frame = 400
	for i in 4: Players.roster.append({"dev": "bot", "classic": false, "score": 0})
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	var a := OS.get_cmdline_user_args()
	var dir := ""
	for x in a:
		if x.begins_with("shots="): dir = x.substr(6)
	m._choose("gp" if a.has("gp") else "mix")
	print("MIX ", m.mix)
	var seen := ""
	while true:
		await get_tree().physics_frame
		var now := "%s %s %d" % [m.state, m.game_id, m.mix_pos]
		if now != seen:
			seen = now
			if dir != "" and m.state == "result":
				for w in [0.9, 1.3, 3.0]:
					await get_tree().create_timer(w).timeout
					if m.state != "result": break
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/gp_%d_%d.png" % [dir, m.mix_pos, int(w * 10)])
			print(now, " scores ", Players.roster.map(func(r): return r.score))
		if m.state == "result" and m.mix_pos == m.mix.size() - 1: break
	print("MIX DONE ranking ", m.ranking, " nodes ", get_tree().get_node_count())
	get_tree().quit()
