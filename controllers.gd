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
