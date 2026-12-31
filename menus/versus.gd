extends MenuScreen
## Before a 2 v 2 starts: who is with whom, for some seconds or until somebody presses.
func step(_dt: float) -> void:
	if main.t > 5.0 or main.t > 0.6 and Players.any_just("action"): main.start(main.pending)

func draw(ci: Node2D) -> void:
	art.ground(ci)
	art.blocks(ci, Vector2(960, 80), "2 AGAINST 2", 88.0, main.t)
	for k in 2:
		var slide := pow(1.0 - clampf(main.t * 2.5, 0.0, 1.0), 2.0) * (-900.0 if k == 0 else 900.0)
		var r := Rect2(90 + k * 930 + slide, 190, 810, 640)
		art.sheet(ci, r, art.PAPER, Players.TEAM_COL[k], 14)
		art.box(ci, Rect2(r.position + Vector2(24, 24), Vector2(762, 104)), Players.TEAM_COL[k], 14)
		Players.team_sign(ci, r.position + Vector2(90, 76), k, 40.0)
		art.ink(ci, r.position + Vector2(430, 76), Players.TEAM_NAME[k], 58)
		var two := range(Players.roster.size()).filter(func(i): return Players.team(i) == k)
		for q in two.size():
			var i: int = two[q]
			var c := r.position + Vector2(215 + q * 380, 330)
			var col: Color = Players.COLORS[i]
			art.box(ci, Rect2(c - Vector2(165, 170), Vector2(330, 330)), col.lightened(0.62), 16)
			art.toy(ci, c, 4.4, col, -0.25 + 0.1 * sin(main.t * 4.0 + i), int(Players.roster[i].get("model", 0)), Hats.of(i), main.t)
			art.ink(ci, c + Vector2(0, 205), Players.NAMES[i], 50, col.darkened(0.3))
			art.ink(ci, c + Vector2(0, 258), "BOT" if Players.is_bot(i) else {"kb1": "ARROWS", "kb2": "WASD"}.get(Players.roster[i].dev, Players.dev_name(Players.roster[i].dev)), 32)
		art.ink(ci, r.position + Vector2(405, 330), "+", 60)
	Hint.row(ci, Vector2(960, 940), [["ok", "start"]], main.hint_dev(), 42)
