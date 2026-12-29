extends Node
## Drives the real menus with real key presses. -- outdir KEY:name KEY:name ... (KEY "-" only waits). Saves ui_<name>.png per step.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	add_child(load("res://main.tscn").instantiate())
	if OS.has_environment("WINS"): Opt.wins = {"RED": 12, "BLUE": 3}
	if OS.get_environment("UPDATE") != "":   # e.g. UPDATE=ready
		Updater.me.news = {"version": "9.9", "size": 48000000}
		Updater.me.asked = true
		Updater.me.state = OS.get_environment("UPDATE")
	await wait(0.4)
	for s in a.slice(1):
		var p := s.split(":")
		if p[0].begins_with("+"):   # +Right:name:2 holds the key for 2 s
			key(OS.find_keycode_from_string(p[0].substr(1)), true)
			await wait(float(p[2]))
			key(OS.find_keycode_from_string(p[0].substr(1)), false)
		elif p[0] != "-":
			key(OS.find_keycode_from_string(p[0]), true)
			await wait(0.07)
			key(OS.find_keycode_from_string(p[0]), false)
		await wait(float(p[2]) if p.size() > 2 and not p[0].begins_with("+") else 0.25 if not p[0].begins_with("+") else 0.0)
		if p.size() > 1 and p[1] != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/ui_%s.png" % [a[0], p[1]])
	print("STATE ", get_child(0).state, " extras=", Opt.values)
	get_tree().quit()
func wait(s: float) -> void: await get_tree().create_timer(s, true).timeout
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.pressed = down
	Input.parse_input_event(e)
