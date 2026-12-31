extends Node
## Lets a scripted driver build a track, then bots race it. -- seed=3 kind=blob|eight theme=garden out=/dir [shots=/dir]
var args := {}
var b
var t := 0.0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2: args[kv[0]] = kv[1]
	seed(int(args.get("seed", "1")))
	for i in 4: Players.roster.append({"dev": "bot", "classic": false, "model": i})
	Engine.time_scale = float(args.get("speed", "20"))
	Engine.physics_ticks_per_second = int(60.0 * Engine.time_scale)
	Engine.max_physics_steps_per_frame = 400
	b = load("res://games/builder.gd").new()
	b.theme = args.get("theme", "garden")
	b.folder = args.get("out", OS.get_temp_dir() + "/tiny-racers-test-tracks")
	var p := PackedVector2Array()
	var a1 := randf_range(0.05, 0.22)
	var a2 := randf_range(0.0, 0.14)
	var f1 := randf() * TAU
	for k in 240:
		var u := k / 240.0 * TAU
		var r := 1.0 - a1 - a2 + a1 * cos(3 * u + f1) + a2 * cos(5 * u + f1 * 2.0)
		p.append(Vector2(2200 + 1980 * r * cos(-u), 1380 + 1150 * r * sin(-u)))
	if args.get("kind", "blob") == "eight":   # a lap with one crossing
		var w := [Vector2(2000, 2470), Vector2(3500, 2470), Vector2(4100, 1900), Vector2(4100, 900), Vector2(3600, 350), Vector2(2900, 400), Vector2(2500, 900), Vector2(2350, 1350), Vector2(1700, 1450), Vector2(1000, 1450), Vector2(400, 1100), Vector2(450, 500), Vector2(950, 300), Vector2(1450, 600), Vector2(1500, 1150), Vector2(1400, 1800), Vector2(1450, 2250)]
		for q in w.size(): w[q] += Vector2(randf_range(-60, 60), randf_range(-60, 60)) if q > 1 and q < 15 else Vector2.ZERO
		p = load("res://games/tracks.gd")._centreline(w)
		p = PackedVector2Array(Array(p).filter(func(_x): return true))
	b.script_path = p
	b.done.connect(func(_p): pass)
	add_child(b)
func _physics_process(dt: float) -> void:
	t += dt
	if t > 90.0:
		print("STUCK bridge=", b.bridge, " samples=", b.trail.size(), " pos=", b.pos, " note=", b.note)
		if args.has("shots"): await snap("stuck")
		get_tree().quit(1)
	if b.state == "show" and b.t > 0.5:
		set_physics_process(false)
		if args.has("shots"): await snap("show")
		var path: String = b._save()
		print("BUILT ", path, " samples=", b.trail.size(), " bridge=", b.bridge)
		get_tree().quit()
	elif args.has("shots") and int(t / 4.0) != int((t - dt) / 4.0): await snap("t%d" % int(t))
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/build_%s_%s.png" % [args.shots, args.get("kind", "blob"), n])
