extends MenuScreen
## CONTROLLERS screen: every pad changes its own buttons on its own card. Stick or cross only, so it also works
## when the buttons are mixed up. The mapping itself lives in Players (keys) and is saved by Opt.
const WAIT = 6.0
const ROWS = [["swap", "SWAP A AND B"], ["ok", "OK / DASH / PRESENT"], ["back", "BACK"], ["alt", "PRESENT (PRO)"], ["gas", "GAS (PRO)"], ["brake", "BRAKE (PRO)"], ["start", "PAUSE"], ["reset", "ALL AS BEFORE"], ["done", "DONE"]]
var cards := {}          # dev: {row, wait (seconds left to press the new button, 0 = not asking), was (buttons down before)}

func open() -> void:
	cards = {}

func step(dt: float) -> void:
	if _closed(dt): main.go("menu")

func _closed(dt: float) -> bool:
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
		if main.t < 0.3: continue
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
	return main.t > 0.3 and Players.devices().any(func(d): return (main.devs().has(d) or d.begins_with("kb")) and Players.get_state(d).back_just)

func _pad_picture(ci: Node2D, mid: Vector2, dev: String) -> void:
	var down: Array = Players.down_now(dev)
	var body := Color("4b4680")
	for s in [-1.0, 1.0]:
		ci.draw_circle(mid + Vector2(s * 112, 34), 48.0, body)
		art.box(ci, Rect2(mid + Vector2(s * 104 - 44, -74), Vector2(88, 34)), Color("ffc928") if down.has(9 if s < 0 else 10) or down.has(104 if s < 0 else 105) else Color("7d79a8"), 14)
	art.box(ci, Rect2(mid + Vector2(-152, -58), Vector2(304, 104)), body, 46)
	var dir: Vector2 = Players.get_state(dev).dir
	ci.draw_circle(mid + Vector2(-92, -8), 32.0, art.INK)
	ci.draw_circle(mid + Vector2(-92, -8) + dir * 12.0, 21.0, Color.WHITE if dir != Vector2.ZERO else Color("b9bfd0"))
	for q in [[4, -22.0], [6, 22.0]]: ci.draw_circle(mid + Vector2(q[1], -14), 9.0, Color("ffc928") if down.has(q[0]) else Color("b9bfd0"))
	var lit := {}
	for what in ["alt", "back", "ok"]: lit[Players.keys[dev][what]] = Color("8fd8ff") if what == "alt" else Hint.LIT[what]
	Hint.diamond(ci, mid + Vector2(92, -8), 92.0, lit, down)

func draw(ci: Node2D) -> void:
	art.ground(ci)
	art.blocks(ci, Vector2(960, 72), "CONTROLLERS", 84.0, main.t)
	var pads := Players.devices().filter(func(d): return d.begins_with("pad"))
	if pads.is_empty(): art.tape(ci, Vector2(960, 520), "NO CONTROLLER CONNECTED", 56, Color("ff9a9a"))
	var n := mini(pads.size(), 4)
	for k in n:
		var dev: String = pads[k]
		if not cards.has(dev): continue
		var c: Dictionary = cards[dev]
		var r := Rect2(960 + (k - n * 0.5) * 464 + 8, 145, 448, 790)
		var mid := r.get_center().x
		art.sheet(ci, r, art.PAPER, Color("35c46a") if c.wait > 0.0 else art.INK, 8 if c.wait > 0.0 else 4)
		art.ink(ci, Vector2(mid, 178), Players.dev_name(dev), 34, art.PINK)
		_pad_picture(ci, Vector2(mid, 290), dev)
		ci.draw_circle(Vector2(mid - 78, 402), 10, Hint.LIT.ok)
		art.ink(ci, Vector2(mid - 40, 402), "OK", 24)
		ci.draw_circle(Vector2(mid + 28, 402), 10, Hint.LIT.back)
		art.ink(ci, Vector2(mid + 78, 402), "BACK", 24)
		for q in ROWS.size():
			var id: String = ROWS[q][0]
			var b := Rect2(r.position.x + 12, 426 + q * 55, r.size.x - 24, 52)
			var bound: bool = Players.keys[dev].has(id)
			var lit: bool = bound and Players.is_down(dev, id)
			var col := art.line(ci, b, q == c.row)
			if lit and q != c.row: art.box(ci, b, Color("bdf0cf"), 14)
			if not bound:
				art.ink(ci, b.get_center(), ROWS[q][1], 28, col)
			elif q == c.row and c.wait > 0.0: art.ink(ci, b.get_center(), "PRESS THE NEW BUTTON  %d" % ceili(c.wait), 27, col)
			else:
				art.ink(ci, Vector2(b.position.x + 168, b.get_center().y), ROWS[q][1], art.fit(ROWS[q][1], 26, 290), col)
				Hint.draw(ci, Vector2(b.end.x - 58, b.get_center().y), dev, id, 46, lit)
	art.tape(ci, Vector2(960, 1015), "Everybody on their own card.  Up/Down: line      Right: change      Finished: DONE", 30)
