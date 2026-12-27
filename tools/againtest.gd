extends Node
## Result screen: Enter plays the same again, Escape goes to the rules. Prints AGAINTEST OK or what is wrong.
var bad := 0
func ok(what: String, yes: bool) -> void:
	if yes: return
	bad += 1
	print("WRONG: ", what)
func press(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout
func _ready() -> void:
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	for id in ["sumo", "gp", "racers", "mix"]:
		m.chooser = "kb1"
		m._enter_setup(id)
		Opt.setup[id + ".teams"] = 1
		m._enter_lobby(id)
		m.joined[0].team = 1
		m.joined[0].ready = true
		await get_tree().create_timer(0.4).timeout
		ok(id + " started", m.state == "play" and Players.roster.size() == 4)
		var before: Array = Players.roster.map(func(r): return [r.dev, r.team, r.model])
		ok(id + " my team", before[0][1] == 1 and before.filter(func(b): return b[1] == 1).size() == 2)
		if m.mix.size() > 0 and m.mix_pos >= 0: m.mix_pos = m.mix.size() - 1
		m._on_finished([2, 0, 1, 3])
		await get_tree().create_timer(1.8).timeout
		await press(KEY_ENTER)
		ok(id + " again", m.state == "play" and m.pending == id and m.mix_pos == (0 if id in ["gp", "mix"] else -1))
		ok(id + " same players", Players.roster.map(func(r): return [r.dev, r.team, r.model]) == before)
		ok(id + " scores are zero", Players.roster.all(func(r): return r.score == 0))
		if m.mix_pos >= 0: m.mix_pos = m.mix.size() - 1
		m._on_finished([2, 0, 1, 3])
		await get_tree().create_timer(1.3).timeout
		await press(KEY_ESCAPE)
		ok(id + " rules", m.state == "setup")
	print("AGAINTEST OK" if bad == 0 else "AGAINTEST FAILED")
	get_tree().quit()
