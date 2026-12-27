extends Node
## Presses real keys through the real menus, starts a race, drives, pauses, quits to menu. Saves a PNG per step.
var dir := ""
var steps := [[KEY_UP, "quit"], [KEY_UP, "pads"], [KEY_UP, "extras"], [KEY_UP, "juke"], [KEY_RIGHT, "juke2"], [KEY_DOWN, "e"], [KEY_DOWN, "p"], [KEY_DOWN, "q"], [KEY_DOWN, "top"], [KEY_RIGHT, "track"], [KEY_ENTER, "setup"], [KEY_RIGHT, "teams"], [KEY_ENTER, "cars"], [KEY_RIGHT, "colour"], [KEY_DOWN, "row"], [KEY_RIGHT, "model"], [KEY_ENTER, "race"], [0, "race2"], [KEY_ESCAPE, "pause"], [KEY_BACKSPACE, "back"]]
func _ready() -> void:
	dir = OS.get_cmdline_user_args()[0]
	add_child(load("res://main.tscn").instantiate())
	await wait(0.6)
	await snap("menu")
	for s in steps:
		if s[0] != 0:
			key(s[0], true)
			await wait(0.1)
			key(s[0], false)
		await wait(3.2 if s[1].begins_with("race") else 0.5)
		await snap(s[1])
	print("SONG ", Sfx.juke_name(), " playing=", Sfx.music.playing, " ", Sfx.music.stream.resource_path)
	print("STATE ", get_child(0).state, " paused=", get_tree().paused)
	get_tree().quit()
func wait(s: float) -> void: await get_tree().create_timer(s, true).timeout
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.pressed = down
	Input.parse_input_event(e)
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ui_%s.png" % [dir, n])
