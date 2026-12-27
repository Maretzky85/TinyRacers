extends Node
## All-bot test run of one game. godot --path . res://tools/demo.tscn -- game=sumo shots=/abs/dir every=3 speed=1
var args := {}
var t := 0.0
var next := 1.0
var shot := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2: args[kv[0]] = kv[1]
	for i in int(args.get("players", "4")): Players.roster.append({"dev": "bot", "classic": false, "score": 0, "hat": (i + int(args.get("hat", "0"))) % Hats.LIST.size(), "model": (i + int(args.get("model", "0"))) % CarModels.LIST.size()})
	for k in str(args.get("off", "")).split(",", false): Opt.values[k] = false
	for k in str(args.get("on", "")).split(",", false): Opt.values[k] = true
	if args.has("alloff"):
		for k in Opt.values: Opt.values[k] = false
	if args.has("skills"):   # e.g. skills=1.0,0.9,0.9,0.84
		var k := 0
		for v in str(args.skills).split(","):
			Players.roster[k]["skill"] = float(v)
			k += 1
	if args.has("clumsy"): Players.roster[3]["clumsy"] = float(args.clumsy)
	if args.has("charm"): Players.roster[int(args.charm)]["charm"] = true
	if args.has("princess"):
		for k in ["charm", "princess"]: Players.roster[int(args.princess)][k] = true
	if args.has("idle"): Players.roster[0].dev = "kb1"   # a human who never touches the keys
	Engine.time_scale = float(args.get("speed", "1"))
	# time_scale alone stretches dt; raising the tick rate too keeps every step at a true 1/60 s
	Engine.physics_ticks_per_second = int(60.0 * Engine.time_scale)
	Engine.max_physics_steps_per_frame = 400
	if args.has("own"):   # a file made by games/builder.gd
		var Tracks = load("res://games/tracks.gd")
		Tracks.defs().append(Tracks._own_def(JSON.parse_string(FileAccess.get_file_as_string(args.own))))
		args.track = str(Tracks.count() - 1)
	if args.has("seed"): seed(int(args.seed))
	var g = load("res://games/%s.gd" % args.get("game", "sumo")).new()
	for k in args: g.opts[k] = args[k]
	g.finished.connect(_done)
	add_child(g)
## perf=1: average script time per frame and what the renderer gets to draw
var pf := [0, 0.0, 0.0, 0.0, 0.0, 0.0]
func _process(_dt: float) -> void:
	if not args.has("perf") or t < 3.0: return
	pf[0] += 1
	pf[1] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	pf[2] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	pf[3] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	pf[4] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	pf[5] += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
func _done(r: Array) -> void:
	if args.has("perf"): print("PERF frames %d  process %.2f ms  physics %.2f ms  draw calls %d  primitives %d  objects %d" % [pf[0], pf[1] / pf[0], pf[2] / pf[0], pf[3] / pf[0], pf[4] / pf[0], pf[5] / pf[0]])
	print("FINISHED ", r, " after ", snappedf(t, 0.1), " s")
	get_tree().quit()
func _physics_process(dt: float) -> void:
	t += dt
	if args.has("showdt") and t < 0.1: print("DT ", dt)
	if t > 400: print("TIMEOUT: game never finished"); get_tree().quit(1)
	if args.has("shots") and t >= next:
		next += float(args.get("every", "3"))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [args.shots, args.get("game", "sumo"), shot])
		shot += 1
