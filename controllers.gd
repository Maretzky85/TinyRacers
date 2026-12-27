extends RefCounted
## CONTROLLERS screen: every pad changes its own buttons on its own card. Stick or cross only, so it also works
## when the buttons are mixed up. The mapping itself lives in Players (keys) and is saved by Opt.
const WAIT = 6.0
const ROWS = [["swap", "SWAP A AND B"], ["ok", "OK / DASH / PRESENT"], ["back", "BACK"], ["alt", "PRESENT (PRO)"], ["gas", "GAS (PRO)"], ["brake", "BRAKE (PRO)"], ["start", "PAUSE"], ["reset", "ALL AS BEFORE"], ["done", "DONE"]]
var cards := {}          # dev: {row, wait (seconds left to press the new button, 0 = not asking), was (buttons down before)}
var t := 0.0

## True when the screen should close. bosses: who may close it.
func step(dt: float, bosses: Array) -> bool:
	t += dt
	for dev: String in Players.devices():
		if not dev.begins_with("pad"): continue
		if not cards.has(dev): cards[dev] = {"row": 0, "wait": 0.0, "was": Players.down_now(dev)}
		var c: Dictionary = cards[dev]
		var now := Players.down_now(dev)
		if c.wait > 0.0:
			c.wait = maxf(0.0, c.wait - dt)
			var fresh := now.filter(func(b): return not c.was.has(b))
			c.was = now
			if not fresh.is_empty():
				Players.bind(dev, ROWS[c.row][0], fresh[0])
				c.wait = 0.0
				Sfx.play("go", -8)
			continue
		c.was = now
		if t < 0.3: continue
		var s := Players.get_state(dev)
		if s.ny_just != 0:
			c.row = posmod(int(c.row) + int(s.ny_just), ROWS.size())
			Sfx.play("bump", -8)
		elif s.nx_just > 0 or s.action_just:
			Sfx.play("pick", -4)
			match ROWS[c.row][0]:
				"swap": Players.bind(dev, "ok", Players.keys[dev].back)
				"reset": Players.unbind(dev)
				"done": return true
				_: c.wait = WAIT
	if cards.values().any(func(c): return c.wait > 0.0): return false
	return t > 0.3 and Players.devices().any(func(d): return (bosses.has(d) or d.begins_with("kb")) and Players.get_state(d).back_just)

func draw(ci: Node2D, main: Node) -> void:
	Minigame.text(ci, Vector2(960, 80), "CONTROLLERS", 90, Color("ffe66b"))
	Minigame.text(ci, Vector2(960, 160), "Everybody changes the buttons on their own controller. A line lights up while you press its button.", 32)
	var pads := Players.devices().filter(func(d): return d.begins_with("pad"))
	if pads.is_empty(): Minigame.text(ci, Vector2(960, 540), "NO CONTROLLER CONNECTED", 60, Color("ff9a9a"))
	for k in mini(pads.size(), 4):
		var dev: String = pads[k]
		if not cards.has(dev): continue
		var c: Dictionary = cards[dev]
		var r := Rect2(960 + (k - mini(pads.size(), 4) * 0.5) * 460 + 10, 210, 440, 750)
		main._panel(ci, r, Color(1, 1, 1, 0.07), Color("7dffa0") if c.wait > 0.0 else Color(1, 1, 1, 0.4), 5)
		Minigame.text(ci, Vector2(r.get_center().x, 248), Players.dev_name(dev), 38, Color("ffe66b"))
		Minigame.text(ci, Vector2(r.get_center().x, 288), Players.pad_label(dev).left(30), 20, Color("c9d4ff"))
		for q in ROWS.size():
			var id: String = ROWS[q][0]
			var y := 345.0 + q * 70.0
			var lit: bool = Players.keys[dev].has(id) and Players.is_down(dev, id)
			if q == c.row or lit: main._panel(ci, Rect2(r.position.x + 12, y - 32, r.size.x - 24, 64), Color("2fae5d") if lit else Color("ff5fa2"), Color.WHITE, 3 if q == c.row else 0)
			if not Players.keys[dev].has(id): Minigame.text(ci, Vector2(r.get_center().x, y), ROWS[q][1], 30)
			else:
				Minigame.text(ci, Vector2(r.get_center().x, y - 13), ROWS[q][1], 25)
				var ask: bool = q == c.row and c.wait > 0.0
				Minigame.text(ci, Vector2(r.get_center().x, y + 15), "PRESS THE NEW BUTTON  %d" % ceili(c.wait) if ask else Players.BUTTONS[Players.keys[dev][id]], 22, Color("7dffa0") if ask else Color("ffeeb0"))
	Minigame.text(ci, Vector2(960, 1005), "Up/Down: line      Right: change", 34, Color("c9d4ff"))
	Minigame.text(ci, Vector2(960, 1050), "Finished: DONE, or B / Backspace", 30, Color("c9d4ff"))
